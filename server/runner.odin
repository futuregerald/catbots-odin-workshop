package workshop_server

import "core:c"
import "core:crypto"
import "core:fmt"
import "core:math"
import "core:mem"
import "core:os"
import "core:path/filepath"
import "core:strings"
import "core:sync"
import "core:sys/posix"
import "core:thread"
import "core:time"

MAX_CAPTURE_BYTES     :: 64 * 1024
COMPILE_TIMEOUT       :: 12 * time.Second
RUN_TIMEOUT           :: 2500 * time.Millisecond
RAYLIB_BUILD_TIMEOUT  :: 20 * time.Second
MIN_RAYLIB_JUMP_VEL   :: f32(-2400.0)
MAX_RAYLIB_JUMP_VEL   :: f32(800.0)
MIN_RAYLIB_GRAVITY    :: f32(-400.0)
MAX_RAYLIB_GRAVITY    :: f32(5000.0)
MIN_TD_GOLD           :: 40
MAX_TD_GOLD           :: 2000
MIN_TD_WAVE_SPEED     :: f32(0.5)
MAX_TD_WAVE_SPEED     :: f32(4.0)
MIN_TD_TOWER_RANGE    :: f32(60.0)
MAX_TD_TOWER_RANGE    :: f32(400.0)

Runner_Config :: struct {
	odin_bin:            string,
	repo_root:           string,
	starter_project_dir: string,
	td_starter_dir:      string,
}

Proc_Output :: struct {
	stdout:    string,
	stderr:    string,
	exit_code: int,
	timed_out: bool,
	truncated: bool,
	elapsed:   time.Duration,
}

Active_Raylib :: struct {
	mu:      sync.Mutex,
	pid:     posix.pid_t,
	tmp_dir: string,
	reaper:  ^thread.Thread,
}

Runner_Runtime :: struct {
	cfg:         Runner_Config,
	heap_alloc:  mem.Allocator,
	spawn_mutex: sync.Mutex,
	launch_mu:   sync.Mutex,
	raylib:      Active_Raylib,
}

set_fd_cloexec :: proc(fd: posix.FD) -> bool {
	if fd < 0 {
		return false
	}
	return posix.fcntl(fd, .SETFD, i32(posix.FD_CLOEXEC)) != -1
}

@(private = "file")
set_fd_nonblock :: proc(fd: posix.FD) -> bool {
	flags := posix.fcntl(fd, .GETFL)
	if flags == -1 {
		return false
	}
	return posix.fcntl(fd, .SETFL, flags | c.int(posix.O_NONBLOCK)) != -1
}

generate_run_nonce :: proc(alloc: mem.Allocator) -> string {
	raw: [8]byte
	crypto.rand_bytes(raw[:])
	hex := "0123456789abcdef"
	buf := make([]byte, 16, alloc)
	for b, i in raw {
		buf[i * 2] = hex[(b >> 4) & 0xF]
		buf[i * 2 + 1] = hex[b & 0xF]
	}
	return string(buf)
}

@(private = "file")
build_minimal_env :: proc(include_host_path: bool, tmp_dir: string, alloc: mem.Allocator) -> []string {
	env := make([dynamic]string, 0, 6, alloc)
	if include_host_path {
		host_path, err_p := os.lookup_env("PATH", alloc)
		if err_p {
			append(&env, fmt.aprintf("PATH=%s", host_path, allocator = alloc))
			delete(host_path, alloc)
		} else {
			append(&env, strings.clone("PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin", alloc))
		}
		if host_home, ok_h := os.lookup_env("HOME", alloc); ok_h {
			append(&env, fmt.aprintf("HOME=%s", host_home, allocator = alloc))
			delete(host_home, alloc)
		}
		if odin_root, ok_r := os.lookup_env("ODIN_ROOT", alloc); ok_r {
			append(&env, fmt.aprintf("ODIN_ROOT=%s", odin_root, allocator = alloc))
			delete(odin_root, alloc)
		}
		if len(tmp_dir) > 0 {
			append(&env, fmt.aprintf("TMPDIR=%s", tmp_dir, allocator = alloc))
		}
	} else {
		append(&env, strings.clone("PATH=/usr/bin:/bin", alloc))
		append(&env, fmt.aprintf("TMPDIR=%s", tmp_dir, allocator = alloc))
		append(&env, fmt.aprintf("HOME=%s", tmp_dir, allocator = alloc))
	}
	return env[:]
}

@(private = "file")
close_fd_if_open :: proc(fd: ^posix.FD) {
	if fd^ >= 0 {
		posix.close(fd^)
		fd^ = -1
	}
}

