package rest_api

import "core:encoding/json"
import "core:fmt"
import "core:log"
import "core:mem"
import "core:net"
import "core:strings"
import "core:sync"

Metrics_State :: struct {
	requests_total:         i64,
	scores_submitted_total: i64,
	rate_limited_total:     i64,
	auth_failed_total:      i64,
}

Score_Input :: struct {
	player: string `json:"player"`,
	game:   string `json:"game"`,
	score:  int    `json:"score"`,
}

Validation_Error :: enum {
	None,
	Invalid_Player,
	Invalid_Game,
	Out_Of_Range,
}

Api_Error :: union #shared_nil {
	json.Unmarshal_Error,
	Validation_Error,
}

@(private = "file")
Health_Payload :: struct {
	ok:     bool   `json:"ok"`,
	status: string `json:"status"`,
}

@(private = "file")
Scores_List_Payload :: struct {
	ok:     bool          `json:"ok"`,
	game:   string        `json:"game"`,
	scores: []Score_Entry `json:"scores"`,
}

@(private = "file")
Score_Created_Payload :: struct {
	ok:        bool        `json:"ok"`,
	persisted: bool        `json:"persisted"`,
	entry:     Score_Entry `json:"entry"`,
}

@(private = "file")
is_json_content_type :: proc(ct: string) -> bool {
	lower := strings.to_lower(strings.trim_space(ct), context.temp_allocator)
	return lower == "application/json" || strings.has_prefix(lower, "application/json;")
}

@(private = "file")
query_param :: proc(query, key: string) -> (val: string, ok: bool) {
	if len(query) == 0 {
		return "", false
	}
	rest := query
	for len(rest) > 0 {
		amp := strings.index_byte(rest, '&')
		pair := rest if amp < 0 else rest[:amp]
		rest = "" if amp < 0 else rest[amp + 1:]
		eq := strings.index_byte(pair, '=')
		if eq <= 0 {
			continue
		}
		if pair[:eq] == key {
			return pair[eq + 1:], true
		}
	}
	return "", false
}

@(private = "file")
is_valid_game :: proc(game: string) -> bool {
	return game == "catbot86" || game == "brass_bastion"
}

parse_and_validate_score :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, err: Api_Error) {
	json.unmarshal(body, &input, allocator = alloc) or_return
	trimmed_player := strings.trim_space(input.player)
	if len(trimmed_player) < 2 || len(trimmed_player) > 24 {
		return input, Validation_Error.Invalid_Player
	}
	if !is_valid_game(input.game) {
		return input, Validation_Error.Invalid_Game
	}
	if input.score < 0 || input.score > 1_000_000 {
		return input, Validation_Error.Out_Of_Range
	}
	input.player = trimmed_player
	return input, nil
}

@(private = "file")
sanitize_for_log :: proc(s: string, alloc: mem.Allocator) -> string {
	sb := strings.builder_make(0, len(s), alloc)
	i := 0
	for i < len(s) {
		ch := s[i]
		if ch == 0x1b && i + 1 < len(s) && s[i + 1] == '[' {
			i += 2
			for i < len(s) && (s[i] < 0x40 || s[i] > 0x7e) {
				i += 1
			}
			if i < len(s) {
				i += 1
			}
			continue
		}
		if ch < 0x20 || ch == 0x7f {
			strings.write_byte(&sb, '?')
		} else {
			strings.write_byte(&sb, ch)
		}
		i += 1
	}
	return strings.to_string(sb)
}

