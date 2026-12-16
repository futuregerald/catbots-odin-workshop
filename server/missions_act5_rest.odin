package workshop_server

import "core:mem"

@(private = "file")
M23_STARTER :: `package main

import "core:strconv"
import "core:strings"

MAX_HEADER_BYTES :: 16 * 1024
MAX_BODY_BYTES   :: 64 * 1024
DEMO_BODY_BYTES  :: 64

// BUG: Ignores Transfer-Encoding, overwrites duplicate Content-Length, and skips MAX_BODY_BYTES!
inspect_request_framing :: proc(raw: []byte) -> (status_code: int, body_len: int) {
	text := string(raw)
	header_end := strings.index(text, "\r\n\r\n")
	if header_end < 0 {
		if len(raw) > MAX_HEADER_BYTES {
			return 431, 0
		}
		return 400, 0
	}
	if header_end + 4 > MAX_HEADER_BYTES {
		return 431, 0
	}

	header_text := text[:header_end]
	first_crlf := strings.index(header_text, "\r\n")
	if first_crlf < 0 {
		return 400, 0
	}

	content_length := 0
	rest := header_text[first_crlf + 2:]
	for len(rest) > 0 {
		next_crlf := strings.index(rest, "\r\n")
		line := rest if next_crlf < 0 else rest[:next_crlf]
		rest = "" if next_crlf < 0 else rest[next_crlf + 2:]
		colon := strings.index_byte(line, ':')
		if colon <= 0 {
			continue
		}
		key := strings.to_lower(strings.trim_space(line[:colon]), context.temp_allocator)
		val := strings.trim_space(line[colon + 1:])
		if key == "content-length" {
			if n, ok := strconv.parse_int(val); ok && n >= 0 {
				content_length = n
			}
		}
	}
	return 200, content_length
}
`

@(private = "file")
M23_SOLUTION :: `package main

import "core:strconv"
import "core:strings"

MAX_HEADER_BYTES :: 16 * 1024
MAX_BODY_BYTES   :: 64 * 1024
DEMO_BODY_BYTES  :: 64

inspect_request_framing :: proc(raw: []byte) -> (status_code: int, body_len: int) {
	text := string(raw)
	header_end := strings.index(text, "\r\n\r\n")
	if header_end < 0 {
		if len(raw) > MAX_HEADER_BYTES {
			return 431, 0
		}
		return 400, 0
	}
	if header_end + 4 > MAX_HEADER_BYTES {
		return 431, 0
	}

	header_text := text[:header_end]
	first_crlf := strings.index(header_text, "\r\n")
	if first_crlf < 0 {
		return 400, 0
	}

	has_cl := false
	content_length := 0
	rest := header_text[first_crlf + 2:]
	for len(rest) > 0 {
		next_crlf := strings.index(rest, "\r\n")
		line := rest if next_crlf < 0 else rest[:next_crlf]
		rest = "" if next_crlf < 0 else rest[next_crlf + 2:]
		if len(line) == 0 {
			continue
		}
		colon := strings.index_byte(line, ':')
		if colon <= 0 {
			return 400, 0
		}
		key := strings.to_lower(strings.trim_space(line[:colon]), context.temp_allocator)
		val := strings.trim_space(line[colon + 1:])
		if key == "transfer-encoding" {
			return 400, 0
		}
		if key == "content-length" {
			if has_cl {
				return 400, 0
			}
			n, ok := strconv.parse_int(val)
			if !ok || n < 0 {
				return 400, 0
			}
			if n > MAX_BODY_BYTES {
				return 413, 0
			}
			has_cl = true
			content_length = n
		}
	}
	return 200, content_length
}
`

@(private = "file")
M23_DARE_OVERFLOW :: `package main

import "core:strconv"
import "core:strings"

MAX_HEADER_BYTES :: 16 * 1024
MAX_BODY_BYTES   :: 64 * 1024
DEMO_BODY_BYTES  :: 256 * 1024

inspect_request_framing :: proc(raw: []byte) -> (status_code: int, body_len: int) {
	text := string(raw)
	header_end := strings.index(text, "\r\n\r\n")
	if header_end < 0 {
		if len(raw) > MAX_HEADER_BYTES {
			return 431, 0
		}
		return 400, 0
	}
	if header_end + 4 > MAX_HEADER_BYTES {
		return 431, 0
	}

	header_text := text[:header_end]
	first_crlf := strings.index(header_text, "\r\n")
	if first_crlf < 0 {
		return 400, 0
	}

	has_cl := false
	content_length := 0
	rest := header_text[first_crlf + 2:]
	for len(rest) > 0 {
		next_crlf := strings.index(rest, "\r\n")
		line := rest if next_crlf < 0 else rest[:next_crlf]
		rest = "" if next_crlf < 0 else rest[next_crlf + 2:]
		if len(line) == 0 {
			continue
		}
		colon := strings.index_byte(line, ':')
		if colon <= 0 {
			return 400, 0
		}
		key := strings.to_lower(strings.trim_space(line[:colon]), context.temp_allocator)
		val := strings.trim_space(line[colon + 1:])
		if key == "transfer-encoding" {
			return 400, 0
		}
		if key == "content-length" {
			if has_cl {
				return 400, 0
			}
			n, ok := strconv.parse_int(val)
			if !ok || n < 0 {
				return 400, 0
			}
			if n > MAX_BODY_BYTES {
				return 413, 0
			}
			has_cl = true
			content_length = n
		}
	}
	return 200, content_length
}
`

@(private = "file")
M23_SOURCE_DIVE_EXCERPT :: `// server/http.odin & rest-api-starter/http.odin
// Reject BOTH Transfer-Encoding AND duplicate Content-Length with 400 Bad Request,
// cap headers at 16 KiB (431), cap bodies at 64 KiB (413), and enforce
// net.set_option(sock, .Receive_Timeout, remaining) against slowloris stalls!`

@(private = "file")
M24_STARTER :: `package main

import "core:fmt"
import "core:log"
import "core:mem/virtual"
import "core:strings"

REQUEST_RUNS   :: 4
DEMO_CSRF_POST :: false

// BUG 1: Missing defer destroy_req_arena(&arena, tracker) -> leaks every request arena!
// BUG 2: Ignores cross-site POST (should return 403) and forgets to extract :game path param!
handle_api_request :: proc(
	method, path, sec_fetch_site: string,
	req_seq: int,
	tracker: ^Arena_Tracker,
) -> (status: int, route_game: string, req_id: string) {
	arena: virtual.Arena
	req_alloc := init_req_arena(&arena, tracker)

	req_id = fmt.tprintf("req-%04d", req_seq)
	_ = fmt.aprintf("{\"requestId\":\"%s\",\"path\":\"%s\"}", req_id, path, allocator = req_alloc)
	log.debugf("%s %s (%s)", method, path, req_id)

	_ = sec_fetch_site
	if strings.has_prefix(path, "/api/v1/scores/") {
		return 200, "", req_id
	}
	return 404, "", req_id
}
`

@(private = "file")
M24_SOLUTION :: `package main

import "core:fmt"
import "core:log"
import "core:mem/virtual"
import "core:strings"

REQUEST_RUNS   :: 4
DEMO_CSRF_POST :: false

handle_api_request :: proc(
	method, path, sec_fetch_site: string,
	req_seq: int,
	tracker: ^Arena_Tracker,
) -> (status: int, route_game: string, req_id: string) {
	arena: virtual.Arena
	req_alloc := init_req_arena(&arena, tracker)
	defer destroy_req_arena(&arena, tracker)

	req_id = fmt.tprintf("req-%04d", req_seq)
	_ = fmt.aprintf("{\"requestId\":\"%s\",\"path\":\"%s\"}", req_id, path, allocator = req_alloc)
	log.debugf("%s %s (%s)", method, path, req_id)

	if method == "POST" && sec_fetch_site == "cross-site" {
		return 403, "", req_id
	}

	prefix :: "/api/v1/scores/"
	if strings.has_prefix(path, prefix) {
		game := path[len(prefix):]
		if len(game) > 0 && strings.index_byte(game, '/') < 0 {
			return 200, game, req_id
		}
	}
	return 404, "", req_id
}
`

