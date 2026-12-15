package workshop_server

import "core:fmt"
import "core:mem"
import "core:mem/virtual"
import "core:net"
import "core:os"
import "core:path/filepath"
import "core:strconv"
import "core:strings"
import "core:sync"
import "core:sys/posix"
import "core:thread"
import "core:time"

WORKER_POOL_SIZE :: 8
JOB_QUEUE_CAP    :: 64

Job_Queue :: struct {
	mu:       sync.Mutex,
	not_empty: sync.Cond,
	sockets:  [JOB_QUEUE_CAP]net.TCP_Socket,
	head:     int,
	tail:     int,
	count:    int,
	closed:   bool,
}

Server_State :: struct {
	port:         int,
	odin_version: string,
	repo_root:    string,
	web_dir:      string,
	server_dir:   string,
	listen_sock:  net.TCP_Socket,
	runner:       Runner_Runtime,
	queue:        Job_Queue,
	workers:      [WORKER_POOL_SIZE]^thread.Thread,
	accept_thr:   ^thread.Thread,
	heap_alloc:   mem.Allocator,
	stopping:     bool,
}

@(private = "file")
g_shutdown_requested: bool

@(private = "file")
handle_shutdown_signal :: proc "c" (sig: posix.Signal) {
	_ = sig
	g_shutdown_requested = true
}

@(private = "file")
queue_push :: proc(q: ^Job_Queue, sock: net.TCP_Socket) -> bool {
	sync.mutex_lock(&q.mu)
	defer sync.mutex_unlock(&q.mu)

	if q.closed || q.count >= JOB_QUEUE_CAP {
		return false
	}
	q.sockets[q.tail] = sock
	q.tail = (q.tail + 1) % JOB_QUEUE_CAP
	q.count += 1
	sync.cond_signal(&q.not_empty)
	return true
}

@(private = "file")
queue_pop :: proc(q: ^Job_Queue) -> (sock: net.TCP_Socket, ok: bool) {
	sync.mutex_lock(&q.mu)
	defer sync.mutex_unlock(&q.mu)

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

@(private = "file")
queue_close :: proc(q: ^Job_Queue) {
	sync.mutex_lock(&q.mu)
	q.closed = true
	sync.cond_broadcast(&q.not_empty)
	sync.mutex_unlock(&q.mu)
}

handle_connection :: proc(client: net.TCP_Socket, state: ^Server_State) {
	defer net.close(client)
	defer free_all(context.temp_allocator)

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
		route_http_request(client, req, state, req_alloc)
	case .Headers_Too_Large:
		write_json_error(client, 431, "Request Header Fields Too Large", "HTTP headers exceed 16 KiB limit")
	case .Payload_Too_Large:
		write_json_error(client, 413, "Payload Too Large", "Request body exceeds 128 KiB limit")
	case .Transfer_Encoding_Rejected:
		write_json_error(client, 400, "Bad Request", "Transfer-Encoding is not supported")
	case .Bad_Request:
		write_json_error(client, 400, "Bad Request", "Malformed HTTP/1.1 request")
	}
}

@(private = "file")
worker_thread_proc :: proc(t: ^thread.Thread) {
	state := (^Server_State)(t.data)
	for {
		client, ok := queue_pop(&state.queue)
		if !ok {
			return
		}
		handle_connection(client, state)
	}
}

@(private = "file")
accept_loop_proc :: proc(t: ^thread.Thread) {
	state := (^Server_State)(t.data)
	for !sync.atomic_load(&state.stopping) {
		pfd := posix.pollfd{
			fd     = posix.FD(state.listen_sock),
			events = {.IN},
		}
		rc := posix.poll(&pfd, 1, 100)
		if rc <= 0 {
			continue
		}
		client, _, accept_err := net.accept_tcp(state.listen_sock)
		if accept_err != nil {
			continue
		}
		_ = set_fd_cloexec(posix.FD(client))
		if !queue_push(&state.queue, client) {
			write_json_error(client, 503, "Service Unavailable", "Workshop worker pool busy", 200 * time.Millisecond)
			net.close(client)
		}
	}
}

