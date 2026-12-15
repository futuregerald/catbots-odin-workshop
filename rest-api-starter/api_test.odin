package rest_api

import "core:fmt"
import "core:mem"
import "core:mem/virtual"
import "core:net"
import "core:os"
import "core:path/filepath"
import "core:strings"
import "core:testing"
import "core:time"

@(private = "file")
send_raw_http :: proc(port: int, payload: string, alloc: mem.Allocator) -> (response: string, ok: bool) {
	sock, err := net.dial_tcp_from_endpoint(net.Endpoint{address = net.IP4_Loopback, port = port})
	if err != nil {
		return "", false
	}
	defer net.close(sock)

	_ = net.set_option(sock, .Receive_Timeout, 5 * time.Second)
	_ = net.set_option(sock, .Send_Timeout, 5 * time.Second)

	bytes := transmute([]byte)payload
	sent := 0
	for sent < len(bytes) {
		n, s_err := net.send_tcp(sock, bytes[sent:])
		if n <= 0 || s_err != nil {
			return "", false
		}
		sent += n
	}

	out := make([dynamic]byte, 0, 2048, alloc)
	buf: [4096]byte
	for {
		n, r_err := net.recv_tcp(sock, buf[:])
		if n > 0 {
			append(&out, ..buf[:n])
		}
		if n == 0 || r_err != nil {
			break
		}
	}
	return string(out[:]), true
}

@(test)
test_hmac_and_token_bucket_unit :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	msg := transmute([]byte)string(`{"player":"kenji","game":"catbot86","score":5500}`)
	key := transmute([]byte)string("super-secret-brass-key")
	sig := compute_hmac_hex(msg, key, context.temp_allocator)

	testing.expect(t, verify_hmac_signature(msg, key, sig), "valid raw hex HMAC must pass")
	testing.expect(t, verify_hmac_signature(msg, key, fmt.tprintf("sha256=%s", sig)), "valid sha256= prefixed HMAC must pass")
	testing.expect(t, !verify_hmac_signature(msg, transmute([]byte)string("wrong-key"), sig), "wrong key must fail")
	testing.expect(t, !verify_hmac_signature(msg, key, "deadbeef"), "truncated sig must fail")

	rl: Rate_Limiter
	rate_limiter_init(&rl, 3.0, 1.0, context.allocator)
	defer rate_limiter_destroy(&rl)

	now: i64 = 10_000_000_000
	for _ in 0 ..< 3 {
		ok, retry := rate_limiter_allow(&rl, "client-a", now)
		testing.expect(t, ok && retry == 0, "first 3 requests inside cap-3 burst must pass")
	}
	ok4, retry4 := rate_limiter_allow(&rl, "client-a", now)
	testing.expect(t, !ok4 && retry4 >= 1, "4th instant request must be rate limited with retry >= 1")

	ok_after, _ := rate_limiter_allow(&rl, "client-a", now + 2_000_000_000)
	testing.expect(t, ok_after, "bucket must refill after 2 seconds")
}

