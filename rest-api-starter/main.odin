package rest_api

import "core:fmt"
import "core:mem"
import "core:mem/virtual"
import "core:net"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:sync"
import "core:sys/posix"
import "core:thread"
import "core:time"

WORKER_POOL_SIZE :: 4
JOB_QUEUE_CAP    :: 64

Server_Config :: struct {
	host:           string,
	port:           int,
	hmac_secret:    string,
	data_file:      string,
	rate_limit_cap: f64,
	rate_limit_rps: f64,
}

@(private = "file")
Conn_Queue :: struct {
	mu:        sync.Mutex,
	not_empty: sync.Cond,
	sockets:   [JOB_QUEUE_CAP]net.TCP_Socket,
	head:      int,
	tail:      int,
	count:     int,
	closed:    bool,
}

Api_Server :: struct {
	port:        int,
	hmac_secret: string,
	listen_sock: net.TCP_Socket,
	queue:       Conn_Queue,
	workers:     [WORKER_POOL_SIZE]^thread.Thread,
	accept_thr:  ^thread.Thread,
	store:       Score_Store,
	limiter:     Rate_Limiter,
	metrics:     Metrics_State,
	req_seq:     i64,
	draining:    bool,
	stopping:    bool,
	heap_alloc:  mem.Allocator,
}

@(private = "file")
g_shutdown_requested: bool

@(private = "file")
handle_shutdown_signal :: proc "c" (sig: posix.Signal) {
	_ = sig
	g_shutdown_requested = true
}

@(private = "file")
queue_push :: proc(q: ^Conn_Queue, sock: net.TCP_Socket) -> bool {
	if sync.guard(&q.mu) {
		if q.closed || q.count >= JOB_QUEUE_CAP {
			return false
		}
		q.sockets[q.tail] = sock
		q.tail = (q.tail + 1) % JOB_QUEUE_CAP
		q.count += 1
		sync.cond_signal(&q.not_empty)
		return true
	}
	return false
}

@(private = "file")
queue_pop :: proc(q: ^Conn_Queue) -> (sock: net.TCP_Socket, ok: bool) {
	if sync.guard(&q.mu) {
		for q.count == 0 && !q.closed {
			sync.cond_wait(&q.not_empty, &q.mu)
		}
		if q.count == 0 && q.closed {
			return 0, false
		}
		sock = q.sockets[q.head]
		q.head = (q.head + 1) % JOB_QUEUE_CAP
		q.count -= 1
		return sock, true
	}
	return 0, false
}

@(private = "file")
queue_close :: proc(q: ^Conn_Queue) {
	if sync.guard(&q.mu) {
		q.closed = true
		sync.cond_broadcast(&q.not_empty)
	}
}

@(private = "file")
handle_client :: proc(client: net.TCP_Socket, state: ^Api_Server) {
	defer net.close(client)
	defer free_all(context.temp_allocator)

	seq := sync.atomic_add(&state.req_seq, 1) + 1
	req_id := fmt.tprintf("req-%06d", seq)

	arena: virtual.Arena
	if err := virtual.arena_init_growing(&arena); err != nil {
		return
	}
	defer virtual.arena_destroy(&arena)

	req_alloc := virtual.arena_allocator(&arena)
	req, parse_status, io_ok := read_http_request_bounded(client, req_alloc)
	if !io_ok {
		return
	}

	switch parse_status {
	case .OK:
		route_api_request(client, req, req_id, state, req_alloc)
	case .Headers_Too_Large:
		write_json_error(client, 431, "Request Header Fields Too Large", req_id, "headers_too_large", "HTTP headers exceed 16 KiB limit")
	case .Payload_Too_Large:
		write_json_error(client, 413, "Payload Too Large", req_id, "payload_too_large", "Request body exceeds 64 KiB limit")
	case .Transfer_Encoding_Rejected:
		write_json_error(client, 400, "Bad Request", req_id, "smuggling_blocked", "Transfer-Encoding is not supported")
	case .Bad_Request:
		write_json_error(client, 400, "Bad Request", req_id, "bad_request", "Malformed HTTP/1.1 request")
	}
}

@(private = "file")
worker_proc :: proc(t: ^thread.Thread) {
	state := (^Api_Server)(t.data)
	for {
		client, ok := queue_pop(&state.queue)
		if !ok {
			return
		}
		handle_client(client, state)
	}
}

@(private = "file")
accept_proc :: proc(t: ^thread.Thread) {
	state := (^Api_Server)(t.data)
	for !sync.atomic_load(&state.stopping) {
		pfd := posix.pollfd{
			fd     = posix.FD(state.listen_sock),
			events = {.IN},
		}
		rc := posix.poll(&pfd, 1, 50)
		if rc <= 0 {
			continue
		}
		client, _, accept_err := net.accept_tcp(state.listen_sock)
		if accept_err != nil {
			continue
		}
		if !queue_push(&state.queue, client) {
			write_json_error(client, 503, "Service Unavailable", "req-000000", "pool_busy", "Worker pool busy")
			net.close(client)
		}
	}
}