@(private = "file")
reap_pid :: proc(pid: posix.pid_t) -> (exit_code: int) {
	if pid <= 0 {
		return -1
	}
	status: c.int
	for {
		wpid := posix.waitpid(pid, &status, {})
		if wpid == -1 && posix.errno() == .EINTR {
			continue
		}
		break
	}
	if posix.WIFEXITED(status) {
		return int(posix.WEXITSTATUS(status))
	}
	if posix.WIFSIGNALED(status) {
		return 128 + int(posix.WTERMSIG(status))
	}
	return -1
}

// Spawns a child process in its own POSIX process group (`setpgid(0, 0)`),
// holding `spawn_mutex` across pipe setup + fork so concurrent threads never
// leak pipe write-ends across unrelated subprocesses.
@(private = "file")
spawn_in_process_group :: proc(
	spawn_mutex: ^sync.Mutex,
	command: []string,
	working_dir: string,
	env_list: []string,
	capture_pipes: bool,
) -> (pid: posix.pid_t, stdout_rd: posix.FD, stderr_rd: posix.FD, ok: bool) {
	stdout_rd = -1
	stderr_rd = -1
	if len(command) == 0 {
		return -1, -1, -1, false
	}

	c_exe := strings.clone_to_cstring(command[0], context.temp_allocator)
	c_argv := make([]cstring, len(command) + 1, context.temp_allocator)
	for arg, i in command {
		c_argv[i] = strings.clone_to_cstring(arg, context.temp_allocator)
	}
	c_argv[len(command)] = nil

	c_envp: [^]cstring
	if len(env_list) > 0 {
		c_env := make([]cstring, len(env_list) + 1, context.temp_allocator)
		for item, i in env_list {
			c_env[i] = strings.clone_to_cstring(item, context.temp_allocator)
		}
		c_env[len(env_list)] = nil
		c_envp = raw_data(c_env)
	} else {
		c_envp = posix.environ
	}

	c_cwd: cstring
	if len(working_dir) > 0 {
		c_cwd = strings.clone_to_cstring(working_dir, context.temp_allocator)
	}

	err_pipe: [2]posix.FD = {-1, -1}
	out_pipe: [2]posix.FD = {-1, -1}
	serr_pipe: [2]posix.FD = {-1, -1}

	sync.mutex_lock(spawn_mutex)
	locked := true
	defer if locked {
		sync.mutex_unlock(spawn_mutex)
	}

	if posix.pipe(&err_pipe) != .OK {
		return -1, -1, -1, false
	}
	_ = set_fd_cloexec(err_pipe[0])
	_ = set_fd_cloexec(err_pipe[1])

	if capture_pipes {
		if posix.pipe(&out_pipe) != .OK || posix.pipe(&serr_pipe) != .OK {
			close_fd_if_open(&err_pipe[0])
			close_fd_if_open(&err_pipe[1])
			close_fd_if_open(&out_pipe[0])
			close_fd_if_open(&out_pipe[1])
			close_fd_if_open(&serr_pipe[0])
			close_fd_if_open(&serr_pipe[1])
			return -1, -1, -1, false
		}
		_ = set_fd_cloexec(out_pipe[0])
		_ = set_fd_cloexec(out_pipe[1])
		_ = set_fd_cloexec(serr_pipe[0])
		_ = set_fd_cloexec(serr_pipe[1])
	}

	child_pid := posix.fork()
	if child_pid < 0 {
		close_fd_if_open(&err_pipe[0])
		close_fd_if_open(&err_pipe[1])
		close_fd_if_open(&out_pipe[0])
		close_fd_if_open(&out_pipe[1])
		close_fd_if_open(&serr_pipe[0])
		close_fd_if_open(&serr_pipe[1])
		return -1, -1, -1, false
	}

	if child_pid == 0 {
		// Child: start a fresh process group so `kill(-pgid, SIGKILL)` reaps grandchildren too.
		_ = posix.setpgid(0, 0)

		null_fd := posix.open("/dev/null", {.RDWR})
		if null_fd >= 0 {
			_ = posix.dup2(null_fd, posix.STDIN_FILENO)
			if !capture_pipes {
				_ = posix.dup2(null_fd, posix.STDOUT_FILENO)
				_ = posix.dup2(null_fd, posix.STDERR_FILENO)
			}
			if null_fd > posix.STDERR_FILENO {
				posix.close(null_fd)
			}
		}

		if capture_pipes {
			_ = posix.dup2(out_pipe[1], posix.STDOUT_FILENO)
			_ = posix.dup2(serr_pipe[1], posix.STDERR_FILENO)
		}

		if c_cwd != nil {
			if posix.chdir(c_cwd) != .OK {
				code := u8(posix.errno())
				_ = posix.write(err_pipe[1], &code, 1)
				posix._exit(126)
			}
		}

		_ = posix.execve(c_exe, raw_data(c_argv), c_envp)
		code := u8(posix.errno())
		_ = posix.write(err_pipe[1], &code, 1)
		posix._exit(126)
	}

	// Parent: close child-side write ends before releasing `spawn_mutex`.
	close_fd_if_open(&err_pipe[1])
	close_fd_if_open(&out_pipe[1])
	close_fd_if_open(&serr_pipe[1])
	sync.mutex_unlock(spawn_mutex)
	locked = false

	defer close_fd_if_open(&err_pipe[0])

	exec_err_byte: u8
	for {
		n := posix.read(err_pipe[0], &exec_err_byte, 1)
		if n == -1 && posix.errno() == .EINTR {
			continue
		}
		if n == 1 {
			_ = reap_pid(child_pid)
			close_fd_if_open(&out_pipe[0])
			close_fd_if_open(&serr_pipe[0])
			return -1, -1, -1, false
		}
		break
	}

	return child_pid, out_pipe[0], serr_pipe[0], true
}