@(test)
test_ephemeral_loopback_integration_and_zero_leaks :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, context.allocator)
	old_alloc := context.allocator
	context.allocator = mem.tracking_allocator(&track)
	defer {
		context.allocator = old_alloc
		testing.expect_value(t, len(track.allocation_map), 0)
		testing.expect_value(t, len(track.bad_free_array), 0)
		mem.tracking_allocator_destroy(&track)
	}

	arena: virtual.Arena
	testing.expect(t, virtual.arena_init_growing(&arena) == nil, "arena init")
	defer virtual.arena_destroy(&arena)
	scratch := virtual.arena_allocator(&arena)

	tmp_dir, mk_err := os.make_directory_temp("", "brass-rest-api-test-*", scratch)
	testing.expect(t, mk_err == nil, "make temp dir for persistence test")
	defer _ = os.remove_all(tmp_dir)
	data_file, _ := filepath.join({tmp_dir, "scores.json"}, scratch)

	secret := "integration-hmac-secret"
	srv, ok_start := start_api_server(Server_Config{
		host           = "127.0.0.1",
		port           = 0,
		hmac_secret    = secret,
		data_file      = data_file,
		rate_limit_cap = 3.0,
		rate_limit_rps = 0.5,
	}, context.allocator)
	testing.expect(t, ok_start && srv != nil && srv.port > 0, "ephemeral :0 REST server must start")
	p := srv.port

	// 1. GET /healthz -> 200
	r_health, ok1 := send_raw_http(p, fmt.tprintf("GET /healthz HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch)
	testing.expect(t, ok1 && strings.has_prefix(r_health, "HTTP/1.1 200 OK") && strings.contains(r_health, `"alive"`), "/healthz -> 200")
	testing.expect(t, strings.contains(r_health, "X-Request-Id: req-"), "response must include X-Request-Id")

	// 2. GET /readyz before drain -> 200
	r_ready1, ok2 := send_raw_http(p, fmt.tprintf("GET /readyz HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch)
	testing.expect(t, ok2 && strings.has_prefix(r_ready1, "HTTP/1.1 200 OK"), "/readyz before drain -> 200")

	// 3. HTTP smuggling defenses -> 400
	r_te, _ := send_raw_http(p, fmt.tprintf("POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n", p), scratch)
	testing.expect(t, strings.has_prefix(r_te, "HTTP/1.1 400 Bad Request"), "Transfer-Encoding -> 400")

	r_dup, _ := send_raw_http(p, fmt.tprintf("POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nContent-Length: 2\r\nContent-Length: 2\r\n\r\n{}", p), scratch)
	testing.expect(t, strings.has_prefix(r_dup, "HTTP/1.1 400 Bad Request"), "duplicate Content-Length -> 400")

	// 4. Oversized payload > 64 KiB -> 413
	r_big, _ := send_raw_http(p, fmt.tprintf("POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nContent-Type: application/json\r\nContent-Length: %d\r\n\r\n", p, MAX_BODY_BYTES + 128), scratch)
	testing.expect(t, strings.has_prefix(r_big, "HTTP/1.1 413 Payload Too Large"), "body > 64 KiB -> 413")

	// 5. Missing/forged HMAC -> 401
	good_body := `{"player":"kenji","game":"catbot86","score":9400}`
	r_unauth, _ := send_raw_http(p, fmt.tprintf(
		"POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nContent-Type: application/json\r\nX-Client-Id: auth-test\r\nX-Signature: 0000000000000000000000000000000000000000000000000000000000000000\r\nContent-Length: %d\r\n\r\n%s",
		p, len(good_body), good_body,
	), scratch)
	testing.expect(t, strings.has_prefix(r_unauth, "HTTP/1.1 401 Unauthorized"), "forged HMAC -> 401")

	// 6. Valid HMAC + cheat score -> 422
	cheat_body := `{"player":"cheater","game":"catbot86","score":999999999}`
	cheat_sig := compute_hmac_hex(transmute([]byte)cheat_body, transmute([]byte)secret, scratch)
	r_422, _ := send_raw_http(p, fmt.tprintf(
		"POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nContent-Type: application/json\r\nX-Client-Id: val-test\r\nX-Signature: %s\r\nContent-Length: %d\r\n\r\n%s",
		p, cheat_sig, len(cheat_body), cheat_body,
	), scratch)
	testing.expect(t, strings.has_prefix(r_422, "HTTP/1.1 422 Unprocessable Entity") && strings.contains(r_422, "validation_failed"), "cheat score -> 422")

	// 7. Valid HMAC + valid score -> 201 Created & persisted
	good_sig := compute_hmac_hex(transmute([]byte)good_body, transmute([]byte)secret, scratch)
	r_201, _ := send_raw_http(p, fmt.tprintf(
		"POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nContent-Type: application/json\r\nX-Client-Id: score-test\r\nX-Signature: sha256=%s\r\nContent-Length: %d\r\n\r\n%s",
		p, good_sig, len(good_body), good_body,
	), scratch)
	testing.expect(t, strings.has_prefix(r_201, "HTTP/1.1 201 Created") && strings.contains(r_201, `"persisted":true`), "valid signed score -> 201")

	// 8. GET /api/v1/scores?game=catbot86 returns stored entry
	r_list, _ := send_raw_http(p, fmt.tprintf("GET /api/v1/scores?game=catbot86 HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch)
	testing.expect(t, strings.has_prefix(r_list, "HTTP/1.1 200 OK") && strings.contains(r_list, `"kenji"`) && strings.contains(r_list, `9400`), "GET scores returns persisted entry")

	// 9. Rate-limit burst on cap-3 client -> 4th request returns 429 + Retry-After
	got_429 := false
	has_retry_hdr := false
	for _ in 0 ..< 5 {
		r_rl, _ := send_raw_http(p, fmt.tprintf(
			"POST /api/v1/scores HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nContent-Type: application/json\r\nX-Client-Id: burst-client\r\nX-Signature: %s\r\nContent-Length: %d\r\n\r\n%s",
			p, good_sig, len(good_body), good_body,
		), scratch)
		if strings.has_prefix(r_rl, "HTTP/1.1 429 Too Many Requests") {
			got_429 = true
			if strings.contains(r_rl, "Retry-After:") {
				has_retry_hdr = true
			}
		}
	}
	testing.expect(t, got_429 && has_retry_hdr, "burst past cap-3 must trigger 429 + Retry-After")

	// 10. Graceful drain flips /readyz from 200 -> 503 while /metrics reports atomic counts
	begin_drain(srv)
	r_ready2, _ := send_raw_http(p, fmt.tprintf("GET /readyz HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch)
	testing.expect(t, strings.has_prefix(r_ready2, "HTTP/1.1 503 Service Unavailable"), "/readyz after drain -> 503")

	r_metrics, _ := send_raw_http(p, fmt.tprintf("GET /metrics HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch)
	testing.expect(t, strings.has_prefix(r_metrics, "HTTP/1.1 200 OK") && strings.contains(r_metrics, "http_requests_total") && strings.contains(r_metrics, "http_rate_limited_total"), "/metrics must expose Prometheus counters")

	stop_api_server(srv)

	// 11. Restart a fresh server on the same data_file and verify persistence round-trip!
	srv2, ok_start2 := start_api_server(Server_Config{
		host        = "127.0.0.1",
		port        = 0,
		hmac_secret = secret,
		data_file   = data_file,
	}, context.allocator)
	testing.expect(t, ok_start2 && srv2 != nil, "second server must reload persisted scores")
	defer stop_api_server(srv2)

	r_reload, _ := send_raw_http(srv2.port, fmt.tprintf("GET /api/v1/scores/catbot86 HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", srv2.port), scratch)
	testing.expect(t, strings.has_prefix(r_reload, "HTTP/1.1 200 OK") && strings.contains(r_reload, `"kenji"`) && strings.contains(r_reload, `9400`), "persisted score must survive restart")
}
