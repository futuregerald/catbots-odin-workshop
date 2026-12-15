package rest_api

import "core:encoding/json"
import "core:fmt"
import "core:mem"
import "core:net"
import "core:strconv"
import "core:strings"
import "core:time"

MAX_HEADER_BYTES :: 16 * 1024
MAX_BODY_BYTES   :: 64 * 1024
READ_DEADLINE    :: 5 * time.Second
WRITE_TIMEOUT    :: 15 * time.Second

Http_Request :: struct {
	method:         string,
	target:         string,
	path:           string,
	query:          string,
	version:        string,
	host:           string,
	content_type:   string,
	sec_fetch_site: string,
	x_signature:    string,
	x_client_id:    string,
	body:           []byte,
}

Http_Parse_Status :: enum {
	OK,
	Bad_Request,
	Headers_Too_Large,
	Payload_Too_Large,
	Transfer_Encoding_Rejected,
}

Api_Error_Envelope :: struct {
	ok:      bool   `json:"ok"`,
	code:    string `json:"code"`,
	message: string `json:"message"`,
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
	has_x_signature := false
	has_x_client_id := false
	has_cl := false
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
			case "x-signature":
				if has_x_signature {
					return req, .Bad_Request
				}
				has_x_signature = true
				req.x_signature = strings.clone(val, alloc)
			case "x-client-id":
				if has_x_client_id {
					return req, .Bad_Request
				}
				has_x_client_id = true
				req.x_client_id = strings.clone(val, alloc)
			case "transfer-encoding":
				return req, .Transfer_Encoding_Rejected
			case "content-length":
				if has_cl {
					return req, .Bad_Request
				}
				parsed_len, ok_len := parse_strict_non_negative_int(val)
				if !ok_len {
					return req, .Bad_Request
				}
				if parsed_len > MAX_BODY_BYTES {
					return req, .Payload_Too_Large
				}
				has_cl = true
				content_length = parsed_len
			}
		}
	}

	if req.version == "HTTP/1.1" && (!has_host || len(req.host) == 0) {
		return req, .Bad_Request
	}

	if has_cl {
		if len(body_bytes) < content_length {
			return req, .Bad_Request
		}
		req.body = make([]byte, content_length, alloc)
		copy(req.body, body_bytes[:content_length])
	}
	return req, .OK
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
	req_id: string,
	extra_headers: string,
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
		"X-Request-Id: %s\r\n" +
		"%s" +
		"\r\n",
		status_code,
		status_text,
		content_type,
		len(body),
		req_id,
		extra_headers,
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
	req_id: string,
	extra_headers: string,
	payload: any,
	timeout := WRITE_TIMEOUT,
) {
	raw, err := json.marshal(payload, {}, context.temp_allocator)
	if err != nil {
		fallback := `{"ok":false,"code":"internal_error","message":"JSON encoding failed"}`
		write_http_response(sock, 500, "Internal Server Error", "application/json; charset=utf-8", req_id, "", transmute([]byte)fallback, timeout)
		return
	}
	write_http_response(sock, status_code, status_text, "application/json; charset=utf-8", req_id, extra_headers, raw, timeout)
}

write_json_error :: proc(
	sock: net.TCP_Socket,
	status_code: int,
	status_text: string,
	req_id: string,
	code: string,
	message: string,
	extra_headers := "",
	timeout := WRITE_TIMEOUT,
) {
	write_json_response(
		sock,
		status_code,
		status_text,
		req_id,
		extra_headers,
		Api_Error_Envelope{ok = false, code = code, message = message},
		timeout,
	)
}