@(private = "file")
drain_pipe_fd :: proc(
	fd: ^posix.FD,
	dst: ^[dynamic]byte,
	max_bytes: int,
	truncated: ^bool,
) {
	if fd^ < 0 {
		return
	}
	scratch: [4096]byte
	for {
		n := posix.read(fd^, raw_data(scratch[:]), len(scratch))
		if n > 0 {
			chunk := scratch[:int(n)]
			if len(dst^) < max_bytes {
				room := max_bytes - len(dst^)
				if len(chunk) <= room {
					append(dst, ..chunk)
				} else {
					append(dst, ..chunk[:room])
					truncated^ = true
				}
			} else {
				// Keep draining and discarding past the cap so chatty children never pipe-deadlock.
				truncated^ = true
			}
			continue
		}
		if n == 0 {
			close_fd_if_open(fd)
			return
		}
		err := posix.errno()
		if err == .EINTR {
			continue
		}
		if err == .EAGAIN || err == .EWOULDBLOCK {
			return
		}
		close_fd_if_open(fd)
		return
	}
}

run_command_with_timeout :: proc(
	spawn_mutex: ^sync.Mutex,
	command: []string,
	working_dir: string,
	env_list: []string,
	timeout: time.Duration,
	max_bytes: int,
	alloc: mem.Allocator,
) -> (out: Proc_Output, ok: bool) {
	start := time.tick_now()
	pid, out_fd, err_fd, spawned := spawn_in_process_group(
		spawn_mutex,
		command,
		working_dir,
		env_list,
		true,
	)
	if !spawned {
		out.exit_code = -1
		out.elapsed = time.tick_since(start)
		return out, false
	}

	_ = set_fd_nonblock(out_fd)
	_ = set_fd_nonblock(err_fd)
	defer close_fd_if_open(&out_fd)
	defer close_fd_if_open(&err_fd)

	stdout_buf := make([dynamic]byte, 0, 1024, alloc)
	stderr_buf := make([dynamic]byte, 0, 1024, alloc)

	for out_fd >= 0 || err_fd >= 0 {
		if time.tick_since(start) >= timeout {
			out.timed_out = true
			_ = posix.kill(-pid, .SIGKILL)
			break
		}

		pfds: [2]posix.pollfd
		nfds: posix.nfds_t = 0
		out_slot := -1
		err_slot := -1
		if out_fd >= 0 {
			out_slot = int(nfds)
			pfds[nfds] = posix.pollfd{fd = out_fd, events = {.IN}}
			nfds += 1
		}
		if err_fd >= 0 {
			err_slot = int(nfds)
			pfds[nfds] = posix.pollfd{fd = err_fd, events = {.IN}}
			nfds += 1
		}

		if nfds == 0 {
			break
		}

		rc := posix.poll(raw_data(pfds[:]), nfds, 10)
		if rc > 0 {
			if out_slot >= 0 && pfds[out_slot].revents != {} {
				drain_pipe_fd(&out_fd, &stdout_buf, max_bytes, &out.truncated)
			}
			if err_slot >= 0 && pfds[err_slot].revents != {} {
				drain_pipe_fd(&err_fd, &stderr_buf, max_bytes, &out.truncated)
			}
		} else if rc == -1 && posix.errno() != .EINTR {
			break
		}
	}

	// Ensure the child process group is stopped and fully reaped (0 zombies).
	if !out.timed_out {
		for {
			status: c.int
			wpid := posix.waitpid(pid, &status, {.NOHANG})
			if wpid == pid {
				if posix.WIFEXITED(status) {
					out.exit_code = int(posix.WEXITSTATUS(status))
				} else if posix.WIFSIGNALED(status) {
					out.exit_code = 128 + int(posix.WTERMSIG(status))
				}
				break
			}
			if wpid == -1 {
				if posix.errno() == .EINTR {
					continue
				}
				break
			}
			if time.tick_since(start) >= timeout {
				out.timed_out = true
				_ = posix.kill(-pid, .SIGKILL)
				out.exit_code = reap_pid(pid)
				break
			}
			time.sleep(5 * time.Millisecond)
		}
	} else {
		close_fd_if_open(&out_fd)
		close_fd_if_open(&err_fd)
		out.exit_code = reap_pid(pid)
	}

	out.stdout = string(stdout_buf[:])
	out.stderr = string(stderr_buf[:])
	out.elapsed = time.tick_since(start)
	return out, true
}