route_api_request :: proc(
	sock: net.TCP_Socket,
	req: Http_Request,
	req_id: string,
	peer_ip: string,
	state: ^Api_Server,
	req_alloc: mem.Allocator,
) {
	_ = sync.atomic_add(&state.metrics.requests_total, 1)
	safe_target := sanitize_for_log(req.target, context.temp_allocator)
	log.debugf("[%s] %s %s", req_id, req.method, safe_target)

	switch {
	case req.method == "GET" && req.path == "/healthz":
		write_json_response(sock, 200, "OK", req_id, "", Health_Payload{ok = true, status = "alive"})
		return

	case req.method == "GET" && req.path == "/readyz":
		if sync.atomic_load(&state.draining) {
			write_json_error(sock, 503, "Service Unavailable", req_id, "draining", "Server is draining in-flight requests")
			return
		}
		write_json_response(sock, 200, "OK", req_id, "", Health_Payload{ok = true, status = "ready"})
		return

	case req.method == "GET" && req.path == "/metrics":
		reqs := sync.atomic_load(&state.metrics.requests_total)
		scores := sync.atomic_load(&state.metrics.scores_submitted_total)
		limited := sync.atomic_load(&state.metrics.rate_limited_total)
		auth_fail := sync.atomic_load(&state.metrics.auth_failed_total)
		body := fmt.tprintf(
			"# HELP http_requests_total Total HTTP requests handled.\n" +
			"# TYPE http_requests_total counter\n" +
			"http_requests_total %d\n" +
			"# HELP scores_submitted_total Total verified scores persisted.\n" +
			"# TYPE scores_submitted_total counter\n" +
			"scores_submitted_total %d\n" +
			"# HELP http_rate_limited_total Total requests rejected with 429.\n" +
			"# TYPE http_rate_limited_total counter\n" +
			"http_rate_limited_total %d\n" +
			"# HELP http_auth_failed_total Total requests rejected with 401 HMAC failure.\n" +
			"# TYPE http_auth_failed_total counter\n" +
			"http_auth_failed_total %d\n",
			reqs, scores, limited, auth_fail,
		)
		write_http_response(sock, 200, "OK", "text/plain; version=0.0.4; charset=utf-8", req_id, "", transmute([]byte)body)
		return

	case req.method == "GET" && (req.path == "/api/v1/scores" || strings.has_prefix(req.path, "/api/v1/scores/")):
		game_filter := ""
		if strings.has_prefix(req.path, "/api/v1/scores/") {
			game_filter = req.path[len("/api/v1/scores/"):]
		} else if q_game, has_q := query_param(req.query, "game"); has_q {
			game_filter = q_game
		}
		if len(game_filter) > 0 && !is_valid_game(game_filter) {
			write_json_error(sock, 422, "Unprocessable Entity", req_id, "validation_failed", "Unknown game filter; expected catbot86 or brass_bastion")
			return
		}
		scores := store_list_by_game(&state.store, game_filter, 25, req_alloc)
		write_json_response(sock, 200, "OK", req_id, "", Scores_List_Payload{
			ok     = true,
			game   = game_filter,
			scores = scores,
		})
		return

	case req.method == "POST" && req.path == "/api/v1/scores":
		if req.sec_fetch_site == "cross-site" {
			write_json_error(sock, 403, "Forbidden", req_id, "csrf_blocked", "Cross-site POST requests are blocked")
			return
		}
		if !is_json_content_type(req.content_type) {
			write_json_error(sock, 415, "Unsupported Media Type", req_id, "unsupported_media_type", "Content-Type must be application/json")
			return
		}

		client_key := peer_ip if len(peer_ip) > 0 else "unknown"
		allowed, retry_sec := rate_limiter_allow(&state.limiter, client_key)
		if !allowed {
			_ = sync.atomic_add(&state.metrics.rate_limited_total, 1)
			retry_hdr := fmt.tprintf("Retry-After: %d\r\n", retry_sec)
			write_json_error(sock, 429, "Too Many Requests", req_id, "rate_limited", "Token bucket depleted; retry later", retry_hdr)
			return
		}

		if !verify_hmac_signature(req.body, transmute([]byte)state.hmac_secret, req.x_signature) {
			_ = sync.atomic_add(&state.metrics.auth_failed_total, 1)
			write_json_error(sock, 401, "Unauthorized", req_id, "invalid_signature", "Missing or invalid X-Signature HMAC-SHA256")
			return
		}

		input, err := parse_and_validate_score(req.body, req_alloc)
		switch v in err {
		case nil:
			entry, persisted := store_add_score(&state.store, input.player, input.game, input.score, req_alloc)
			_ = sync.atomic_add(&state.metrics.scores_submitted_total, 1)
			write_json_response(sock, 201, "Created", req_id, "", Score_Created_Payload{
				ok        = true,
				persisted = persisted,
				entry     = entry,
			})
			return
		case json.Unmarshal_Error:
			write_json_error(sock, 400, "Bad Request", req_id, "invalid_json", "Malformed JSON request body")
			return
		case Validation_Error:
			msg := "Invalid score payload"
			#partial switch v {
			case .Invalid_Player:
				msg = "player must be 2..24 non-space characters"
			case .Invalid_Game:
				msg = "game must be catbot86 or brass_bastion"
			case .Out_Of_Range:
				msg = "score must be between 0 and 1000000"
			}
			write_json_error(sock, 422, "Unprocessable Entity", req_id, "validation_failed", msg)
			return
		}
	}

	write_json_error(sock, 404, "Not Found", req_id, "not_found", "Route not found")
}