@(private = "file")
M24_DARE_LEAK_FLOOD :: `package main

import "core:fmt"
import "core:log"
import "core:mem/virtual"
import "core:strings"

REQUEST_RUNS   :: 100
DEMO_CSRF_POST :: false

handle_api_request :: proc(
	method, path, sec_fetch_site: string,
	req_seq: int,
	tracker: ^Arena_Tracker,
) -> (status: int, route_game: string, req_id: string) {
	arena: virtual.Arena
	req_alloc := init_req_arena(&arena, tracker)
	// Dropped defer destroy_req_arena -> 100 rapid requests flood the sight-glass!

	req_id = fmt.tprintf("req-%04d", req_seq)
	_ = fmt.aprintf("{\"requestId\":\"%s\",\"path\":\"%s\"}", req_id, path, allocator = req_alloc)
	log.debugf("%s %s (%s)", method, path, req_id)

	if method == "POST" && sec_fetch_site == "cross-site" {
		return 403, "", req_id
	}
	prefix :: "/api/v1/scores/"
	if strings.has_prefix(path, prefix) {
		return 200, path[len(prefix):], req_id
	}
	return 404, "", req_id
}
`

@(private = "file")
M24_DARE_CSRF :: `package main

import "core:fmt"
import "core:log"
import "core:mem/virtual"
import "core:strings"

REQUEST_RUNS   :: 4
DEMO_CSRF_POST :: true

handle_api_request :: proc(
	method, path, sec_fetch_site: string,
	req_seq: int,
	tracker: ^Arena_Tracker,
) -> (status: int, route_game: string, req_id: string) {
	arena: virtual.Arena
	req_alloc := init_req_arena(&arena, tracker)
	defer destroy_req_arena(&arena, tracker)

	req_id = fmt.tprintf("req-%04d", req_seq)
	_ = fmt.aprintf("{\"requestId\":\"%s\",\"path\":\"%s\"}", req_id, path, allocator = req_alloc)
	log.debugf("%s %s (%s)", method, path, req_id)

	if method == "POST" && sec_fetch_site == "cross-site" {
		return 403, "", req_id
	}
	prefix :: "/api/v1/scores/"
	if strings.has_prefix(path, prefix) {
		game := path[len(prefix):]
		if len(game) > 0 && strings.index_byte(game, '/') < 0 {
			return 200, game, req_id
		}
	}
	return 404, "", req_id
}
`

@(private = "file")
M25_STARTER :: `package main

import "core:encoding/json"
import "core:mem"

DEMO_PAYLOAD :: ""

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

// BUG: Unmarshals JSON with or_return, but skips player/game/score validation (lets cheat scores pass 200)!
parse_score_strict :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, err: Api_Error) {
	json.unmarshal(body, &input, allocator = alloc) or_return
	return input, nil
}

decode_and_validate_score :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, status: int, code: string) {
	parsed, err := parse_score_strict(body, alloc)
	switch _ in err {
	case nil:
		return parsed, 200, "ok"
	case json.Unmarshal_Error:
		return {}, 400, "invalid_json"
	case Validation_Error:
		delete(parsed.player, alloc)
		delete(parsed.game, alloc)
		return {}, 422, "validation_failed"
	}
	return {}, 500, "internal_error"
}
`

@(private = "file")
M25_SOLUTION :: `package main

import "core:encoding/json"
import "core:mem"

DEMO_PAYLOAD :: ""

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

parse_score_strict :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, err: Api_Error) {
	json.unmarshal(body, &input, allocator = alloc) or_return
	if len(input.player) < 2 || len(input.player) > 24 {
		return input, Validation_Error.Invalid_Player
	}
	if input.game != "catbot86" && input.game != "brass_bastion" {
		return input, Validation_Error.Invalid_Game
	}
	if input.score < 0 || input.score > 1_000_000 {
		return input, Validation_Error.Out_Of_Range
	}
	return input, nil
}

decode_and_validate_score :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, status: int, code: string) {
	parsed, err := parse_score_strict(body, alloc)
	switch _ in err {
	case nil:
		return parsed, 200, "ok"
	case json.Unmarshal_Error:
		return {}, 400, "invalid_json"
	case Validation_Error:
		delete(parsed.player, alloc)
		delete(parsed.game, alloc)
		return {}, 422, "validation_failed"
	}
	return {}, 500, "internal_error"
}
`

@(private = "file")
M25_DARE_MALFORMED :: `package main

import "core:encoding/json"
import "core:mem"

DEMO_PAYLOAD :: "{score: NaN"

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

parse_score_strict :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, err: Api_Error) {
	json.unmarshal(body, &input, allocator = alloc) or_return
	if len(input.player) < 2 || len(input.player) > 24 {
		return input, Validation_Error.Invalid_Player
	}
	if input.game != "catbot86" && input.game != "brass_bastion" {
		return input, Validation_Error.Invalid_Game
	}
	if input.score < 0 || input.score > 1_000_000 {
		return input, Validation_Error.Out_Of_Range
	}
	return input, nil
}

decode_and_validate_score :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, status: int, code: string) {
	parsed, err := parse_score_strict(body, alloc)
	switch _ in err {
	case nil:
		return parsed, 200, "ok"
	case json.Unmarshal_Error:
		return {}, 400, "invalid_json"
	case Validation_Error:
		delete(parsed.player, alloc)
		delete(parsed.game, alloc)
		return {}, 422, "validation_failed"
	}
	return {}, 500, "internal_error"
}
`

@(private = "file")
M25_DARE_CHEAT_SCORE :: `package main

import "core:encoding/json"
import "core:mem"

DEMO_PAYLOAD :: "{\"player\":\"cheater\",\"game\":\"catbot86\",\"score\":999999999}"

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

parse_score_strict :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, err: Api_Error) {
	json.unmarshal(body, &input, allocator = alloc) or_return
	if len(input.player) < 2 || len(input.player) > 24 {
		return input, Validation_Error.Invalid_Player
	}
	if input.game != "catbot86" && input.game != "brass_bastion" {
		return input, Validation_Error.Invalid_Game
	}
	if input.score < 0 || input.score > 1_000_000 {
		return input, Validation_Error.Out_Of_Range
	}
	return input, nil
}

decode_and_validate_score :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, status: int, code: string) {
	parsed, err := parse_score_strict(body, alloc)
	switch _ in err {
	case nil:
		return parsed, 200, "ok"
	case json.Unmarshal_Error:
		return {}, 400, "invalid_json"
	case Validation_Error:
		delete(parsed.player, alloc)
		delete(parsed.game, alloc)
		return {}, 422, "validation_failed"
	}
	return {}, 500, "internal_error"
}
`

@(private = "file")
M26_STARTER :: `package main

import "core:crypto"
import "core:crypto/hmac"
import "core:encoding/hex"
import "core:sync"

BURST_REQUESTS :: 7
USE_BAD_KEY    :: false

// BUG 1: Passes (key, msg) in WRONG order to hmac.sum and compares with non-constant-time ==!
verify_hmac_signature :: proc(msg, key: []byte, sig_hex: string) -> (valid: bool, used_constant_time: bool) {
	mac: [32]byte
	hmac.sum(.SHA256, mac[:], key, msg)
	computed_hex := string(hex.encode(mac[:], context.temp_allocator))
	_ = crypto.compare_constant_time
	return computed_hex == sig_hex, false
}

// BUG 2: Missing sync.guard(&b.mu) and never rejects requests when tokens < 1.0!
allow_request :: proc(b: ^Token_Bucket, now_ns: i64) -> (allowed: bool, retry_after_sec: int) {
	_ = now_ns
	_ = sync.Mutex{}
	b.tokens -= 1.0
	return true, 0
}
`