start_api_server :: proc(cfg: Server_Config, alloc: mem.Allocator) -> (state: ^Api_Server, ok: bool) {
	_ = posix.sigignore(.SIGPIPE)

	addr: net.Address = net.IP4_Loopback
	if len(cfg.host) > 0 && cfg.host != "127.0.0.1" && cfg.host != "localhost" {
		if parsed, ok_ip := net.parse_ip4_address(cfg.host); ok_ip {
			addr = parsed
		}
	}

	listen_sock, l_err := net.listen_tcp(net.Endpoint{address = addr, port = cfg.port})
	if l_err != nil {
		return nil, false
	}
	_ = net.set_option(listen_sock, .Reuse_Address, true)

	bound, b_err := net.bound_endpoint(listen_sock)
	if b_err != nil {
		net.close(listen_sock)
		return nil, false
	}

	state = new(Api_Server, alloc)
	state.heap_alloc = alloc
	state.listen_sock = listen_sock
	state.port = bound.port
	secret := cfg.hmac_secret if len(cfg.hmac_secret) > 0 else "dev-brass-secret-change-me"
	state.hmac_secret = strings.clone(secret, alloc)

	cap_val := cfg.rate_limit_cap if cfg.rate_limit_cap > 0 else 10.0
	rps_val := cfg.rate_limit_rps if cfg.rate_limit_rps > 0 else 2.0
	rate_limiter_init(&state.limiter, cap_val, rps_val, alloc)
	store_init(&state.store, cfg.data_file, alloc)

	prev_alloc := context.allocator
	context.allocator = alloc
	for i in 0 ..< WORKER_POOL_SIZE {
		w := thread.create(worker_proc)
		w.data = state
		state.workers[i] = w
		thread.start(w)
	}
	state.accept_thr = thread.create(accept_proc)
	state.accept_thr.data = state
	thread.start(state.accept_thr)
	context.allocator = prev_alloc

	return state, true
}

begin_drain :: proc(state: ^Api_Server) {
	if state != nil {
		sync.atomic_store(&state.draining, true)
	}
}

stop_api_server :: proc(state: ^Api_Server) {
	if state == nil {
		return
	}
	alloc := state.heap_alloc
	sync.atomic_store(&state.draining, true)
	sync.atomic_store(&state.stopping, true)
	net.close(state.listen_sock)

	if state.accept_thr != nil {
		thread.join(state.accept_thr)
		thread.destroy(state.accept_thr)
		state.accept_thr = nil
	}

	queue_close(&state.queue)
	for i in 0 ..< WORKER_POOL_SIZE {
		if state.workers[i] != nil {
			thread.join(state.workers[i])
			thread.destroy(state.workers[i])
			state.workers[i] = nil
		}
	}

	store_destroy(&state.store)
	rate_limiter_destroy(&state.limiter)
	delete(state.hmac_secret, alloc)
	free(state, alloc)
}

main :: proc() {
	when ODIN_DEBUG {
		track: mem.Tracking_Allocator
		mem.tracking_allocator_init(&track, context.allocator)
		context.allocator = mem.tracking_allocator(&track)
		defer {
			if len(track.allocation_map) > 0 {
				fmt.eprintfln("[rest-api] LEAKS: %d allocations", len(track.allocation_map))
				for _, entry in track.allocation_map {
					fmt.eprintfln("  - %d bytes @ %v", entry.size, entry.location)
				}
			}
			if len(track.bad_free_array) > 0 {
				fmt.eprintfln("[rest-api] BAD FREES: %d", len(track.bad_free_array))
			}
			mem.tracking_allocator_destroy(&track)
		}
	}

	cfg := Server_Config{
		host           = "127.0.0.1",
		port           = 8080,
		hmac_secret    = "dev-brass-secret-change-me",
		data_file      = "scores.json",
		rate_limit_cap = 10.0,
		rate_limit_rps = 2.0,
	}

	if env_port, ok_p := os.lookup_env("PORT", context.temp_allocator); ok_p {
		if parsed, ok := strconv.parse_int(env_port); ok && parsed >= 0 && parsed <= 65535 {
			cfg.port = parsed
		}
	}
	if env_sec, ok_s := os.lookup_env("HMAC_SECRET", context.temp_allocator); ok_s && len(env_sec) > 0 {
		cfg.hmac_secret = env_sec
	}
	if env_data, ok_d := os.lookup_env("DATA_FILE", context.temp_allocator); ok_d {
		cfg.data_file = env_data
	}

	args := os.args
	for i := 1; i < len(args); i += 1 {
		switch args[i] {
		case "--host":
			if i + 1 < len(args) {
				i += 1
				cfg.host = args[i]
			}
		case "--port":
			if i + 1 < len(args) {
				i += 1
				if parsed, ok := strconv.parse_int(args[i]); ok && parsed >= 0 && parsed <= 65535 {
					cfg.port = parsed
				}
			}
		case "--hmac-secret":
			if i + 1 < len(args) {
				i += 1
				cfg.hmac_secret = args[i]
			}
		case "--data-file":
			if i + 1 < len(args) {
				i += 1
				cfg.data_file = args[i]
			}
		}
	}

	sa := posix.sigaction_t{sa_handler = handle_shutdown_signal}
	_ = posix.sigaction(.SIGINT, &sa, nil)
	_ = posix.sigaction(.SIGTERM, &sa, nil)

	srv, ok := start_api_server(cfg, context.allocator)
	if !ok {
		fmt.eprintfln("[rest-api] Failed to bind %s:%d", cfg.host, cfg.port)
		os.exit(1)
	}
	defer stop_api_server(srv)

	fmt.printfln("Brass Arcade Leaderboard API listening on http://%s:%d", cfg.host, srv.port)
	for !g_shutdown_requested {
		time.sleep(100 * time.Millisecond)
	}
	fmt.println("\nDraining /readyz -> 503 and shutting down gracefully...")
	begin_drain(srv)
	time.sleep(250 * time.Millisecond)
}
