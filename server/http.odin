package workshop_server

import "core:encoding/json"
import "core:fmt"
import "core:mem"
import "core:net"
import "core:os"
import "core:path/filepath"
import "core:strconv"
import "core:strings"
import "core:sys/posix"
import "core:time"

MAX_HEADER_BYTES :: 16 * 1024
MAX_BODY_BYTES   :: 128 * 1024
READ_DEADLINE    :: 5 * time.Second
WRITE_TIMEOUT    :: 15 * time.Second

Http_Request :: struct {
	method:         string,
	target:         string,
	path:           string,
	query:          string,
	version:        string,
	host:           string,
	origin:         string,
	content_type:   string,
	sec_fetch_site: string,
	body:           []byte,
}

Http_Parse_Status :: enum {
	OK,
	Bad_Request,
	Headers_Too_Large,
	Payload_Too_Large,
	Transfer_Encoding_Rejected,
}

Server_Source_Meta :: struct {
	name:        string `json:"name"`,
	title:       string `json:"title"`,
	concept_tag: string `json:"conceptTag"`,
	line_count:  int    `json:"lineCount"`,
}

Server_Source_List :: struct {
	files: []Server_Source_Meta `json:"files"`,
}

Server_Source_File :: struct {
	name:       string `json:"name"`,
	title:      string `json:"title"`,
	concept_tag: string `json:"conceptTag"`,
	content:    string `json:"content"`,
	line_count: int    `json:"lineCount"`,
}

Health_Response :: struct {
	ok:           bool   `json:"ok"`,
	odin_version: string `json:"odinVersion"`,
	port:         int    `json:"port"`,
}

Error_Response :: struct {
	ok:    bool   `json:"ok"`,
	error: string `json:"error"`,
}

@(private = "file")
Source_Whitelist_Entry :: struct {
	name:        string,
	title:       string,
	concept_tag: string,
}

@(rodata)
SERVER_SOURCE_WHITELIST := [12]Source_Whitelist_Entry{
	{name = "main.odin", title = "Server Entry & Worker Pool", concept_tag = "core:net · core:thread · Tracking_Allocator"},
	{name = "http.odin", title = "Hardened HTTP/1.1 & Static Guard", concept_tag = "virtual.Arena · O_NOFOLLOW · Loopback CSRF"},
	{name = "runner.odin", title = "Two-Phase Odin Sandbox & Reaper", concept_tag = "POSIX pgid · poll · Non-Blocking Pipes"},
	{name = "missions.odin", title = "Mission Registry & Mock Raylib", concept_tag = "@(init) · Sandbox Dispatch · Mock Raylib"},
	{name = "missions_act1_2.odin", title = "Acts I–II Catalog & Harnesses (M1–M12)", concept_tag = "@(fini) · Type_Info Reflection · Platformer"},
	{name = "missions_act3_td.odin", title = "Act III Tower Defense Catalog (M13–M17)", concept_tag = "BFS Flow-Field · Aseprite JSON · OOM Injection"},
	{name = "missions_act4_concurrency.odin", title = "Act IV Concurrency Catalog (M18–M22)", concept_tag = "sync.guard · chan · thread.Pool · CAS · Lock Ordering"},
	{name = "missions_act5_rest.odin", title = "Act V REST API Catalog (M23–M27)", concept_tag = "HTTP Smuggling · Arena · JSON · HMAC · :0 Ops"},
	{name = "blueprints.odin", title = "5-Act Build-It-Yourself Blueprints", concept_tag = "15 Guided Projects · Acts I–V"},
	{name = "telemetry.odin", title = "Diagnostics & Quirk Reactions", concept_tag = "encoding/json · Nonced Events"},
	{name = "telemetry_act3_5.odin", title = "Acts III–V Evaluators & Dares", concept_tag = "TD / Concurrency / REST Quirk Reactions"},
	{name = "server_test.odin", title = "Full Verification & Leak Suite", concept_tag = "@(test) · 0 Leaks · All Missions"},
}