@(private = "file")
M26_SOLUTION :: `package main

import "core:crypto"
import "core:crypto/hmac"
import "core:encoding/hex"
import "core:math"
import "core:sync"

BURST_REQUESTS :: 7
USE_BAD_KEY    :: false

verify_hmac_signature :: proc(msg, key: []byte, sig_hex: string) -> (valid: bool, used_constant_time: bool) {
	mac: [32]byte
	hmac.sum(.SHA256, mac[:], msg, key)
	provided, dec_err := hex.decode(transmute([]byte)sig_hex, context.temp_allocator)
	if dec_err != nil || len(provided) != len(mac) {
		return false, true
	}
	return crypto.compare_constant_time(mac[:], provided) == 1, true
}

allow_request :: proc(b: ^Token_Bucket, now_ns: i64) -> (allowed: bool, retry_after_sec: int) {
	if sync.guard(&b.mu) {
		if now_ns > b.last_refill_ns {
			elapsed_sec := f64(now_ns - b.last_refill_ns) / 1e9
			b.tokens = min(b.capacity, b.tokens + elapsed_sec * b.refill_per_sec)
			b.last_refill_ns = now_ns
		}
		if b.tokens >= 1.0 {
			b.tokens -= 1.0
			return true, 0
		}
		need := 1.0 - b.tokens
		wait_sec := int(math.ceil(need / max(b.refill_per_sec, 0.1)))
		return false, max(wait_sec, 1)
	}
	return false, 1
}
`

@(private = "file")
M26_DARE_BAD_KEY :: `package main

import "core:crypto"
import "core:crypto/hmac"
import "core:encoding/hex"
import "core:math"
import "core:sync"

BURST_REQUESTS :: 7
USE_BAD_KEY    :: true

verify_hmac_signature :: proc(msg, key: []byte, sig_hex: string) -> (valid: bool, used_constant_time: bool) {
	mac: [32]byte
	hmac.sum(.SHA256, mac[:], msg, key)
	provided, dec_err := hex.decode(transmute([]byte)sig_hex, context.temp_allocator)
	if dec_err != nil || len(provided) != len(mac) {
		return false, true
	}
	return crypto.compare_constant_time(mac[:], provided) == 1, true
}

allow_request :: proc(b: ^Token_Bucket, now_ns: i64) -> (allowed: bool, retry_after_sec: int) {
	if sync.guard(&b.mu) {
		if now_ns > b.last_refill_ns {
			elapsed_sec := f64(now_ns - b.last_refill_ns) / 1e9
			b.tokens = min(b.capacity, b.tokens + elapsed_sec * b.refill_per_sec)
			b.last_refill_ns = now_ns
		}
		if b.tokens >= 1.0 {
			b.tokens -= 1.0
			return true, 0
		}
		need := 1.0 - b.tokens
		wait_sec := int(math.ceil(need / max(b.refill_per_sec, 0.1)))
		return false, max(wait_sec, 1)
	}
	return false, 1
}
`

@(private = "file")
M26_DARE_BURST :: `package main

import "core:crypto"
import "core:crypto/hmac"
import "core:encoding/hex"
import "core:math"
import "core:sync"

BURST_REQUESTS :: 12
USE_BAD_KEY    :: false

verify_hmac_signature :: proc(msg, key: []byte, sig_hex: string) -> (valid: bool, used_constant_time: bool) {
	mac: [32]byte
	hmac.sum(.SHA256, mac[:], msg, key)
	provided, dec_err := hex.decode(transmute([]byte)sig_hex, context.temp_allocator)
	if dec_err != nil || len(provided) != len(mac) {
		return false, true
	}
	return crypto.compare_constant_time(mac[:], provided) == 1, true
}

allow_request :: proc(b: ^Token_Bucket, now_ns: i64) -> (allowed: bool, retry_after_sec: int) {
	if sync.guard(&b.mu) {
		if now_ns > b.last_refill_ns {
			elapsed_sec := f64(now_ns - b.last_refill_ns) / 1e9
			b.tokens = min(b.capacity, b.tokens + elapsed_sec * b.refill_per_sec)
			b.last_refill_ns = now_ns
		}
		if b.tokens >= 1.0 {
			b.tokens -= 1.0
			return true, 0
		}
		need := 1.0 - b.tokens
		wait_sec := int(math.ceil(need / max(b.refill_per_sec, 0.1)))
		return false, max(wait_sec, 1)
	}
	return false, 1
}
`

@(private = "file")
M26_SOURCE_DIVE_EXCERPT :: `// Verified Odin core:crypto/hmac & SQLite C FFI seam (rest-api-starter/store.odin)
hmac.sum(.SHA256, mac[:], msg, key) // NOTE: msg comes BEFORE key!
valid := crypto.compare_constant_time(mac[:], provided) == 1
// Persistence: write temp file + os.rename for atomic JSON snapshots, OR swap store.odin
// behind a C FFI SQLite binding (foreign import sqlite "system:sqlite3").`

@(private = "file")
M27_STARTER :: `package main

import "core:fmt"
import "core:sync"

// BUG 1: /readyz ignores sync.atomic_load(&ops.draining) -> causes 502s during shutdown!
// BUG 2: Forgot sync.atomic_add(&ops.requests_total, 1) -> /metrics counter flatlines at 0!
route_ops_endpoint :: proc(path: string, ops: ^Ops_State) -> (status: int, content_type: string, body: string) {
	_ = sync.atomic_load(&ops.draining)
	switch path {
	case "/healthz":
		return 200, "application/json", ` + "`{\"status\":\"alive\"}`" + `
	case "/readyz":
		return 200, "application/json", ` + "`{\"status\":\"ready\"}`" + `
	case "/metrics":
		total := sync.atomic_load(&ops.requests_total)
		return 200, "text/plain; version=0.0.4", fmt.tprintf("http_requests_total %d\n", total)
	}
	return 404, "application/json", ` + "`{\"error\":\"not_found\"}`" + `
}
`

@(private = "file")
M27_SOLUTION :: `package main

import "core:fmt"
import "core:sync"

route_ops_endpoint :: proc(path: string, ops: ^Ops_State) -> (status: int, content_type: string, body: string) {
	_ = sync.atomic_add(&ops.requests_total, 1)
	switch path {
	case "/healthz":
		return 200, "application/json", ` + "`{\"status\":\"alive\"}`" + `
	case "/readyz":
		if sync.atomic_load(&ops.draining) {
			return 503, "application/json", ` + "`{\"status\":\"draining\"}`" + `
		}
		return 200, "application/json", ` + "`{\"status\":\"ready\"}`" + `
	case "/metrics":
		total := sync.atomic_load(&ops.requests_total)
		return 200, "text/plain; version=0.0.4", fmt.tprintf("http_requests_total %d\n", total)
	}
	return 404, "application/json", ` + "`{\"error\":\"not_found\"}`" + `
}
`

@(private = "file")
M27_DARE_FLATLINE :: `package main

import "core:fmt"
import "core:sync"

// Correctly returns 503 on /readyz when draining, but skips atomic_add so /metrics flatlines at 0!
route_ops_endpoint :: proc(path: string, ops: ^Ops_State) -> (status: int, content_type: string, body: string) {
	switch path {
	case "/healthz":
		return 200, "application/json", ` + "`{\"status\":\"alive\"}`" + `
	case "/readyz":
		if sync.atomic_load(&ops.draining) {
			return 503, "application/json", ` + "`{\"status\":\"draining\"}`" + `
		}
		return 200, "application/json", ` + "`{\"status\":\"ready\"}`" + `
	case "/metrics":
		total := sync.atomic_load(&ops.requests_total)
		return 200, "text/plain; version=0.0.4", fmt.tprintf("http_requests_total %d\n", total)
	}
	return 404, "application/json", ` + "`{\"error\":\"not_found\"}`" + `
}
`

@(private = "file")
M27_SOURCE_DIVE_EXCERPT :: `// Ephemeral loopback :0 HTTP integration testing (rest-api-starter/api_test.odin)
sock, err := net.listen_tcp({net.IP4_Loopback, 0})
bound, _  := net.bound_endpoint(sock)
// OS assigns a guaranteed-free port (bound.port) — tests run in parallel with zero port collisions,
// verify /readyz 200->503 drain + Prometheus /metrics, and pass -debug -sanitize:address with 0 leaks!`