@(private = "file")
has_top_level_main_proc :: proc(code: string) -> bool {
	rest := code
	for line in strings.split_lines_iterator(&rest) {
		trimmed := strings.trim_space(line)
		if strings.has_prefix(trimmed, "//") {
			continue
		}
		if strings.has_prefix(trimmed, "main") {
			after := strings.trim_space(trimmed[len("main"):])
			if strings.has_prefix(after, "::") {
				rhs := strings.trim_space(after[2:])
				if strings.has_prefix(rhs, "proc") {
					return true
				}
			}
		}
	}
	return false
}

run_odin_mission :: proc(
	rt: ^Runner_Runtime,
	mission: Mission_Spec,
	user_code: string,
	check_only: bool,
	alloc: mem.Allocator,
) -> (resp: Run_Response) {
	if len(user_code) > 64 * 1024 {
		resp.ok = false
		resp.phase = strings.clone("error", alloc)
		resp.kenji_summary = strings.clone("Code exceeds the 64 KiB workbench limit.", alloc)
		return resp
	}

	if mission.harness_mode == .Tracking_Harness && has_top_level_main_proc(user_code) {
		diags := make([]Diagnostic, 1, alloc)
		diags[0] = Diagnostic{
			file    = strings.clone("user.odin", alloc),
			line    = 1,
			col     = 1,
			kind    = strings.clone("error", alloc),
			message = strings.clone("Redeclaration of 'main' in workshop bench mission", alloc),
			tip     = strings.clone("This workshop bench already provides `main :: proc()` to run behavioral tests on your procedure. Keep your helper procedures here without a second `main`.", alloc),
		}
		resp.ok = true
		resp.phase = strings.clone("compile", alloc)
		resp.passed = false
		resp.exit_code = 1
		resp.diagnostics = diags
		resp.kenji_summary = strings.clone("Remove the extra `main :: proc()` — the workshop bench calls your procedure automatically!", alloc)
		return resp
	}

	tmp_dir, mk_err := os.make_directory_temp("", "catbot-run-*", alloc)
	if mk_err != nil {
		resp.ok = false
		resp.phase = strings.clone("error", alloc)
		resp.kenji_summary = strings.clone("Could not create temporary workbench directory.", alloc)
		return resp
	}
	defer {
		_ = os.remove_all(tmp_dir)
		delete(tmp_dir, alloc)
	}

	nonce := generate_run_nonce(alloc)
	defer delete(nonce, alloc)

	files := build_mission_sandbox_files(mission, user_code, nonce, context.temp_allocator)
	for f in files {
		full_path, _ := filepath.join({tmp_dir, f.rel_path}, context.temp_allocator)
		parent := filepath.dir(full_path)
		if parent != tmp_dir {
			_ = os.make_directory_all(parent)
		}
		if w_err := os.write_entire_file(full_path, f.content); w_err != nil {
			resp.ok = false
			resp.phase = strings.clone("error", alloc)
			resp.kenji_summary = strings.clone("Failed to stage mission source in sandbox.", alloc)
			return resp
		}
	}

	bin_path, _ := filepath.join({tmp_dir, "mission_bin"}, context.temp_allocator)

	// Phase 1: Compile user code + mission harness with `-debug` (no `-vet-unused`
	// so beginners experimenting with scratch variables aren't blocked while real
	// type, cast, syntax, pointer, and switch errors fire crisply).
	compile_cmd: []string
	if check_only {
		compile_cmd = {rt.cfg.odin_bin, "check", tmp_dir, "-debug"}
	} else {
		compile_cmd = {
			rt.cfg.odin_bin,
			"build",
			tmp_dir,
			fmt.tprintf("-out:%s", bin_path),
			"-debug",
		}
	}

	compile_env := build_minimal_env(true, tmp_dir, context.temp_allocator)
	comp_out, comp_ok := run_command_with_timeout(
		&rt.spawn_mutex,
		compile_cmd,
		tmp_dir,
		compile_env,
		COMPILE_TIMEOUT,
		MAX_CAPTURE_BYTES,
		context.temp_allocator,
	)
	resp.compile_ms = i64(time.duration_milliseconds(comp_out.elapsed))
	if !comp_ok {
		resp.ok = false
		resp.phase = strings.clone("error", alloc)
		resp.kenji_summary = strings.clone("Could not launch local Odin compiler binary.", alloc)
		return resp
	}

	combined_compile_err := comp_out.stderr
	if len(combined_compile_err) == 0 && len(comp_out.stdout) > 0 && comp_out.exit_code != 0 {
		combined_compile_err = comp_out.stdout
	}

	if comp_out.timed_out || comp_out.exit_code != 0 {
		resp.ok = true
		resp.phase = strings.clone(comp_out.timed_out ? "timeout" : "compile", alloc)
		resp.passed = false
		resp.exit_code = comp_out.exit_code
		resp.timed_out = comp_out.timed_out
		resp.truncated = comp_out.truncated
		resp.stderr = strip_tmp_dir_prefixes(combined_compile_err, tmp_dir, alloc)
		resp.diagnostics = parse_odin_diagnostics(combined_compile_err, tmp_dir, alloc)
		_, reactions, summary := evaluate_mission_outcome(
			mission.id,
			false,
			comp_out.timed_out,
			comp_out.exit_code,
			"",
			{},
			false,
			alloc,
		)
		resp.reactions = reactions
		resp.kenji_summary = summary
		resp.discovered_reaction_ids = collect_reaction_ids(reactions, alloc)
		return resp
	}

	if check_only {
		resp.ok = true
		resp.phase = strings.clone("check", alloc)
		resp.passed = false
		resp.exit_code = 0
		resp.kenji_summary = strings.clone("Clean Odin type check! Hit RUN to see Catbot act it out.", alloc)
		return resp
	}

	// Phase 2: Execute the compiled binary directly in its own process group with minimal env.
	run_env := build_minimal_env(false, tmp_dir, context.temp_allocator)
	run_out, run_ok := run_command_with_timeout(
		&rt.spawn_mutex,
		{bin_path},
		tmp_dir,
		run_env,
		RUN_TIMEOUT,
		MAX_CAPTURE_BYTES,
		context.temp_allocator,
	)
	resp.run_ms = i64(time.duration_milliseconds(run_out.elapsed))
	if !run_ok {
		resp.ok = false
		resp.phase = strings.clone("error", alloc)
		resp.kenji_summary = strings.clone("Failed to execute compiled mission binary.", alloc)
		return resp
	}

	clean_stdout, telemetry, has_event := extract_nonced_events(run_out.stdout, nonce, alloc)
	clean_stderr := strip_tmp_dir_prefixes(run_out.stderr, tmp_dir, alloc)

	passed, reactions, summary := evaluate_mission_outcome(
		mission.id,
		true,
		run_out.timed_out,
		run_out.exit_code,
		clean_stdout,
		telemetry,
		has_event,
		alloc,
	)

	resp.ok = true
	resp.phase = strings.clone(run_out.timed_out ? "timeout" : "run", alloc)
	resp.passed = passed
	resp.exit_code = run_out.exit_code
	resp.timed_out = run_out.timed_out
	resp.truncated = run_out.truncated
	resp.stdout = clean_stdout
	resp.stderr = clean_stderr
	resp.telemetry = telemetry
	resp.reactions = reactions
	resp.discovered_reaction_ids = collect_reaction_ids(reactions, alloc)
	resp.kenji_summary = summary
	return resp
}