is_allowed_loopback_host :: proc(host: string, port: int) -> bool {
	if len(host) == 0 {
		return false
	}
	lower := strings.to_lower(strings.trim_space(host), context.temp_allocator)
	expected_ip := fmt.tprintf("127.0.0.1:%d", port)
	expected_lh := fmt.tprintf("localhost:%d", port)
	if lower == expected_ip || lower == expected_lh {
		return true
	}
	if port == 80 && (lower == "127.0.0.1" || lower == "localhost") {
		return true
	}
	return false
}

is_allowed_loopback_origin :: proc(origin: string, port: int) -> bool {
	if len(origin) == 0 {
		return true
	}
	lower := strings.to_lower(strings.trim_space(origin), context.temp_allocator)
	expected_ip := fmt.tprintf("http://127.0.0.1:%d", port)
	expected_lh := fmt.tprintf("http://localhost:%d", port)
	if lower == expected_ip || lower == expected_lh {
		return true
	}
	if port == 80 && (lower == "http://127.0.0.1" || lower == "http://localhost") {
		return true
	}
	return false
}

is_json_content_type :: proc(ct: string) -> bool {
	lower := strings.to_lower(strings.trim_space(ct), context.temp_allocator)
	if lower == "application/json" {
		return true
	}
	if strings.has_prefix(lower, "application/json;") {
		return true
	}
	return false
}