MISSIONS_ACT5_REST := [5]Mission_Spec{
	{
		id            = "m23-http-framing",
		number        = 23,
		act           = 5,
		title         = "Hardened HTTP/1.1 Framing",
		subtitle      = "16 KiB header cap (`431`), 64 KiB body cap (`413`), smuggling defense (`400`) & slowloris deadlines",
		badge         = "ACT V · M23",
		file_name     = "http_framing.odin",
		minutes       = 14,
		harness_mode  = .Tracking_Harness,
		toy_kind      = "rest_framing",
		uses_mock_rl  = false,
		can_launch_rl = false,
		launch_kind   = "",
		goal_summary     = "`inspect_request_framing` allows `Transfer-Encoding` + duplicate `Content-Length` smuggling and oversized bodies — in 2 Edit & Run, reject `transfer-encoding` and duplicate/negative `content-length` with `400`, and reject `n > MAX_BODY_BYTES` with `413`, then RUN.",
		stage_hint       = "Smuggling & 256 KiB bodies slip past! Reject Transfer-Encoding & duplicate Content-Length (400) and cap body at 64 KiB (413)!",
		raw_harness_main = HARNESS_M23_MAIN,
		harness_note     = "Sibling bench_main.odin sends valid, CL+TE smuggled, duplicate Content-Length, and oversized HTTP/1.1 requests through `inspect_request_framing` — press T to inspect it.",
		starter_code     = M23_STARTER,
		solution_code    = M23_SOLUTION,
		lines            = {
			{6, `MAX_HEADER_BYTES :: 16 * 1024`, "header_gate", "Hard 16 KiB ceiling on HTTP headers (`431 Request Header Fields Too Large`) prevents memory-exhaustion header floods before any handler runs.", "Real servers pair bounded framing with `net.set_option(sock, .Receive_Timeout, ...)` against slowloris stalls."},
			{7, `MAX_BODY_BYTES   :: 64 * 1024`, "body_scale", "Hard 64 KiB ceiling on request bodies (`413 Payload Too Large`). Check `n > MAX_BODY_BYTES` BEFORE allocating a body buffer!", "Always reject oversized `Content-Length` before reading bytes off the TCP socket."},
			{24, `	header_text := text[:header_end]`, "header_gate", "**Sub-slicing** (`text[:header_end]` and `header_text[first_crlf + 2:]`) creates a zero-copy string view into the existing byte buffer — zero heap allocation!", "Half-open slice syntax `s[lo:hi]` omits `lo` for `0` and omits `hi` for `len(s)`."},
			{34, `		line := rest if next_crlf < 0 else rest[:next_crlf]`, "smuggle_gate", "Odin's Python-style ternary `a if cond else b` chooses between two values inline (equivalent to `cond ? a : b` from M9).", "Both ternary forms evaluate only the chosen branch."},
			{36, `		colon := strings.index_byte(line, ':')`, "smuggle_gate", "Single-quoted `':'` is a character (`rune`/byte) literal — distinct from double-quoted `\":\"` strings — matching `strings.index_byte`'s `u8` parameter.", "Use single quotes for single characters/runes and double quotes (or backticks) for strings."},
			{40, `		key := strings.to_lower(strings.trim_space(line[:colon]), context.temp_allocator)`, "smuggle_gate", "Bug #1 (Request Smuggling): Add `if key == \"transfer-encoding\" { return 400, 0 }`! Mixing `Transfer-Encoding` and `Content-Length` lets attackers smuggle hidden requests past reverse proxies.", "See RFC 9112 — rejecting `Transfer-Encoding` outright when unused eliminates CL.TE/TE.CL desync classes."},
			{42, `		if key == "content-length" {`, "cl_gate", "Bug #2: Track `has_cl := false` and return `400, 0` on a second `Content-Length` or invalid/negative value, and return `413, 0` if `n > MAX_BODY_BYTES`!", "Exact same hardened parser powers both `server/http.odin` and `rest-api-starter/http.odin`!"},
		},
		dares            = {
			{id = "smuggling_alert", label = "Dare: Send CL + TE Smuggled Request", code = M23_STARTER, hint = "Watch the brass inspector gate sound the CL+TE HTTP smuggling alarm!"},
			{id = "payload_overflow", label = "Dare: Send 256 KiB Oversized Body", code = M23_DARE_OVERFLOW, hint = "Tip the cargo scale immediately with 413 PAYLOAD TOO LARGE!"},
		},
		source_dive      = Source_Dive{
			title   = "Hardened HTTP/1.1 Framing (`server/http.odin` & `rest-api-starter/http.odin`)",
			path    = "rest-api-starter/http.odin",
			excerpt = M23_SOURCE_DIVE_EXCERPT,
			note    = "Every line you write here mirrors the exact TCP framing layer running in both this workshop server and `rest-api-starter/`.",
		},
		beat             = Level_Beat{
			id                  = "m23-http-framing",
			kind                = "teach",
			intended_difficulty = 3,
			rules               = {"K23"},
			new_concepts        = {"HTTP/1.1 CL+TE smuggling defense", "bounded 431/413 framing"},
			goal                = "Reject Transfer-Encoding and duplicate Content-Length with 400, enforce 16 KiB header (431) and 64 KiB body (413) caps.",
			minutes             = 14,
		},
	},
	{
		id               = "m24-router-arena",
		number           = 24,
		act              = 5,
		title            = "Router, Middleware & Request Arena",
		subtitle         = "`/api/v1/scores/:game` param extraction, `X-Request-Id`, `core:log`, CSRF `403` & per-request `virtual.Arena`",
		badge            = "ACT V · M24",
		file_name        = "router_middleware.odin",
		minutes          = 14,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "rest_router",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		launch_kind      = "",
		goal_summary     = "Every request leaks its `virtual.Arena`, allows cross-site POSTs, and drops `:game` — in 2 Edit & Run, add `defer destroy_req_arena(&arena, tracker)`, block `POST` with `sec_fetch_site == \"cross-site\"` (`403`), and slice `path[len(\"/api/v1/scores/\"):]`, then RUN.",
		stage_hint       = "Leaking request arenas, open CSRF POST, & empty :game — add defer destroy, 403 guard & slice :game!",
		provided_types   = HARNESS_M24_STATE,
		raw_harness_main = HARNESS_M24_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Arena_Tracker`, `init_req_arena`, and `destroy_req_arena`; sibling bench_main.odin sends `GET` and cross-site `POST` requests while tracking open arenas — press T to inspect both.",
		starter_code     = M24_STARTER,
		solution_code    = M24_SOLUTION,
		lines            = {
			{19, `	req_alloc := init_req_arena(&arena, tracker)`, "arena_tube", "Bug #1: Every HTTP request allocates scratch strings inside its own `virtual.Arena` (see `Arena_Tracker` in `bench_state.odin`, press `T`). Add `defer destroy_req_arena(&arena, tracker)` immediately so even `403`/`404` early returns leak 0 bytes!", "Per-request arenas wipe all temporary request memory in O(1) when the handler returns."},
			{21, `	req_id = fmt.tprintf("req-%04d", req_seq)`, "switchboard", "`fmt.tprintf` formats into `context.temp_allocator` (`t` = temp) so `req_id` stays valid for the caller's response even after the per-request arena below is destroyed!", "Compare `fmt.tprintf` (temp allocator) vs `fmt.aprintf(..., allocator = req_alloc)` on the next line."},
			{22, `	_ = fmt.aprintf("{\"requestId\":\"%s\",\"path\":\"%s\"}", req_id, path, allocator = req_alloc)`, "arena_tube", "`fmt.aprintf` allocates onto an explicit allocator (`a` = allocator, passed via named arg `allocator = req_alloc`) — everything formatted here is freed in one sweep by `destroy_req_arena`!", "Choosing `tprintf` vs `aprintf` controls exact memory lifetime without GC."},
			{25, `	_ = sec_fetch_site`, "csrf_bridge", "Bug #2: Replace this with `if method == \"POST\" && sec_fetch_site == \"cross-site\" { return 403, \"\", req_id }` so cross-site form/fetch mutations are blocked!", "Checking `Sec-Fetch-Site` is a zero-dependency modern CSRF barrier."},
			{26, `	if strings.has_prefix(path, "/api/v1/scores/") {`, "switchboard", "Bug #3: Sub-slice `game := path[len(\"/api/v1/scores/\"):]` (rejecting empty or nested `/` segments) and return `200, game, req_id`!", "Zero-allocation slice extraction parses REST path parameters at wire speed."},
		},
		dares            = {
			{id = "arena_leak_flood", label = "Dare: Drop `defer arena_destroy` (100 Reqs)", code = M24_DARE_LEAK_FLOOD, hint = "Flood 100 rapid requests until the amber memory sight-glass trips the leak alarm!"},
			{id = "csrf_blocked", label = "Dare: Send Cross-Site POST", code = M24_DARE_CSRF, hint = "Lift the brass drawbridge with 403 FORBIDDEN on a cross-site POST!"},
		},
		beat             = Level_Beat{
			id                  = "m24-router-arena",
			kind                = "practise",
			intended_difficulty = 3,
			rules               = {"K11", "K24"},
			new_concepts        = {"per-request virtual.Arena", "path params + Sec-Fetch-Site 403"},
			goal                = "Destroy every per-request virtual.Arena on return, block cross-site POST with 403, and extract :game from /api/v1/scores/:game.",
			minutes             = 14,
		},
	},
	{
		id               = "m25-json-contracts",
		number           = 25,
		act              = 5,
		title            = "Typed JSON Contracts & Envelopes",
		subtitle         = "`core:encoding/json`, `union #shared_nil` + `or_return`, `400 invalid_json` & `422 validation_failed`",
		badge            = "ACT V · M25",
		file_name        = "contracts.odin",
		minutes          = 14,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "rest_json",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		launch_kind      = "",
		goal_summary     = "`parse_score_strict` lets invalid players, unknown games, and 999M cheat scores return `200` — in 2 Edit & Run, validate `player` (2 to 24 bytes), `game` (`\"catbot86\"` or `\"brass_bastion\"`), and `score` (0 to 1_000_000) returning `Validation_Error`, then RUN.",
		stage_hint       = "Cheat scores pass with 200! Validate player (2 to 24), game (catbot86/brass_bastion), and score (0 to 1_000_000) -> 422!",
		provided_types   = HARNESS_M25_STATE,
		raw_harness_main = HARNESS_M25_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Score_Input :: struct` with JSON struct tags; sibling bench_main.odin sends valid, broken JSON, cheat score, and blank payloads through `decode_and_validate_score` — press T to inspect both.",
		starter_code     = M25_STARTER,
		solution_code    = M25_SOLUTION,
		lines            = {
			{15, `Api_Error :: union #shared_nil {`, "error_union", "`union #shared_nil` combines `json.Unmarshal_Error` and your domain `Validation_Error` into one clean error type compatible with `or_return`!", "No exceptions or hidden allocations — every failure mode is explicit in the return signature."},
			{21, `parse_score_strict :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, err: Api_Error) {`, "assay_scales", "Bug alert! Inspect `Score_Input` (`player`, `game`, `score`) in **Harness (`T`)**. After `json.unmarshal(...) or_return`, guard `len(input.player) < 2 || len(input.player) > 24`, `input.game != \"catbot86\" && input.game != \"brass_bastion\"`, and `input.score < 0 || input.score > 1_000_000`!", "Return a `Validation_Error` variant (`.Invalid_Player`, `.Invalid_Game`, `.Out_Of_Range`) so callers map it cleanly to HTTP 422."},
			{26, `decode_and_validate_score :: proc(body: []byte, alloc: mem.Allocator) -> (input: Score_Input, status: int, code: string) {`, "receipt_stamp", "Maps `nil` -> `200 ok`, `json.Unmarshal_Error` -> `400 invalid_json`, and `Validation_Error` -> `422 validation_failed`.", "Separating 400 (syntax) from 422 (domain rules) makes REST APIs predictable for clients."},
			{34, `		delete(parsed.player, alloc)`, "receipt_stamp", "Frees unmarshaled JSON strings on validation failure so even rejected 422 requests leak 0 bytes!", "Tracking_Allocator verifies 0 leaks across 200, 400, and 422 paths alike."},
		},
		dares            = {
			{id = "malformed_json_jam", label = "Dare: Send Broken JSON `{score: NaN`", code = M25_DARE_MALFORMED, hint = "Watch the brass stamp reject malformed syntax with 400 INVALID_JSON!"},
			{id = "cheat_score_422", label = "Dare: Submit 999M Cheat Score", code = M25_DARE_CHEAT_SCORE, hint = "Snap the validation calipers shut with 422 VALIDATION_FAILED!"},
		},
		beat             = Level_Beat{
			id                  = "m25-json-contracts",
			kind                = "practise",
			intended_difficulty = 3,
			rules               = {"K6", "K25"},
			new_concepts        = {"Api_Error union #shared_nil", "400 vs 422 JSON envelopes"},
			goal                = "Validate typed Score_Input JSON via union #shared_nil + or_return, returning 400 invalid_json, 422 validation_failed, and 200 ok with 0 leaks.",
			minutes             = 14,
		},
	},
	{
		id               = "m26-auth-ratelimit",
		number           = 26,
		act              = 5,
		title            = "HMAC Auth & Token-Bucket Limiter",
		subtitle         = "`hmac.sum(.SHA256, mac[:], msg, key)`, `compare_constant_time == 1`, `sync.Mutex` `429 Retry-After` & persistence",
		badge            = "ACT V · M26",
		file_name        = "auth_ratelimit.odin",
		minutes          = 15,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "rest_auth_rl",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		launch_kind      = "",
		goal_summary     = "`hmac.sum` has `(key, msg)` swapped, uses non-constant-time `==`, and `allow_request` never rate-limits — in 2 Edit & Run, pass `(msg, key)` to `hmac.sum`, compare with `crypto.compare_constant_time(...) == 1`, and guard/enforce `b.tokens >= 1.0` returning `(false, retry_sec)` under `sync.guard(&b.mu)`, then RUN.",
		stage_hint       = "Swapped HMAC args, timing leak ==, & unlimited burst — fix (msg, key), compare_constant_time == 1 & 429 bucket!",
		provided_types   = HARNESS_M26_STATE,
		raw_harness_main = HARNESS_M26_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Token_Bucket :: struct { mu: sync.Mutex, capacity, tokens, refill_per_sec: f64, last_refill_ns: i64 }`; sibling bench_main.odin tests HMAC verification and a 7-request burst — press T to inspect both.",
		starter_code     = M26_STARTER,
		solution_code    = M26_SOLUTION,
		lines            = {
			{14, `	hmac.sum(.SHA256, mac[:], key, msg)`, "hmac_tumbler", "Bug #1 (Verified Odin Gotcha!): `hmac.sum` takes `(algorithm, dst, msg, key)` — `msg` comes BEFORE `key`! Swap them to `hmac.sum(.SHA256, mac[:], msg, key)`.", "Swapped arguments silently produce valid-looking hex that never matches external HMAC clients."},
			{17, `	return computed_hex == sig_hex, false`, "timing_scope", "Bug #2 (Timing Attack!): Decode `sig_hex` using `hex.decode(transmute([]byte)sig_hex, context.temp_allocator)` — `transmute([]byte)sig_hex` reinterprets the `string` as raw bytes with zero copy — then compare via `crypto.compare_constant_time(mac[:], provided) == 1` (returns `int` 1/0, NOT `bool`!).", "Ordinary `==` exits on the first mismatched byte, leaking timing side channels to attackers."},
			{21, `allow_request :: proc(b: ^Token_Bucket, now_ns: i64) -> (allowed: bool, retry_after_sec: int) {`, "token_bucket", "Bug #3: Inspect `Token_Bucket` in **Harness (`T`)** (`mu: sync.Mutex`, `capacity: f64`, `tokens: f64`, `refill_per_sec: f64`, `last_refill_ns: i64`). Wrap refills and token checks inside `if sync.guard(&b.mu) { ... }` so concurrent requests never race on `b.tokens`.", "A mutex-guarded Token Bucket handles smooth bursts while enforcing steady sustained RPS."},
			{24, `	b.tokens -= 1.0`, "token_bucket", "Only deduct `1.0` when `b.tokens >= 1.0`; otherwise add `import \"core:math\"` and return `(false, max(int(math.ceil((1.0 - b.tokens) / max(b.refill_per_sec, 0.1))), 1))` so callers emit `429 Too Many Requests` + `Retry-After`!", "Pair with atomic temp-file + rename persistence (or SQLite C FFI) in `rest-api-starter/store.odin`."},
		},
		dares            = {
			{id = "timing_leak_warn", label = "Dare: Wrong HMAC Key / Forged Signature", code = M26_DARE_BAD_KEY, hint = "Click the 401 UNAUTHORIZED padlock shut in constant time!"},
			{id = "rate_limit_burst", label = "Dare: Burst 12 Requests Against Cap-5 Bucket", code = M26_DARE_BURST, hint = "Empty the brass token hopper and stamp 429 RETRY-AFTER: 1s on requests 6–12!"},
		},
		source_dive      = Source_Dive{
			title   = "Odin HMAC-SHA256, Constant-Time Verify & SQLite C FFI Seam",
			path    = "rest-api-starter/auth.odin",
			excerpt = M26_SOURCE_DIVE_EXCERPT,
			note    = "Remember the two verified Odin crypto rules: `hmac.sum(.SHA256, dst, msg, key)` puts `msg` first, and `compare_constant_time` returns `int` (`1` or `0`).",
		},
		beat             = Level_Beat{
			id                  = "m26-auth-ratelimit",
			kind                = "twist",
			intended_difficulty = 4,
			rules               = {"K18", "K26"},
			new_concepts        = {"hmac.sum + compare_constant_time", "thread-safe Token_Bucket 429"},
			goal                = "Verify HMAC-SHA256 in constant time with (msg, key) order and enforce mutex-guarded 429 Retry-After rate limiting.",
			minutes             = 15,
		},
	},
	{
		id               = "m27-prod-ops",
		number           = 27,
		act              = 5,
		title            = "Prod Ops, Drain & Ephemeral `:0` Tests",
		subtitle         = "`/healthz`, `/readyz` (`200 -> 503` drain), atomic Prometheus `/metrics` & real loopback `:0` TCP test",
		badge            = "ACT V · M27",
		file_name        = "prod_ops.odin",
		minutes          = 15,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "rest_prod_ops",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		launch_kind      = "",
		goal_summary     = "`/readyz` still returns `200` while draining and `/metrics` flatlines at `0` — in 2 Edit & Run, increment `_ = sync.atomic_add(&ops.requests_total, 1)` on every request and return `503` from `/readyz` when `sync.atomic_load(&ops.draining)` is true, then RUN.",
		stage_hint       = "/readyz causes 502 during drain & /metrics stays 0 — flip /readyz to 503 on draining + atomic_add requests_total!",
		provided_types   = HARNESS_M27_STATE,
		raw_harness_main = HARNESS_M27_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Ops_State :: struct { draining: bool, requests_total: i64 }`; sibling bench_main.odin binds a real `127.0.0.1:0` loopback TCP server and sends 4 live HTTP requests — press T to inspect both.",
		starter_code     = M27_STARTER,
		solution_code    = M27_SOLUTION,
		lines            = {
			{8, `route_ops_endpoint :: proc(path: string, ops: ^Ops_State) -> (status: int, content_type: string, body: string) {`, "ops_console", "Inspect `Ops_State` (`draining: bool`, `requests_total: i64`) and the real `127.0.0.1:0` loopback TCP test server in **Harness (`T`)** — it fires 4 live HTTP requests with 0 leaks!", "Binding port `:0` lets the OS pick a free port so integration tests never collide in CI."},
			{9, `	_ = sync.atomic_load(&ops.draining)`, "metrics_dial", "Bug #1: Increment `_ = sync.atomic_add(&ops.requests_total, 1)` at the top of `route_ops_endpoint` so Prometheus `/metrics` counts every live HTTP request lock-free!", "Lock-free atomic counters add near-zero latency on the hot HTTP path."},
			{13, `	case "/readyz":`, "readyz_lamp", "Bug #2: Check `if sync.atomic_load(&ops.draining)` and return `503, \"application/json\",` `` `{\"status\":\"draining\"}` ``! Notice Odin's **raw backtick strings** (`` `...` ``) keep JSON quotes clean with zero backslash escaping.", "Keep `/healthz` returning `200` (process alive) while `/readyz` flips to `503` during graceful drain."},
			{16, `		total := sync.atomic_load(&ops.requests_total)`, "metrics_dial", "Exposes `http_requests_total <n>` in standard Prometheus `text/plain; version=0.0.4` format — ready to scrape behind `rest-api-starter/Caddyfile` & `Dockerfile`!", "Check out `rest-api-starter/` and Act V Blueprints to deploy your own Brass Arcade Leaderboard API!"},
		},
		dares         = {
			{id = "drain_502_hazard", label = "Dare: Keep `/readyz` = 200 During Shutdown", code = M27_STARTER, hint = "Watch the load-balancer gauge flash 502 BAD GATEWAY as traffic hits a draining socket!"},
			{id = "metrics_flatline", label = "Dare: Skip Atomic Counter", code = M27_DARE_FLATLINE, hint = "Watch the Prometheus /metrics dial stay flatlined at 0 despite live requests!"},
		},
		source_dive   = Source_Dive{
			title   = "Real Ephemeral `:0` Loopback Integration Tests (`rest-api-starter/api_test.odin`)",
			path    = "rest-api-starter/api_test.odin",
			excerpt = M27_SOURCE_DIVE_EXCERPT,
			note    = "Run `odin test rest-api-starter -debug -sanitize:address` to exercise the full production REST API over real TCP sockets with 0 leaks!",
		},
		beat          = Level_Beat{
			id                  = "m27-prod-ops",
			kind                = "climax",
			intended_difficulty = 5,
			rules               = {"K21", "K27"},
			new_concepts        = {"/readyz 200->503 graceful drain", "ephemeral :0 TCP test + /metrics"},
			goal                = "Bind 127.0.0.1:0, pass /healthz 200, flip /readyz 200->503 on atomic draining, count atomic Prometheus /metrics, and exit with 0 leaks.",
			minutes             = 15,
		},
	},
}