detect_odin_version :: proc(spawn_mutex: ^sync.Mutex, odin_bin: string, alloc: mem.Allocator) -> string {
	out, ok := run_command_with_timeout(
		spawn_mutex,
		{odin_bin, "version"},
		"",
		nil,
		3 * time.Second,
		4096,
		context.temp_allocator,
	)
	if !ok || out.exit_code != 0 {
		return strings.clone("unknown", alloc)
	}
	return strings.clone(strings.trim_space(out.stdout), alloc)
}

start_server :: proc(
	port: int,
	odin_bin: string,
	repo_root: string,
	alloc: mem.Allocator,
) -> (state: ^Server_State, ok: bool) {
	_ = posix.sigignore(.SIGPIPE)

	state = new(Server_State, alloc)
	state.heap_alloc = alloc
	state.repo_root = strings.clone(repo_root, alloc)
	state.web_dir, _ = filepath.join({repo_root, "web"}, alloc)
	state.server_dir, _ = filepath.join({repo_root, "server"}, alloc)
	state.runner.heap_alloc = alloc
	starter_dir, _ := filepath.join({repo_root, "starter-project"}, alloc)
	td_starter_dir, _ := filepath.join({repo_root, "tower-defense-starter"}, alloc)
	state.runner.cfg = Runner_Config{
		odin_bin            = strings.clone(odin_bin, alloc),
		repo_root           = state.repo_root,
		starter_project_dir = starter_dir,
		td_starter_dir      = td_starter_dir,
	}

	ep := net.Endpoint{
		address = net.IP4_Loopback,
		port    = port,
	}
	listen_sock, listen_err := net.listen_tcp(ep)
	if listen_err != nil {
		destroy_server_fields(state)
		free(state, alloc)
		return nil, false
	}
	_ = net.set_option(listen_sock, .Reuse_Address, true)
	_ = set_fd_cloexec(posix.FD(listen_sock))

	bound, bound_err := net.bound_endpoint(listen_sock)
	if bound_err != nil {
		net.close(listen_sock)
		destroy_server_fields(state)
		free(state, alloc)
		return nil, false
	}

	state.listen_sock = listen_sock
	state.port = bound.port
	state.odin_version = detect_odin_version(&state.runner.spawn_mutex, odin_bin, alloc)

	prev_alloc := context.allocator
	context.allocator = alloc
	for i in 0 ..< WORKER_POOL_SIZE {
		w := thread.create(worker_thread_proc)
		w.data = state
		state.workers[i] = w
		thread.start(w)
	}
	state.accept_thr = thread.create(accept_loop_proc)
	state.accept_thr.data = state
	thread.start(state.accept_thr)
	context.allocator = prev_alloc

	return state, true
}

@(private = "file")
destroy_server_fields :: proc(state: ^Server_State) {
	alloc := state.heap_alloc
	delete(state.repo_root, alloc)
	delete(state.web_dir, alloc)
	delete(state.server_dir, alloc)
	delete(state.runner.cfg.odin_bin, alloc)
	delete(state.runner.cfg.starter_project_dir, alloc)
	delete(state.runner.cfg.td_starter_dir, alloc)
	delete(state.odin_version, alloc)
}

stop_server :: proc(state: ^Server_State) {
	if state == nil {
		return
	}
	alloc := state.heap_alloc

	sync.atomic_store(&state.stopping, true)
	if state.accept_thr != nil {
		thread.join(state.accept_thr)
		thread.destroy(state.accept_thr)
		state.accept_thr = nil
	}
	net.close(state.listen_sock)

	queue_close(&state.queue)
	for i in 0 ..< WORKER_POOL_SIZE {
		if state.workers[i] != nil {
			thread.join(state.workers[i])
			thread.destroy(state.workers[i])
			state.workers[i] = nil
		}
	}

	stop_active_raylib(&state.runner)
	destroy_server_fields(state)
	free(state, alloc)
}