@(private = "file")
collect_reaction_ids :: proc(reactions: []Reaction, alloc: mem.Allocator) -> []string {
	ids := make([]string, len(reactions), alloc)
	for r, i in reactions {
		ids[i] = strings.clone(r.id, alloc)
	}
	return ids
}

@(private = "file")
Raylib_Reaper_Args :: struct {
	rt:      ^Runner_Runtime,
	pid:     posix.pid_t,
	tmp_dir: string,
}

@(private = "file")
raylib_reaper_proc :: proc(t: ^thread.Thread) {
	args := (^Raylib_Reaper_Args)(t.data)
	heap := args.rt.heap_alloc
	defer {
		delete(args.tmp_dir, heap)
		free(args, heap)
	}

	status: c.int
	for {
		reaped := false
		sync.mutex_lock(&args.rt.raylib.mu)
		wpid := posix.waitpid(args.pid, &status, {.NOHANG})
		if wpid == args.pid || (wpid == -1 && posix.errno() != .EINTR) {
			if args.rt.raylib.pid == args.pid {
				args.rt.raylib.pid = 0
				if len(args.rt.raylib.tmp_dir) > 0 {
					delete(args.rt.raylib.tmp_dir, heap)
					args.rt.raylib.tmp_dir = ""
				}
			}
			reaped = true
		}
		sync.mutex_unlock(&args.rt.raylib.mu)
		if reaped {
			break
		}
		time.sleep(15 * time.Millisecond)
	}

	_ = os.remove_all(args.tmp_dir)
}