@(private = "file")
HARNESS_M23_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"

@(private = "file")
Bench_M23_Event :: struct {
	ok:                bool ` + "`json:\"ok\"`" + `,
	http_status:       int  ` + "`json:\"httpStatus\"`" + `,
	smuggling_blocked: bool ` + "`json:\"smugglingBlocked\"`" + `,
	body_cap_enforced: bool ` + "`json:\"bodyCapEnforced\"`" + `,
}

main :: proc() {
	valid_req := "POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:8080\r\nContent-Length: 14\r\n\r\n{\"score\":1200}"
	ok_code, ok_len := inspect_request_framing(transmute([]byte)valid_req)

	te_req := "POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:8080\r\nTransfer-Encoding: chunked\r\nContent-Length: 4\r\n\r\n0\r\n\r\n"
	te_code, _ := inspect_request_framing(transmute([]byte)te_req)

	dup_req := "POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:8080\r\nContent-Length: 2\r\nContent-Length: 2\r\n\r\n{}"
	dup_code, _ := inspect_request_framing(transmute([]byte)dup_req)

	big_req := fmt.tprintf("POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:8080\r\nContent-Length: %d\r\n\r\n", MAX_BODY_BYTES + 1024)
	big_code, _ := inspect_request_framing(transmute([]byte)big_req)

	demo_req := fmt.tprintf("POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:8080\r\nContent-Length: %d\r\n\r\n", DEMO_BODY_BYTES)
	demo_code, _ := inspect_request_framing(transmute([]byte)demo_req)

	smuggling_blocked := (te_code == 400 && dup_code == 400)
	body_cap_enforced := (big_code == 413)
	valid_ok := (ok_code == 200 && ok_len == 14)

	reported_status := demo_code
	if !smuggling_blocked {
		reported_status = te_code
	}

	evt := Bench_M23_Event{
		ok                = valid_ok && smuggling_blocked && body_cap_enforced && demo_code == 200,
		http_status       = reported_status,
		smuggling_blocked = smuggling_blocked,
		body_cap_enforced = body_cap_enforced,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M24_STATE :: `package main

import "core:mem"
import "core:mem/virtual"

Arena_Tracker :: struct {
	open_arenas:      int,
	destroyed_arenas: int,
}

init_req_arena :: proc(a: ^virtual.Arena, tr: ^Arena_Tracker) -> mem.Allocator {
	_ = virtual.arena_init_growing(a)
	tr.open_arenas += 1
	return virtual.arena_allocator(a)
}

destroy_req_arena :: proc(a: ^virtual.Arena, tr: ^Arena_Tracker) {
	virtual.arena_destroy(a)
	tr.open_arenas -= 1
	tr.destroyed_arenas += 1
}
`

@(private = "file")
HARNESS_M24_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"

@(private = "file")
Bench_M24_Event :: struct {
	ok:              bool   ` + "`json:\"ok\"`" + `,
	http_status:     int    ` + "`json:\"httpStatus\"`" + `,
	route_matched:   string ` + "`json:\"routeMatched\"`" + `,
	request_id:      string ` + "`json:\"requestId\"`" + `,
	arena_destroyed: bool   ` + "`json:\"arenaDestroyed\"`" + `,
	arena_leaks:     int    ` + "`json:\"arenaLeaks\"`" + `,
	leaks:           int    ` + "`json:\"leaks\"`" + `,
}

main :: proc() {
	orig := context.allocator
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, orig)
	context.allocator = mem.tracking_allocator(&track)

	tr: Arena_Tracker
	last_status := 0
	last_game := ""
	last_req_id := ""

	for i in 1 ..= REQUEST_RUNS {
		st, g, rid := handle_api_request("GET", "/api/v1/scores/brass_bastion", "same-origin", i, &tr)
		last_status = st
		last_game = g
		last_req_id = rid
	}

	csrf_status, _, _ := handle_api_request("POST", "/api/v1/scores/catbot86", "cross-site", REQUEST_RUNS + 1, &tr)
	csrf_ok := (csrf_status == 403)

	context.allocator = orig
	leaks := len(track.allocation_map)
	mem.tracking_allocator_destroy(&track)

	reported_status := last_status
	if DEMO_CSRF_POST {
		reported_status = csrf_status
	}

	arena_destroyed := (tr.open_arenas == 0 && tr.destroyed_arenas >= REQUEST_RUNS + 1)
	evt := Bench_M24_Event{
		ok              = (last_status == 200 && last_game == "brass_bastion" && len(last_req_id) > 0 && csrf_ok && arena_destroyed && leaks == 0 && !DEMO_CSRF_POST),
		http_status     = reported_status,
		route_matched   = last_game,
		request_id      = last_req_id,
		arena_destroyed = arena_destroyed,
		arena_leaks     = tr.open_arenas,
		leaks           = leaks,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M25_STATE :: `package main

Score_Input :: struct {
	player: string ` + "`json:\"player\"`" + `,
	game:   string ` + "`json:\"game\"`" + `,
	score:  int    ` + "`json:\"score\"`" + `,
}
`

@(private = "file")
HARNESS_M25_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"

@(private = "file")
Bench_M25_Event :: struct {
	ok:          bool   ` + "`json:\"ok\"`" + `,
	http_status: int    ` + "`json:\"httpStatus\"`" + `,
	json_valid:  bool   ` + "`json:\"jsonValid\"`" + `,
	error_code:  string ` + "`json:\"errorCode\"`" + `,
	leaks:       int    ` + "`json:\"leaks\"`" + `,
}

main :: proc() {
	orig := context.allocator
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, orig)
	tracked := mem.tracking_allocator(&track)

	good_body := ` + "`{\"player\":\"kenji\",\"game\":\"catbot86\",\"score\":4200}`" + `
	good_in, good_st, good_code := decode_and_validate_score(transmute([]byte)string(good_body), tracked)
	good_ok := (good_st == 200 && good_code == "ok" && good_in.player == "kenji" && good_in.game == "catbot86" && good_in.score == 4200)
	delete(good_in.player, tracked)
	delete(good_in.game, tracked)

	bad_json := "{score: NaN"
	_, bad_st, bad_code := decode_and_validate_score(transmute([]byte)string(bad_json), tracked)
	bad_json_ok := (bad_st == 400 && bad_code == "invalid_json")

	cheat_body := ` + "`{\"player\":\"cheater\",\"game\":\"catbot86\",\"score\":999999999}`" + `
	cheat_in, cheat_st, cheat_code := decode_and_validate_score(transmute([]byte)string(cheat_body), tracked)
	delete(cheat_in.player, tracked)
	delete(cheat_in.game, tracked)
	cheat_ok := (cheat_st == 422 && cheat_code == "validation_failed")

	blank_body := ` + "`{\"player\":\"x\",\"game\":\"unknown\",\"score\":-5}`" + `
	blank_in, blank_st, blank_code := decode_and_validate_score(transmute([]byte)string(blank_body), tracked)
	delete(blank_in.player, tracked)
	delete(blank_in.game, tracked)
	blank_ok := (blank_st == 422 && blank_code == "validation_failed")

	demo_status := 200
	demo_code := "ok"
	if len(DEMO_PAYLOAD) > 0 {
		d_in, d_st, d_code := decode_and_validate_score(transmute([]byte)string(DEMO_PAYLOAD), tracked)
		delete(d_in.player, tracked)
		delete(d_in.game, tracked)
		demo_status = d_st
		demo_code = d_code
	} else if !cheat_ok {
		demo_status = cheat_st
		demo_code = "cheat_unblocked"
	}

	leaks := len(track.allocation_map)
	mem.tracking_allocator_destroy(&track)

	evt := Bench_M25_Event{
		ok          = (len(DEMO_PAYLOAD) == 0 && good_ok && bad_json_ok && cheat_ok && blank_ok && leaks == 0),
		http_status = demo_status,
		json_valid  = (demo_status != 400),
		error_code  = demo_code,
		leaks       = leaks,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M26_STATE :: `package main

import "core:sync"

Token_Bucket :: struct {
	mu:             sync.Mutex,
	capacity:       f64,
	tokens:         f64,
	refill_per_sec: f64,
	last_refill_ns: i64,
}
`

@(private = "file")
HARNESS_M26_MAIN :: `package main

import "core:crypto/hmac"
import "core:encoding/hex"
import "core:encoding/json"
import "core:fmt"
import "core:mem"

@(private = "file")
Bench_M26_Event :: struct {
	ok:               bool ` + "`json:\"ok\"`" + `,
	http_status:      int  ` + "`json:\"httpStatus\"`" + `,
	hmac_valid:       bool ` + "`json:\"hmacValid\"`" + `,
	constant_time_ok: bool ` + "`json:\"constantTimeOk\"`" + `,
	rate_limited:     int  ` + "`json:\"rateLimited\"`" + `,
	retry_after_sec:  int  ` + "`json:\"retryAfterSec\"`" + `,
	leaks:            int  ` + "`json:\"leaks\"`" + `,
}

main :: proc() {
	orig := context.allocator
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, orig)
	context.allocator = mem.tracking_allocator(&track)

	msg := transmute([]byte)string(` + "`{\"player\":\"kenji\",\"game\":\"brass_bastion\",\"score\":8800}`" + `)
	secret := transmute([]byte)string("brass-workshop-hmac-key")
	wrong_secret := transmute([]byte)string("forged-attacker-key")

	expected_mac: [32]byte
	hmac.sum(.SHA256, expected_mac[:], msg, secret)
	valid_sig := string(hex.encode(expected_mac[:], context.temp_allocator))

	check_key := wrong_secret if USE_BAD_KEY else secret
	valid_ok, ct_ok := verify_hmac_signature(msg, check_key, valid_sig)
	forged_ok, _ := verify_hmac_signature(msg, secret, "0000000000000000000000000000000000000000000000000000000000000000")

	now_ns: i64 = 1_000_000_000
	bucket := Token_Bucket{
		capacity       = 5.0,
		tokens         = 5.0,
		refill_per_sec = 1.0,
		last_refill_ns = now_ns,
	}

	allowed_count := 0
	limited_count := 0
	max_retry := 0
	for _ in 0 ..< BURST_REQUESTS {
		allowed, retry_sec := allow_request(&bucket, now_ns)
		if allowed {
			allowed_count += 1
		} else {
			limited_count += 1
			if retry_sec > max_retry {
				max_retry = retry_sec
			}
		}
	}

	context.allocator = orig
	leaks := len(track.allocation_map)
	mem.tracking_allocator_destroy(&track)

	expected_limited := max(BURST_REQUESTS - 5, 0)
	http_status := 200
	if !valid_ok {
		http_status = 401
	} else if limited_count > 0 {
		http_status = 429
	}

	evt := Bench_M26_Event{
		ok               = (!USE_BAD_KEY && valid_ok && !forged_ok && ct_ok && allowed_count == 5 && limited_count == expected_limited && max_retry >= 1 && leaks == 0),
		http_status      = http_status,
		hmac_valid       = valid_ok && !forged_ok,
		constant_time_ok = ct_ok,
		rate_limited     = limited_count,
		retry_after_sec  = max_retry,
		leaks            = leaks,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M27_STATE :: `package main

Ops_State :: struct {
	draining:       bool,
	requests_total: i64,
}
`

@(private = "file")
HARNESS_M27_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"
import "core:net"
import "core:strconv"
import "core:strings"
import "core:sync"
import "core:thread"
import "core:time"

@(private = "file")
Bench_M27_Event :: struct {
	ok:               bool ` + "`json:\"ok\"`" + `,
	http_status:      int  ` + "`json:\"httpStatus\"`" + `,
	health_ok:        bool ` + "`json:\"healthOk\"`" + `,
	drained_cleanly:  bool ` + "`json:\"drainedCleanly\"`" + `,
	metrics_requests: int  ` + "`json:\"metricsRequests\"`" + `,
	ephemeral_port:   int  ` + "`json:\"ephemeralPort\"`" + `,
	leaks:            int  ` + "`json:\"leaks\"`" + `,
}

@(private = "file")
Mini_Server_Ctx :: struct {
	listen_sock: net.TCP_Socket,
	ops:         ^Ops_State,
	max_reqs:    int,
}

@(private = "file")
mini_server_proc :: proc(ctx: ^Mini_Server_Ctx) {
	for _ in 0 ..< ctx.max_reqs {
		client, _, err := net.accept_tcp(ctx.listen_sock)
		if err != nil {
			return
		}
		buf: [1024]byte
		_ = net.set_option(client, .Receive_Timeout, 2 * time.Second)
		n, _ := net.recv_tcp(client, buf[:])
		path := "/"
		if n > 0 {
			req_str := string(buf[:n])
			if crlf := strings.index(req_str, "\r\n"); crlf > 0 {
				parts := strings.split(req_str[:crlf], " ", context.temp_allocator)
				if len(parts) >= 2 {
					path = parts[1]
				}
			}
		}
		status, ctype, body := route_ops_endpoint(path, ctx.ops)
		status_text := "OK"
		if status == 503 {
			status_text = "Service Unavailable"
		} else if status == 404 {
			status_text = "Not Found"
		}
		resp := fmt.tprintf(
			"HTTP/1.1 %d %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s",
			status, status_text, ctype, len(body), body,
		)
		_, _ = net.send_tcp(client, transmute([]byte)resp)
		net.close(client)
		free_all(context.temp_allocator)
	}
}

@(private = "file")
http_get_loopback :: proc(port: int, path: string) -> (status_code: int, body: string) {
	sock, err := net.dial_tcp_from_endpoint(net.Endpoint{address = net.IP4_Loopback, port = port})
	if err != nil {
		return 0, ""
	}
	defer net.close(sock)
	_ = net.set_option(sock, .Receive_Timeout, 2 * time.Second)
	req := fmt.tprintf("GET %s HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nConnection: close\r\n\r\n", path, port)
	_, _ = net.send_tcp(sock, transmute([]byte)req)

	buf: [2048]byte
	total := 0
	for total < len(buf) {
		n, r_err := net.recv_tcp(sock, buf[total:])
		if n > 0 {
			total += n
		}
		if n == 0 || r_err != nil {
			break
		}
	}
	raw := string(buf[:total])
	if sp1 := strings.index_byte(raw, ' '); sp1 > 0 && sp1 + 4 <= len(raw) {
		if parsed, ok := strconv.parse_int(raw[sp1 + 1 : sp1 + 4]); ok {
			status_code = parsed
		}
	}
	if idx := strings.index(raw, "\r\n\r\n"); idx >= 0 {
		body = strings.clone(raw[idx + 4:], context.temp_allocator)
	}
	return status_code, body
}

main :: proc() {
	orig := context.allocator
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, orig)
	context.allocator = mem.tracking_allocator(&track)

	listen_sock, l_err := net.listen_tcp(net.Endpoint{address = net.IP4_Loopback, port = 0})
	if l_err != nil {
		return
	}
	bound, _ := net.bound_endpoint(listen_sock)

	ops: Ops_State
	sctx := Mini_Server_Ctx{listen_sock = listen_sock, ops = &ops, max_reqs = 4}
	srv := thread.create_and_start_with_poly_data(&sctx, mini_server_proc)

	h_code, _ := http_get_loopback(bound.port, "/healthz")
	r1_code, _ := http_get_loopback(bound.port, "/readyz")
	sync.atomic_store(&ops.draining, true)
	r2_code, _ := http_get_loopback(bound.port, "/readyz")
	m_code, m_body := http_get_loopback(bound.port, "/metrics")

	thread.join(srv)
	thread.destroy(srv)
	net.close(listen_sock)

	context.allocator = orig
	leaks := len(track.allocation_map)
	mem.tracking_allocator_destroy(&track)

	health_ok := (h_code == 200 && r1_code == 200)
	drained_cleanly := (r2_code == 503)
	metrics_val := int(sync.atomic_load(&ops.requests_total))
	metrics_ok := (m_code == 200 && strings.contains(m_body, "http_requests_total") && metrics_val >= 4)

	evt := Bench_M27_Event{
		ok               = (bound.port > 0 && health_ok && drained_cleanly && metrics_ok && leaks == 0),
		http_status      = r2_code,
		health_ok        = health_ok,
		drained_cleanly  = drained_cleanly,
		metrics_requests = metrics_val,
		ephemeral_port   = bound.port,
		leaks            = leaks,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

build_act5_sandbox_files :: proc(
	mission_id: string,
	nonce: string,
	files: ^[dynamic]Sandbox_File,
	alloc: mem.Allocator,
) -> bool {
	switch mission_id {
	case "m23-http-framing":
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M23_MAIN, nonce, alloc)})
		return true
	case "m24-router-arena":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M24_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M24_MAIN, nonce, alloc)})
		return true
	case "m25-json-contracts":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M25_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M25_MAIN, nonce, alloc)})
		return true
	case "m26-auth-ratelimit":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M26_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M26_MAIN, nonce, alloc)})
		return true
	case "m27-prod-ops":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M27_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M27_MAIN, nonce, alloc)})
		return true
	}
	return false
}