@(private = "file")
is_valid_header_name :: proc(name: string) -> bool {
	if len(name) == 0 {
		return false
	}
	for i in 0 ..< len(name) {
		ch := name[i]
		is_alpha := (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z')
		is_digit := (ch >= '0' && ch <= '9')
		if is_alpha || is_digit {
			continue
		}
		switch ch {
		case '!', '#', '$', '%', '&', '\'', '*', '+', '-', '.', '^', '_', '`', '|', '~':
			continue
		case:
			return false
		}
	}
	return true
}

parse_http_request :: proc(raw: []byte, alloc: mem.Allocator) -> (req: Http_Request, status: Http_Parse_Status) {
	header_end := strings.index(string(raw), "\r\n\r\n")
	if header_end < 0 {
		if len(raw) > MAX_HEADER_BYTES {
			return req, .Headers_Too_Large
		}
		return req, .Bad_Request
	}
	if header_end + 4 > MAX_HEADER_BYTES {
		return req, .Headers_Too_Large
	}

	header_text := string(raw[:header_end])
	body_bytes := raw[header_end + 4:]

	first_crlf := strings.index(header_text, "\r\n")
	req_line := header_text if first_crlf < 0 else header_text[:first_crlf]
	if strings.index_any(req_line, "\r\n") >= 0 {
		return req, .Bad_Request
	}
	parts := strings.split(req_line, " ", context.temp_allocator)
	if len(parts) != 3 {
		return req, .Bad_Request
	}
	req.method = strings.clone(parts[0], alloc)
	req.target = strings.clone(parts[1], alloc)
	req.version = strings.clone(parts[2], alloc)
	if req.version != "HTTP/1.1" && req.version != "HTTP/1.0" {
		return req, .Bad_Request
	}

	if q_idx := strings.index_byte(req.target, '?'); q_idx >= 0 {
		req.path = req.target[:q_idx]
		req.query = req.target[q_idx + 1:]
	} else {
		req.path = req.target
	}

	has_host := false
	has_origin := false
	has_sec_fetch_site := false
	has_content_type := false
	has_content_length := false
	content_length := 0

	if first_crlf >= 0 {
		rest := header_text[first_crlf + 2:]
		for len(rest) > 0 {
			next_crlf := strings.index(rest, "\r\n")
			line := rest if next_crlf < 0 else rest[:next_crlf]
			rest = "" if next_crlf < 0 else rest[next_crlf + 2:]

			if len(line) == 0 {
				continue
			}
			if strings.index_any(line, "\r\n") >= 0 {
				return req, .Bad_Request
			}
			colon := strings.index_byte(line, ':')
			if colon <= 0 {
				return req, .Bad_Request
			}
			raw_key := line[:colon]
			if !is_valid_header_name(raw_key) {
				return req, .Bad_Request
			}
			key := strings.to_lower(raw_key, context.temp_allocator)
			val := strings.trim_space(line[colon + 1:])

			switch key {
			case "host":
				if has_host {
					return req, .Bad_Request
				}
				has_host = true
				req.host = strings.clone(val, alloc)
			case "origin":
				if has_origin {
					return req, .Bad_Request
				}
				has_origin = true
				req.origin = strings.clone(val, alloc)
			case "content-type":
				if has_content_type {
					return req, .Bad_Request
				}
				has_content_type = true
				req.content_type = strings.clone(val, alloc)
			case "sec-fetch-site":
				if has_sec_fetch_site {
					return req, .Bad_Request
				}
				has_sec_fetch_site = true
				req.sec_fetch_site = strings.clone(strings.to_lower(val, context.temp_allocator), alloc)
			case "transfer-encoding":
				return req, .Transfer_Encoding_Rejected
			case "content-length":
				if has_content_length {
					return req, .Bad_Request
				}
				parsed_len, ok_len := parse_strict_non_negative_int(val)
				if !ok_len {
					return req, .Bad_Request
				}
				if parsed_len > MAX_BODY_BYTES {
					return req, .Payload_Too_Large
				}
				has_content_length = true
				content_length = parsed_len
			}
		}
	}

	if has_content_length {
		if len(body_bytes) < content_length {
			return req, .Bad_Request
		}
		req.body = make([]byte, content_length, alloc)
		copy(req.body, body_bytes[:content_length])
	}

	return req, .OK
}

@(private = "file")
parse_strict_non_negative_int :: proc(s: string) -> (val: int, ok: bool) {
	if len(s) == 0 {
		return 0, false
	}
	for i in 0 ..< len(s) {
		if s[i] < '0' || s[i] > '9' {
			return 0, false
		}
	}
	v, parsed := strconv.parse_int(s)
	if !parsed || v < 0 {
		return 0, false
	}
	return v, true
}

read_http_request_bounded :: proc(
	sock: net.TCP_Socket,
	alloc: mem.Allocator,
) -> (req: Http_Request, status: Http_Parse_Status, io_ok: bool) {
	start := time.tick_now()
	buf := make([dynamic]byte, 0, 4096, alloc)
	scratch: [4096]byte

	header_end := -1
	expected_total := -1

	for {
		elapsed := time.tick_since(start)
		if elapsed >= READ_DEADLINE {
			return req, .Bad_Request, false
		}
		remaining := READ_DEADLINE - elapsed
		_ = net.set_option(sock, .Receive_Timeout, remaining)

		n, err := net.recv_tcp(sock, scratch[:])
		if n > 0 {
			append(&buf, ..scratch[:n])
		}

		if header_end < 0 {
			if idx := strings.index(string(buf[:]), "\r\n\r\n"); idx >= 0 {
				if idx + 4 > MAX_HEADER_BYTES {
					return req, .Headers_Too_Large, true
				}
				header_end = idx
				// Pre-validate Transfer-Encoding and Content-Length before reading body.
				cl, pre_status := inspect_framing_headers(string(buf[:header_end]))
				if pre_status != .OK {
					return req, pre_status, true
				}
				expected_total = header_end + 4 + cl
			} else if len(buf) > MAX_HEADER_BYTES {
				return req, .Headers_Too_Large, true
			}
		}

		if expected_total >= 0 && len(buf) >= expected_total {
			break
		}

		if err != nil || n == 0 {
			if expected_total >= 0 && len(buf) < expected_total {
				return req, .Bad_Request, true
			}
			if header_end < 0 {
				return req, .Bad_Request, false
			}
			break
		}
	}

	parsed, parse_status := parse_http_request(buf[:], alloc)
	return parsed, parse_status, true
}

@(private = "file")
inspect_framing_headers :: proc(header_text: string) -> (content_length: int, status: Http_Parse_Status) {
	first_crlf := strings.index(header_text, "\r\n")
	req_line := header_text if first_crlf < 0 else header_text[:first_crlf]
	if strings.index_any(req_line, "\r\n") >= 0 {
		return 0, .Bad_Request
	}
	if first_crlf < 0 {
		return 0, .OK
	}
	has_cl := false
	rest := header_text[first_crlf + 2:]
	for len(rest) > 0 {
		next_crlf := strings.index(rest, "\r\n")
		line := rest if next_crlf < 0 else rest[:next_crlf]
		rest = "" if next_crlf < 0 else rest[next_crlf + 2:]
		if len(line) == 0 {
			continue
		}
		if strings.index_any(line, "\r\n") >= 0 {
			return 0, .Bad_Request
		}
		colon := strings.index_byte(line, ':')
		if colon <= 0 {
			return 0, .Bad_Request
		}
		raw_key := line[:colon]
		if !is_valid_header_name(raw_key) {
			return 0, .Bad_Request
		}
		key := strings.to_lower(raw_key, context.temp_allocator)
		val := strings.trim_space(line[colon + 1:])
		if key == "transfer-encoding" {
			return 0, .Transfer_Encoding_Rejected
		}
		if key == "content-length" {
			if has_cl {
				return 0, .Bad_Request
			}
			parsed, ok_len := parse_strict_non_negative_int(val)
			if !ok_len {
				return 0, .Bad_Request
			}
			if parsed > MAX_BODY_BYTES {
				return 0, .Payload_Too_Large
			}
			has_cl = true
			content_length = parsed
		}
	}
	return content_length, .OK
}

@(private = "file")
canonicalize_dir_path :: proc(dir: string, alloc: mem.Allocator) -> (string, bool) {
	c_dir := strings.clone_to_cstring(dir, context.temp_allocator)
	buf: [4096]byte
	res := posix.realpath(c_dir, raw_data(buf[:]))
	if res == nil {
		return "", false
	}
	return strings.clone(string(res), alloc), true
}

@(private = "file")
decode_percent_path :: proc(raw_path: string, alloc: mem.Allocator) -> (string, bool) {
	sb := strings.builder_make(alloc)
	i := 0
	for i < len(raw_path) {
		ch := raw_path[i]
		if ch == 0 || ch == '\\' {
			return "", false
		}
		if ch == '%' {
			if i + 2 >= len(raw_path) {
				return "", false
			}
			hi, ok_hi := hex_nibble(raw_path[i + 1])
			lo, ok_lo := hex_nibble(raw_path[i + 2])
			if !ok_hi || !ok_lo {
				return "", false
			}
			decoded := (hi << 4) | lo
			if decoded == 0 || decoded == '\\' {
				return "", false
			}
			strings.write_byte(&sb, decoded)
			i += 3
			continue
		}
		strings.write_byte(&sb, ch)
		i += 1
	}
	return strings.to_string(sb), true
}

@(private = "file")
hex_nibble :: proc(ch: byte) -> (byte, bool) {
	switch ch {
	case '0' ..= '9':
		return ch - '0', true
	case 'a' ..= 'f':
		return ch - 'a' + 10, true
	case 'A' ..= 'F':
		return ch - 'A' + 10, true
	}
	return 0, false
}

// Resolves a URL path under `web_root` with segment-by-segment symlink rejection
// (`lstat` on every component + `O_NOFOLLOW` open + canonical prefix verification).
read_static_web_file :: proc(
	web_root: string,
	url_path: string,
	alloc: mem.Allocator,
) -> (data: []byte, mime: string, ok: bool) {
	canon_root, ok_root := canonicalize_dir_path(web_root, context.temp_allocator)
	if !ok_root {
		return nil, "", false
	}
	root_prefix := fmt.tprintf("%s/", strings.trim_right(canon_root, "/"))

	decoded, ok_dec := decode_percent_path(url_path, context.temp_allocator)
	if !ok_dec || !strings.has_prefix(decoded, "/") {
		return nil, "", false
	}

	rel := decoded[1:]
	if len(rel) == 0 {
		rel = "index.html"
	}
	if strings.has_suffix(rel, "/") {
		return nil, "", false
	}

	segments := strings.split(rel, "/", context.temp_allocator)
	if len(segments) == 0 {
		return nil, "", false
	}

	cur_path := strings.trim_right(canon_root, "/")
	for seg, idx in segments {
		if len(seg) == 0 || seg == "." || seg == ".." || strings.contains(seg, "\\") {
			return nil, "", false
		}
		cur_path = fmt.tprintf("%s/%s", cur_path, seg)
		c_cur := strings.clone_to_cstring(cur_path, context.temp_allocator)

		st: posix.stat_t
		if posix.lstat(c_cur, &st) != .OK {
			return nil, "", false
		}
		// Reject any symbolic link at ANY path component.
		if posix.S_ISLNK(st.st_mode) {
			return nil, "", false
		}
		if idx < len(segments) - 1 {
			if !posix.S_ISDIR(st.st_mode) {
				return nil, "", false
			}
		} else {
			if !posix.S_ISREG(st.st_mode) {
				return nil, "", false
			}
		}
	}

	// Verify resolved canonical path stays strictly inside `web_root + "/"`.
	c_final := strings.clone_to_cstring(cur_path, context.temp_allocator)
	real_buf: [4096]byte
	real_c := posix.realpath(c_final, raw_data(real_buf[:]))
	if real_c == nil {
		return nil, "", false
	}
	real_str := string(real_c)
	if !strings.has_prefix(real_str, root_prefix) {
		return nil, "", false
	}

	// Open with O_NOFOLLOW + O_CLOEXEC and verify fstat is regular file (TOCTOU hardened).
	fd := posix.open(c_final, {.CLOEXEC, .NOFOLLOW})
	if fd < 0 {
		return nil, "", false
	}
	defer posix.close(fd)

	fst: posix.stat_t
	if posix.fstat(fd, &fst) != .OK || !posix.S_ISREG(fst.st_mode) {
		return nil, "", false
	}
	if fst.st_size < 0 || fst.st_size > 16 * 1024 * 1024 {
		return nil, "", false
	}

	out := make([]byte, int(fst.st_size), alloc)
	total := 0
	for total < len(out) {
		rem := len(out) - total
		n := posix.read(fd, raw_data(out[total:]), uint(rem))
		if n > 0 {
			total += int(n)
			continue
		}
		if n == -1 && posix.errno() == .EINTR {
			continue
		}
		break
	}
	return out[:total], mime_type_for_path(real_str), true
}

mime_type_for_path :: proc(path: string) -> string {
	ext := strings.to_lower(filepath.ext(path), context.temp_allocator)
	switch ext {
	case ".html":
		return "text/html; charset=utf-8"
	case ".css":
		return "text/css; charset=utf-8"
	case ".js", ".mjs":
		return "application/javascript; charset=utf-8"
	case ".json":
		return "application/json; charset=utf-8"
	case ".svg":
		return "image/svg+xml"
	case ".png":
		return "image/png"
	case ".ico":
		return "image/x-icon"
	case ".odin", ".txt", ".md":
		return "text/plain; charset=utf-8"
	}
	return "application/octet-stream"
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

read_whitelisted_server_source :: proc(
	server_dir: string,
	name: string,
	alloc: mem.Allocator,
) -> (file: Server_Source_File, ok: bool) {
	for entry in SERVER_SOURCE_WHITELIST {
		if entry.name == name {
			full, _ := filepath.join({server_dir, entry.name}, context.temp_allocator)
			raw, err := os.read_entire_file(full, alloc)
			if err != nil {
				return file, false
			}
			text := string(raw)
			lines := strings.count(text, "\n") + 1
			return Server_Source_File{
				name        = entry.name,
				title       = entry.title,
				concept_tag = entry.concept_tag,
				content     = text,
				line_count  = lines,
			}, true
		}
	}
	return file, false
}

list_whitelisted_server_sources :: proc(
	server_dir: string,
	alloc: mem.Allocator,
) -> Server_Source_List {
	items := make([]Server_Source_Meta, len(SERVER_SOURCE_WHITELIST), alloc)
	for entry, i in SERVER_SOURCE_WHITELIST {
		full, _ := filepath.join({server_dir, entry.name}, context.temp_allocator)
		line_count := 0
		if raw, err := os.read_entire_file(full, context.temp_allocator); err == nil {
			line_count = strings.count(string(raw), "\n") + 1
		}
		items[i] = Server_Source_Meta{
			name        = entry.name,
			title       = entry.title,
			concept_tag = entry.concept_tag,
			line_count  = line_count,
		}
	}
	return Server_Source_List{files = items}
}

@(private = "file")
send_all_tcp :: proc(sock: net.TCP_Socket, data: []byte, start: time.Tick, timeout: time.Duration) -> bool {
	offset := 0
	for offset < len(data) {
		elapsed := time.tick_since(start)
		if elapsed >= timeout {
			return false
		}
		_ = net.set_option(sock, .Send_Timeout, timeout - elapsed)
		n, err := net.send_tcp(sock, data[offset:])
		if n <= 0 || err != nil {
			return false
		}
		offset += n
	}
	return true
}

write_http_response :: proc(
	sock: net.TCP_Socket,
	status_code: int,
	status_text: string,
	content_type: string,
	body: []byte,
	timeout := WRITE_TIMEOUT,
) {
	start := time.tick_now()
	header := fmt.tprintf(
		"HTTP/1.1 %d %s\r\n" +
		"Content-Type: %s\r\n" +
		"Content-Length: %d\r\n" +
		"Connection: close\r\n" +
		"Cache-Control: no-store\r\n" +
		"X-Content-Type-Options: nosniff\r\n" +
		"Referrer-Policy: no-referrer\r\n" +
		"Content-Security-Policy: default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'\r\n" +
		"\r\n",
		status_code,
		status_text,
		content_type,
		len(body),
	)
	if !send_all_tcp(sock, transmute([]byte)header, start, timeout) {
		return
	}
	if len(body) > 0 {
		_ = send_all_tcp(sock, body, start, timeout)
	}
}

write_json_response :: proc(
	sock: net.TCP_Socket,
	status_code: int,
	status_text: string,
	payload: any,
	timeout := WRITE_TIMEOUT,
) {
	raw, err := json.marshal(payload, {}, context.temp_allocator)
	if err != nil {
		fallback := `{"ok":false,"error":"json marshal failed"}`
		write_http_response(sock, 500, "Internal Server Error", "application/json; charset=utf-8", transmute([]byte)fallback, timeout)
		return
	}
	write_http_response(sock, status_code, status_text, "application/json; charset=utf-8", raw, timeout)
}

write_json_error :: proc(
	sock: net.TCP_Socket,
	status_code: int,
	status_text: string,
	msg: string,
	timeout := WRITE_TIMEOUT,
) {
	write_json_response(sock, status_code, status_text, Error_Response{ok = false, error = msg}, timeout)
}

route_http_request :: proc(sock: net.TCP_Socket, req: Http_Request, state: ^Server_State, alloc: mem.Allocator) {
	if !is_allowed_loopback_host(req.host, state.port) {
		write_json_error(sock, 400, "Bad Request", "Host header must match loopback listener")
		return
	}

	if req.method == "POST" {
		if req.sec_fetch_site == "cross-site" {
			write_json_error(sock, 403, "Forbidden", "Cross-site POST requests are blocked")
			return
		}
		if !is_allowed_loopback_origin(req.origin, state.port) {
			write_json_error(sock, 403, "Forbidden", "Origin must match loopback listener")
			return
		}
		if !is_json_content_type(req.content_type) {
			write_json_error(sock, 415, "Unsupported Media Type", "POST requests require Content-Type: application/json")
			return
		}
	} else if req.method != "GET" && req.method != "HEAD" {
		write_json_error(sock, 405, "Method Not Allowed", "Only GET, HEAD, and POST are supported")
		return
	}

	switch {
	case req.method == "GET" && req.path == "/api/health":
		write_json_response(sock, 200, "OK", Health_Response{
			ok           = true,
			odin_version = state.odin_version,
			port         = state.port,
		})
		return

	case req.method == "GET" && req.path == "/api/missions":
		payload := build_missions_payload(alloc)
		write_json_response(sock, 200, "OK", payload)
		return

	case req.method == "GET" && req.path == "/api/server-source":
		if file_param, has_file := query_param(req.query, "file"); has_file {
			decoded, ok_dec := decode_percent_path(file_param, context.temp_allocator)
			if !ok_dec {
				write_json_error(sock, 404, "Not Found", "Source file not found")
				return
			}
			src_file, ok_src := read_whitelisted_server_source(state.server_dir, decoded, alloc)
			if !ok_src {
				write_json_error(sock, 404, "Not Found", "Source file not in whitelist")
				return
			}
			write_json_response(sock, 200, "OK", src_file)
			return
		}
		list := list_whitelisted_server_sources(state.server_dir, alloc)
		write_json_response(sock, 200, "OK", list)
		return

	case req.method == "POST" && (req.path == "/_ga-runner/odin" || req.path == "/api/run"):
		run_req: Run_Request
		if err := json.unmarshal(req.body, &run_req, allocator = alloc); err != nil {
			write_json_error(sock, 400, "Bad Request", "Invalid JSON body")
			return
		}
		mission, ok_m := find_mission(run_req.mission_id)
		if !ok_m {
			write_json_error(sock, 404, "Not Found", "Unknown missionId")
			return
		}
		check_only := (run_req.mode == "check")
		result := run_odin_mission(&state.runner, mission, run_req.code, check_only, alloc)
		write_json_response(sock, 200, "OK", result)
		return

	case req.method == "POST" && req.path == "/api/launch-raylib":
		// Pre-initialize defaults so omitting a field keeps safe defaults while
		// explicit `0` (e.g. Zero-G) is preserved cleanly by `json.unmarshal`.
		launch_req := Launch_Raylib_Request{
			jump_vel = -380.0,
			gravity  = 980.0,
		}
		if err := json.unmarshal(req.body, &launch_req, allocator = alloc); err != nil {
			write_json_error(sock, 400, "Bad Request", "Invalid JSON body")
			return
		}
		dry_run := false
		if dry_val, ok_dry := query_param(req.query, "dryRun"); ok_dry && dry_val == "1" {
			dry_run = true
		}
		result := build_or_launch_raylib(&state.runner, launch_req, dry_run, alloc)
		status_code := 200 if result.ok else 400
		status_text := "OK" if result.ok else "Bad Request"
		write_json_response(sock, status_code, status_text, result)
		return

	case req.method == "POST" && req.path == "/api/launch-tower-defense":
		launch_td := Launch_TD_Request{
			start_gold  = 120,
			wave_speed  = 1.0,
			tower_range = 140.0,
		}
		if err := json.unmarshal(req.body, &launch_td, allocator = alloc); err != nil {
			write_json_error(sock, 400, "Bad Request", "Invalid JSON body")
			return
		}
		dry_run := false
		if dry_val, ok_dry := query_param(req.query, "dryRun"); ok_dry && dry_val == "1" {
			dry_run = true
		}
		result := build_or_launch_tower_defense(&state.runner, launch_td, dry_run, alloc)
		status_code := 200 if result.ok else 400
		status_text := "OK" if result.ok else "Bad Request"
		write_json_response(sock, status_code, status_text, result)
		return

	case req.method == "GET" || req.method == "HEAD":
		data, mime, ok_file := read_static_web_file(state.web_dir, req.path, alloc)
		if !ok_file {
			write_json_error(sock, 404, "Not Found", "Resource not found")
			return
		}
		if req.method == "HEAD" {
			write_http_response(sock, 200, "OK", mime, nil)
			return
		}
		write_http_response(sock, 200, "OK", mime, data)
		return
	}

	write_json_error(sock, 404, "Not Found", "Route not found")
}