stop_active_raylib :: proc(rt: ^Runner_Runtime) {
	sync.mutex_lock(&rt.raylib.mu)
	if rt.raylib.pid > 0 {
		_ = posix.kill(-rt.raylib.pid, .SIGKILL)
	}
	prior_reaper := rt.raylib.reaper
	rt.raylib.reaper = nil
	sync.mutex_unlock(&rt.raylib.mu)

	if prior_reaper != nil {
		thread.join(prior_reaper)
		thread.destroy(prior_reaper)
	}
}

build_or_launch_raylib :: proc(
	rt: ^Runner_Runtime,
	req: Launch_Raylib_Request,
	dry_run: bool,
	alloc: mem.Allocator,
) -> (resp: Launch_Raylib_Response) {
	if math.is_nan(req.jump_vel) || math.is_inf(req.jump_vel, 0) ||
	   math.is_nan(req.gravity) || math.is_inf(req.gravity, 0) {
		resp.ok = false
		resp.message = strings.clone("jumpVel and gravity must be finite numbers.", alloc)
		return resp
	}

	jump_vel := clamp(req.jump_vel, MIN_RAYLIB_JUMP_VEL, MAX_RAYLIB_JUMP_VEL)
	gravity := clamp(req.gravity, MIN_RAYLIB_GRAVITY, MAX_RAYLIB_GRAVITY)
	resp.jump_vel = jump_vel
	resp.gravity = gravity
	resp.dry_run = dry_run

	// Allocate long-lived launch state on `rt.heap_alloc` (never the per-request arena).
	heap := rt.heap_alloc if rt.heap_alloc.procedure != nil else context.allocator
	dir_alloc := alloc if dry_run else heap
	tmp_dir, mk_err := os.make_directory_temp("", "catbot-raylib-*", dir_alloc)
	if mk_err != nil {
		resp.ok = false
		resp.message = strings.clone("Failed to create temp Raylib build directory.", alloc)
		return resp
	}

	cleanup_tmp := true
	defer if cleanup_tmp {
		_ = os.remove_all(tmp_dir)
		delete(tmp_dir, dir_alloc)
	}

	source_files := []string{"main.odin", "game.odin", "level.odin"}
	for name in source_files {
		src_path, _ := filepath.join({rt.cfg.starter_project_dir, name}, context.temp_allocator)
		data, r_err := os.read_entire_file(src_path, context.temp_allocator)
		if r_err != nil {
			resp.ok = false
			resp.message = fmt.aprintf("Missing starter-project file: %s", name, allocator = alloc)
			return resp
		}
		dst_path, _ := filepath.join({tmp_dir, name}, context.temp_allocator)
		if w_err := os.write_entire_file(dst_path, data); w_err != nil {
			resp.ok = false
			resp.message = strings.clone("Failed to stage starter-project files.", alloc)
			return resp
		}
	}

	// Only validated finite clamped f32 constants are ever emitted — zero raw code injection.
	tuning_src := fmt.tprintf(
		"package game\n\nJUMP_VEL :: f32(%.3f)\nGRAVITY  :: f32(%.3f)\n",
		jump_vel,
		gravity,
	)
	tuning_path, _ := filepath.join({tmp_dir, "workshop_tuning.odin"}, context.temp_allocator)
	if w_err := os.write_entire_file(tuning_path, tuning_src); w_err != nil {
		resp.ok = false
		resp.message = strings.clone("Failed to write validated tuning constants.", alloc)
		return resp
	}

	bin_path, _ := filepath.join({tmp_dir, "catbot_cartridge"}, context.temp_allocator)
	build_cmd := []string{
		rt.cfg.odin_bin,
		"build",
		tmp_dir,
		fmt.tprintf("-out:%s", bin_path),
		"-debug",
	}
	build_env := build_minimal_env(true, tmp_dir, context.temp_allocator)
	build_out, build_ok := run_command_with_timeout(
		&rt.spawn_mutex,
		build_cmd,
		tmp_dir,
		build_env,
		RAYLIB_BUILD_TIMEOUT,
		MAX_CAPTURE_BYTES,
		context.temp_allocator,
	)
	resp.compile_ms = i64(time.duration_milliseconds(build_out.elapsed))
	if !build_ok || build_out.timed_out || build_out.exit_code != 0 {
		resp.ok = false
		resp.message = strings.clone("Failed to build native Raylib cartridge.", alloc)
		return resp
	}

	if dry_run {
		resp.ok = true
		resp.message = fmt.aprintf("Native Raylib cartridge compiled cleanly (JUMP_VEL=%.0f, GRAVITY=%.0f).", jump_vel, gravity, allocator = alloc)
		return resp
	}

	// Cap to 1 active Raylib process: serialize stop -> spawn -> register under `launch_mu`.
	sync.mutex_lock(&rt.launch_mu)
	defer sync.mutex_unlock(&rt.launch_mu)

	stop_active_raylib(rt)

	// Inherit desktop environment so macOS Cocoa window & audio initialize cleanly.
	pid, _, _, spawned := spawn_in_process_group(
		&rt.spawn_mutex,
		{bin_path},
		tmp_dir,
		nil,
		false,
	)
	if !spawned {
		resp.ok = false
		resp.message = strings.clone("Built Raylib cartridge, but failed to start native window.", alloc)
		return resp
	}

	// Ownership of `tmp_dir` now transfers to the background reaper thread.
	cleanup_tmp = false

	args := new(Raylib_Reaper_Args, heap)
	args^ = Raylib_Reaper_Args{
		rt      = rt,
		pid     = pid,
		tmp_dir = strings.clone(tmp_dir, heap),
	}

	prev_alloc := context.allocator
	context.allocator = heap
	reaper := thread.create(raylib_reaper_proc)
	context.allocator = prev_alloc
	reaper.data = args

	sync.mutex_lock(&rt.raylib.mu)
	rt.raylib.pid = pid
	rt.raylib.tmp_dir = tmp_dir
	rt.raylib.reaper = reaper
	sync.mutex_unlock(&rt.raylib.mu)

	thread.start(reaper)

	resp.ok = true
	resp.pid = int(pid)
	resp.message = fmt.aprintf("Launched Catbot's Native Raylib Cartridge (JUMP_VEL=%.0f, GRAVITY=%.0f)!", jump_vel, gravity, allocator = alloc)
	return resp
}