resolve_default_odin_bin :: proc(alloc: mem.Allocator) -> string {
	if env_bin, ok_env := os.lookup_env("ODIN_BIN", context.temp_allocator); ok_env && len(env_bin) > 0 {
		return strings.clone(env_bin, alloc)
	}
	if path_env, ok_path := os.lookup_env("PATH", context.temp_allocator); ok_path {
		rest := path_env
		for dir in strings.split_iterator(&rest, ":") {
			if len(dir) == 0 {
				continue
			}
			candidate, _ := filepath.join({dir, "odin"}, context.temp_allocator)
			if os.exists(candidate) {
				return strings.clone(candidate, alloc)
			}
		}
	}
	return strings.clone("/opt/homebrew/bin/odin", alloc)
}

@(private = "file")
resolve_default_root :: proc(alloc: mem.Allocator) -> string {
	cwd, err := os.get_working_directory(context.temp_allocator)
	if err == nil {
		direct, _ := filepath.join({cwd, "server", "main.odin"}, context.temp_allocator)
		if os.exists(direct) {
			return strings.clone(cwd, alloc)
		}
		parent := filepath.dir(cwd)
		parent_probe, _ := filepath.join({parent, "server", "main.odin"}, context.temp_allocator)
		if os.exists(parent_probe) {
			return strings.clone(parent, alloc)
		}
	}
	return strings.clone(".", alloc)
}

main :: proc() {
	when ODIN_DEBUG {
		// Note: `when` does NOT open a new lexical scope in Odin, so this `defer`
		// executes when `main` exits — reporting every server leak or bad free.
		track: mem.Tracking_Allocator
		mem.tracking_allocator_init(&track, context.allocator)
		context.allocator = mem.tracking_allocator(&track)
		defer {
			if len(track.allocation_map) > 0 {
				fmt.eprintfln("[odin-lab] LEAKS: %d allocations", len(track.allocation_map))
				for _, entry in track.allocation_map {
					fmt.eprintfln("  - %d bytes @ %v", entry.size, entry.location)
				}
			}
			if len(track.bad_free_array) > 0 {
				fmt.eprintfln("[odin-lab] BAD FREES: %d", len(track.bad_free_array))
			}
			mem.tracking_allocator_destroy(&track)
		}
	}

	port := 8686
	if env_port, ok_env := os.lookup_env("ODIN_LAB_PORT", context.temp_allocator); ok_env {
		if parsed, ok_p := strconv.parse_int(env_port); ok_p && parsed >= 0 && parsed <= 65535 {
			port = parsed
		}
	}

	odin_bin := resolve_default_odin_bin(context.allocator)
	defer delete(odin_bin)
	repo_root := resolve_default_root(context.allocator)
	defer delete(repo_root)

	args := os.args
	for i := 1; i < len(args); i += 1 {
		switch args[i] {
		case "--port":
			if i + 1 < len(args) {
				i += 1
				if parsed, ok_p := strconv.parse_int(args[i]); ok_p && parsed >= 0 && parsed <= 65535 {
					port = parsed
				}
			}
		case "--odin":
			if i + 1 < len(args) {
				i += 1
				delete(odin_bin)
				odin_bin = strings.clone(args[i])
			}
		case "--root":
			if i + 1 < len(args) {
				i += 1
				delete(repo_root)
				repo_root = strings.clone(args[i])
			}
		}
	}

	sa := posix.sigaction_t{
		sa_handler = handle_shutdown_signal,
	}
	_ = posix.sigaction(.SIGINT, &sa, nil)
	_ = posix.sigaction(.SIGTERM, &sa, nil)

	state, ok := start_server(port, odin_bin, repo_root, context.allocator)
	if !ok {
		fmt.eprintfln("[odin-lab] Failed to bind 127.0.0.1:%d", port)
		os.exit(1)
	}
	defer stop_server(state)

	fmt.printfln("Catbot's Odin Workshop listening on http://127.0.0.1:%d (%s)", state.port, state.odin_version)
	fmt.printfln("Serving web/ from %s", state.web_dir)

	for !g_shutdown_requested {
		time.sleep(100 * time.Millisecond)
	}
	fmt.println("\nShutting down Catbot's Odin Workshop...")
}