build_or_launch_tower_defense :: proc(
	rt: ^Runner_Runtime,
	req: Launch_TD_Request,
	dry_run: bool,
	alloc: mem.Allocator,
) -> (resp: Launch_TD_Response) {
	if math.is_nan(req.wave_speed) || math.is_inf(req.wave_speed, 0) ||
	   math.is_nan(req.tower_range) || math.is_inf(req.tower_range, 0) {
		resp.ok = false
		resp.message = strings.clone("waveSpeed and towerRange must be finite numbers.", alloc)
		return resp
	}

	start_gold := clamp(req.start_gold, MIN_TD_GOLD, MAX_TD_GOLD)
	wave_speed := clamp(req.wave_speed, MIN_TD_WAVE_SPEED, MAX_TD_WAVE_SPEED)
	tower_range := clamp(req.tower_range, MIN_TD_TOWER_RANGE, MAX_TD_TOWER_RANGE)
	resp.start_gold = start_gold
	resp.wave_speed = wave_speed
	resp.tower_range = tower_range
	resp.dry_run = dry_run

	heap := rt.heap_alloc if rt.heap_alloc.procedure != nil else context.allocator
	dir_alloc := alloc if dry_run else heap
	tmp_dir, mk_err := os.make_directory_temp("", "catbot-td-*", dir_alloc)
	if mk_err != nil {
		resp.ok = false
		resp.message = strings.clone("Failed to create temp Tower Defense build directory.", alloc)
		return resp
	}

	cleanup_tmp := true
	defer if cleanup_tmp {
		_ = os.remove_all(tmp_dir)
		delete(tmp_dir, dir_alloc)
	}

	source_files := []string{"main.odin", "grid.odin", "aseprite.odin", "game.odin"}
	for name in source_files {
		src_path, _ := filepath.join({rt.cfg.td_starter_dir, name}, context.temp_allocator)
		data, r_err := os.read_entire_file(src_path, context.temp_allocator)
		if r_err != nil {
			resp.ok = false
			resp.message = fmt.aprintf("Missing tower-defense-starter file: %s", name, allocator = alloc)
			return resp
		}
		dst_path, _ := filepath.join({tmp_dir, name}, context.temp_allocator)
		if w_err := os.write_entire_file(dst_path, data); w_err != nil {
			resp.ok = false
			resp.message = strings.clone("Failed to stage tower-defense-starter source files.", alloc)
			return resp
		}
	}

	assets_dst_dir, _ := filepath.join({tmp_dir, "assets"}, context.temp_allocator)
	if mk_assets_err := os.make_directory_all(assets_dst_dir); mk_assets_err != nil {
		resp.ok = false
		resp.message = strings.clone("Failed to create temp assets directory.", alloc)
		return resp
	}

	asset_files := []string{
		"clockwork_creep.png",
		"clockwork_creep.json",
		"brass_towers.png",
		"brass_towers.json",
		"fx_sparks.png",
		"fx_sparks.json",
	}
	for name in asset_files {
		src_path, _ := filepath.join({rt.cfg.td_starter_dir, "assets", name}, context.temp_allocator)
		data, r_err := os.read_entire_file(src_path, context.temp_allocator)
		if r_err != nil {
			resp.ok = false
			resp.message = fmt.aprintf("Missing tower-defense-starter asset: %s", name, allocator = alloc)
			return resp
		}
		dst_path, _ := filepath.join({assets_dst_dir, name}, context.temp_allocator)
		if w_err := os.write_entire_file(dst_path, data); w_err != nil {
			resp.ok = false
			resp.message = strings.clone("Failed to stage tower-defense-starter assets.", alloc)
			return resp
		}
	}

	tuning_src := fmt.tprintf(
		"package td_game\n\nSTART_GOLD  :: %d\nWAVE_SPEED  :: f32(%.3f)\nTOWER_RANGE :: f32(%.3f)\n",
		start_gold,
		wave_speed,
		tower_range,
	)
	tuning_path, _ := filepath.join({tmp_dir, "workshop_tuning.odin"}, context.temp_allocator)
	if w_err := os.write_entire_file(tuning_path, tuning_src); w_err != nil {
		resp.ok = false
		resp.message = strings.clone("Failed to write validated TD tuning constants.", alloc)
		return resp
	}

	bin_path, _ := filepath.join({tmp_dir, "brass_bastion_td"}, context.temp_allocator)
	build_cmd := []string{
		rt.cfg.odin_bin,
		"build",
		tmp_dir,
		fmt.tprintf("-out:%s", bin_path),
		"-debug",
	}
	build_env := build_minimal_env(true, tmp_dir, context.temp_allocator)
	build_out, build_ok := run_command_with_timeout(
		&rt.spawn_mutex,
		build_cmd,
		tmp_dir,
		build_env,
		RAYLIB_BUILD_TIMEOUT,
		MAX_CAPTURE_BYTES,
		context.temp_allocator,
	)
	resp.compile_ms = i64(time.duration_milliseconds(build_out.elapsed))
	if !build_ok || build_out.timed_out || build_out.exit_code != 0 {
		resp.ok = false
		resp.message = strings.clone("Failed to build native Brass Bastion Tower Defense.", alloc)
		return resp
	}

	if dry_run {
		resp.ok = true
		resp.message = fmt.aprintf(
			"Brass Bastion TD compiled cleanly (GOLD=%d, SPEED=%.1fx, RANGE=%.0f).",
			start_gold,
			wave_speed,
			tower_range,
			allocator = alloc,
		)
		return resp
	}

	sync.mutex_lock(&rt.launch_mu)
	defer sync.mutex_unlock(&rt.launch_mu)

	stop_active_raylib(rt)

	pid, _, _, spawned := spawn_in_process_group(
		&rt.spawn_mutex,
		{bin_path},
		tmp_dir,
		nil,
		false,
	)
	if !spawned {
		resp.ok = false
		resp.message = strings.clone("Built Brass Bastion TD, but failed to start native window.", alloc)
		return resp
	}

	cleanup_tmp = false

	args := new(Raylib_Reaper_Args, heap)
	args^ = Raylib_Reaper_Args{
		rt      = rt,
		pid     = pid,
		tmp_dir = strings.clone(tmp_dir, heap),
	}

	prev_alloc := context.allocator
	context.allocator = heap
	reaper := thread.create(raylib_reaper_proc)
	context.allocator = prev_alloc
	reaper.data = args

	sync.mutex_lock(&rt.raylib.mu)
	rt.raylib.pid = pid
	rt.raylib.tmp_dir = tmp_dir
	rt.raylib.reaper = reaper
	sync.mutex_unlock(&rt.raylib.mu)

	thread.start(reaper)

	resp.ok = true
	resp.pid = int(pid)
	resp.message = fmt.aprintf(
		"Launched Brass Bastion Tower Defense (GOLD=%d, SPEED=%.1fx, RANGE=%.0f)!",
		start_gold,
		wave_speed,
		tower_range,
		allocator = alloc,
	)
	return resp
}
