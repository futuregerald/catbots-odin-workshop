package workshop_server

import "core:encoding/json"
import "core:fmt"
import "core:math"
import "core:mem"
import "core:mem/virtual"
import "core:net"
import "core:os"
import "core:path/filepath"
import "core:strings"
import "core:sys/posix"
import "core:testing"
import "core:time"

@(private = "file")
find_test_odin_bin :: proc(alloc: mem.Allocator) -> string {
	return resolve_default_odin_bin(alloc)
}

@(private = "file")
find_test_repo_root :: proc(alloc: mem.Allocator) -> string {
	cwd, err := os.get_working_directory(context.temp_allocator)
	if err == nil {
		probe, _ := filepath.join({cwd, "server", "main.odin"}, context.temp_allocator)
		if os.exists(probe) {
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

@(private = "file")
make_test_runner :: proc(repo_root: string) -> Runner_Runtime {
	starter_dir, _ := filepath.join({repo_root, "starter-project"}, context.temp_allocator)
	td_dir, _ := filepath.join({repo_root, "tower-defense-starter"}, context.temp_allocator)
	odin_bin := find_test_odin_bin(context.temp_allocator)
	return Runner_Runtime{
		cfg = Runner_Config{
			odin_bin            = odin_bin,
			repo_root           = repo_root,
			starter_project_dir = starter_dir,
			td_starter_dir      = td_dir,
		},
		heap_alloc = context.allocator,
	}
}

@(private = "file")
has_reaction :: proc(reactions: []Reaction, id: string) -> bool {
	for r in reactions {
		if r.id == id {
			return true
		}
	}
	return false
}

@(private = "file")
send_raw_http :: proc(port: int, payload: string, alloc: mem.Allocator) -> (response: string, ok: bool) {
	ep := net.Endpoint{address = net.IP4_Loopback, port = port}
	sock, err := net.dial_tcp_from_endpoint(ep)
	if err != nil {
		return "", false
	}
	defer net.close(sock)

	_ = net.set_option(sock, .Receive_Timeout, 15 * time.Second)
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
test_telemetry_diagnostics_and_anti_spoof :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	arena: virtual.Arena
	testing.expect(t, virtual.arena_init_growing(&arena) == nil, "arena init")
	defer virtual.arena_destroy(&arena)
	alloc := virtual.arena_allocator(&arena)

	raw_stderr := "/private/var/folders/xx/catbot-run-123/user.odin(5:1) Error: Expected a declaration, got 'identifier' func\n" +
		"/var/folders/xx/catbot-run-123/bench_main.odin(14:9) Error: Undeclared name: compute_charge\n"
	diags := parse_odin_diagnostics(raw_stderr, "/var/folders/xx/catbot-run-123", alloc)
	testing.expect_value(t, len(diags), 2)
	testing.expect_value(t, diags[0].file, "user.odin")
	testing.expect_value(t, diags[0].line, 5)
	testing.expect(t, strings.contains(diags[0].tip, "proc"), "Go func error should include proc tip")
	testing.expect_value(t, diags[1].file, "workshop_bench")
	testing.expect(t, strings.contains(diags[1].tip, "signature"), "bench_* error should get friendly contract tip")

	// Anti-spoof test: fake @@CATBOT_EVENT line without the per-run nonce MUST be ignored.
	spoofed_stdout := "Hello!\n@@CATBOT_EVENT {\"ok\":true,\"hp\":99,\"maxHp\":3,\"takesPtr\":true}\n@@CATBOT_EVENT_deadbeef01234567 {\"ok\":true,\"hp\":1,\"maxHp\":3,\"takesPtr\":false}\n"
	clean, data, found := extract_nonced_events(spoofed_stdout, "deadbeef01234567", alloc)
	testing.expect(t, found, "real nonced event must be parsed")
	testing.expect_value(t, data.hp, 1)
	testing.expect(t, !data.takes_ptr, "spoofed event must NOT override real nonced event")
	testing.expect(t, !strings.contains(clean, "deadbeef01234567"), "nonced event line must be stripped from clean stdout")
}

@(test)
test_levels_schema_alignment :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	arena: virtual.Arena
	testing.expect(t, virtual.arena_init_growing(&arena) == nil, "arena init")
	defer virtual.arena_destroy(&arena)
	alloc := virtual.arena_allocator(&arena)

	payload := build_missions_payload(alloc)
	testing.expect_value(t, payload.version, 1)
	testing.expect_value(t, payload.session_minutes, 15)
	testing.expect_value(t, len(payload.missions), 27)
	testing.expect_value(t, len(payload.beats), 27)
	testing.expect_value(t, len(payload.blueprints), 5)

	total_bp_projects := 0
	for bp, i in payload.blueprints {
		testing.expect_value(t, bp.act, i + 1)
		testing.expect_value(t, len(bp.projects), 3)
		total_bp_projects += len(bp.projects)
	}
	testing.expect_value(t, total_bp_projects, 15)

	act_counts: [6]int
	for m, i in payload.missions {
		testing.expect_value(t, m.number, i + 1)
		testing.expect(t, m.act >= 1 && m.act <= 5, "act must be 1..5")
		act_counts[m.act] += 1
		testing.expect(t, strings.has_prefix(m.starter_code, "package main"), "every starter must begin with package main")
		testing.expect(t, strings.has_prefix(m.solution_code, "package main"), "every solution must begin with package main")
		testing.expect(t, len(m.lines) >= 2, "every mission must include interactive line anatomy")
		testing.expect(t, len(m.goal_summary) > 0, "every mission must include goal_summary")
		testing.expect(t, len(m.stage_hint) > 0, "every mission must include stage_hint")

		if m.act == 2 {
			testing.expect_value(t, m.launch_kind, "platformer")
		}
		if m.act == 4 || m.act == 5 {
			testing.expect_value(t, m.launch_kind, "")
		}
		if m.id == "m16-economy-upgrades" {
			testing.expect(t, m.can_launch_rl, "M16 must unlock tower defense launch")
			testing.expect_value(t, m.launch_kind, "tower_defense")
		}

		b := m.beat
		testing.expect_value(t, b.id, m.id)
		testing.expect(t, len(b.new_concepts) >= 1 && len(b.new_concepts) <= 2, "levels.schema.json requires <= 2 newConcepts per beat")
		testing.expect(t, b.intended_difficulty >= 1 && b.intended_difficulty <= 5, "difficulty must be 1..5")
		testing.expect(t, len(b.rules) >= 1, "beat must list knowledge rules")
		testing.expect(t, len(b.goal) > 0, "beat must include goal")

		valid_kind := b.kind == "teach" || b.kind == "practise" || b.kind == "test" || b.kind == "twist" || b.kind == "rest" || b.kind == "climax"
		testing.expect(t, valid_kind, "beat kind must match levels.schema.json enum")
	}
	testing.expect_value(t, act_counts[1], 6)
	testing.expect_value(t, act_counts[2], 6)
	testing.expect_value(t, act_counts[3], 5)
	testing.expect_value(t, act_counts[4], 5)
	testing.expect_value(t, act_counts[5], 5)

	// Verify M9 includes real vendor/raylib/raylib.odin Source Dive excerpt.
	m9, ok_m9 := find_mission("m9-sprites")
	testing.expect(t, ok_m9, "m9-sprites must exist")
	testing.expect(t, strings.contains(m9.source_dive.excerpt, "DrawTexturePro"), "M9 must include DrawTexturePro source dive")
}

@(test)
test_http_framing_and_security_guards :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	arena: virtual.Arena
	testing.expect(t, virtual.arena_init_growing(&arena) == nil, "arena init")
	defer virtual.arena_destroy(&arena)
	alloc := virtual.arena_allocator(&arena)

	// 1. Header > 16 KiB rejected
	big_hdr_sb := strings.builder_make(alloc)
	strings.write_string(&big_hdr_sb, "GET / HTTP/1.1\r\nHost: 127.0.0.1:8686\r\nX-Pad: ")
	for _ in 0 ..< MAX_HEADER_BYTES + 64 {
		strings.write_byte(&big_hdr_sb, 'A')
	}
	strings.write_string(&big_hdr_sb, "\r\n\r\n")
	_, s_hdr := parse_http_request(transmute([]byte)strings.to_string(big_hdr_sb), alloc)
	testing.expect_value(t, s_hdr, Http_Parse_Status.Headers_Too_Large)

	// 2. Body > 128 KiB rejected
	big_cl := fmt.tprintf("POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:8686\r\nContent-Length: %d\r\n\r\n", MAX_BODY_BYTES + 1)
	_, s_body := parse_http_request(transmute([]byte)big_cl, alloc)
	testing.expect_value(t, s_body, Http_Parse_Status.Payload_Too_Large)

	// 3. Transfer-Encoding rejected
	te_req := "POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:8686\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n"
	_, s_te := parse_http_request(transmute([]byte)te_req, alloc)
	testing.expect_value(t, s_te, Http_Parse_Status.Transfer_Encoding_Rejected)

	// 4. Duplicate Content-Length rejected
	dup_cl := "POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:8686\r\nContent-Length: 2\r\nContent-Length: 2\r\n\r\n{}"
	_, s_dup := parse_http_request(transmute([]byte)dup_cl, alloc)
	testing.expect_value(t, s_dup, Http_Parse_Status.Bad_Request)

	// 4b. Bare-LF header injection, whitespace before colon, and duplicate security headers rejected
	_, s_lf := parse_http_request(transmute([]byte)string("GET / HTTP/1.1\r\nHost: 127.0.0.1:8686\nX-Injected: 1\r\n\r\n"), alloc)
	testing.expect_value(t, s_lf, Http_Parse_Status.Bad_Request)

	_, s_ws := parse_http_request(transmute([]byte)string("POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:8686\r\nContent-Length : 2\r\n\r\n{}"), alloc)
	testing.expect_value(t, s_ws, Http_Parse_Status.Bad_Request)

	_, s_dup_orig := parse_http_request(transmute([]byte)string("POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:8686\r\nOrigin: http://127.0.0.1:8686\r\nOrigin: https://evil.example\r\n\r\n"), alloc)
	testing.expect_value(t, s_dup_orig, Http_Parse_Status.Bad_Request)

	_, s_dup_sfs := parse_http_request(transmute([]byte)string("POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:8686\r\nSec-Fetch-Site: same-origin\r\nSec-Fetch-Site: cross-site\r\n\r\n"), alloc)
	testing.expect_value(t, s_dup_sfs, Http_Parse_Status.Bad_Request)

	_, s_dup_ct := parse_http_request(transmute([]byte)string("POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:8686\r\nContent-Type: application/json\r\nContent-Type: text/plain\r\n\r\n"), alloc)
	testing.expect_value(t, s_dup_ct, Http_Parse_Status.Bad_Request)

	// 5. Loopback Host & Origin validation
	testing.expect(t, is_allowed_loopback_host("127.0.0.1:8686", 8686), "127.0.0.1:port allowed")
	testing.expect(t, is_allowed_loopback_host("localhost:8686", 8686), "localhost:port allowed")
	testing.expect(t, !is_allowed_loopback_host("evil.com:8686", 8686), "external host rejected")
	testing.expect(t, is_allowed_loopback_origin("http://127.0.0.1:8686", 8686), "loopback origin allowed")
	testing.expect(t, !is_allowed_loopback_origin("https://evil.com", 8686), "external origin rejected")

	// 6. Static symlink & path-traversal defense
	tmp_dir, mk_err := os.make_directory_temp("", "catbot-static-sec-*", alloc)
	testing.expect(t, mk_err == nil, "make temp static test dir")
	defer _ = os.remove_all(tmp_dir)

	web_sub, _ := filepath.join({tmp_dir, "web"}, alloc)
	_ = os.make_directory(web_sub)
	ok_file, _ := filepath.join({web_sub, "index.html"}, alloc)
	_ = os.write_entire_file(ok_file, "<h1>ok</h1>")
	secret_file, _ := filepath.join({tmp_dir, "secret.txt"}, alloc)
	_ = os.write_entire_file(secret_file, "TOP_SECRET")

	// Create symlink inside web/ pointing to ../secret.txt
	sym_path, _ := filepath.join({web_sub, "escape.txt"}, alloc)
	c_target := strings.clone_to_cstring(secret_file, context.temp_allocator)
	c_link := strings.clone_to_cstring(sym_path, context.temp_allocator)
	_ = posix.symlink(c_target, c_link)

	data_ok, _, read_ok := read_static_web_file(web_sub, "/", alloc)
	testing.expect(t, read_ok && string(data_ok) == "<h1>ok</h1>", "valid index.html must serve")

	_, _, trav_ok := read_static_web_file(web_sub, "/../secret.txt", alloc)
	testing.expect(t, !trav_ok, "dot-dot traversal must be rejected")

	_, _, sym_ok := read_static_web_file(web_sub, "/escape.txt", alloc)
	testing.expect(t, !sym_ok, "symlink inside web/ must be rejected via lstat/O_NOFOLLOW")

	// 7. Server source whitelist
	repo_root := find_test_repo_root(alloc)
	server_dir, _ := filepath.join({repo_root, "server"}, alloc)
	src_ok_file, ok_src := read_whitelisted_server_source(server_dir, "runner.odin", alloc)
	testing.expect(t, ok_src && len(src_ok_file.content) > 100, "whitelisted runner.odin must read")

	_, bad_src := read_whitelisted_server_source(server_dir, "../Makefile", alloc)
	testing.expect(t, !bad_src, "non-whitelisted traversal path must fail")
}

@(test)
test_all_27_missions_solutions_pass_real_odin :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	arena: virtual.Arena
	testing.expect(t, virtual.arena_init_growing(&arena) == nil, "arena init")
	defer virtual.arena_destroy(&arena)
	alloc := virtual.arena_allocator(&arena)

	repo_root := find_test_repo_root(alloc)
	rt := make_test_runner(repo_root)

	all := get_all_missions()
	testing.expect_value(t, len(all), 27)

	for m in all {
		resp := run_odin_mission(&rt, m, m.solution_code, false, alloc)
		testing.expectf(
			t,
			resp.ok && resp.passed && resp.exit_code == 0 && !resp.timed_out,
			"Mission %s solution must pass (phase=%s exit=%d stderr=%s summary=%s)",
			m.id,
			resp.phase,
			resp.exit_code,
			resp.stderr,
			resp.kenji_summary,
		)
		if m.id == "m6-tubes" || m.id == "m11-arena" {
			testing.expect_value(t, resp.telemetry.leaks, 0)
			testing.expect_value(t, resp.telemetry.leaked_bytes, 0)
			testing.expect_value(t, resp.telemetry.bad_frees, 0)
			testing.expect_value(t, resp.telemetry.temp_leaked_bytes, 0)
		}
		if m.id == "m17-game-testing" {
			testing.expect_value(t, resp.telemetry.wave_leaks, 0)
			testing.expect_value(t, resp.telemetry.leaked_bytes, 0)
			testing.expect(t, resp.telemetry.oom_handled, "M17 solution must handle injected OOM")
			testing.expect_value(t, resp.telemetry.tests_passed, 4)
		}
		if m.act == 4 || m.act == 5 {
			testing.expect_value(t, resp.telemetry.leaks, 0)
			testing.expect_value(t, resp.telemetry.arena_leaks, 0)
		}
	}
}

@(test)
test_bad_example_modified_to_good_passes_open_ended :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	arena: virtual.Arena
	testing.expect(t, virtual.arena_init_growing(&arena) == nil, "arena init")
	defer virtual.arena_destroy(&arena)
	alloc := virtual.arena_allocator(&arena)

	repo_root := find_test_repo_root(alloc)
	rt := make_test_runner(repo_root)

	// 1. M1: Go `func main()` fails -> repaired with custom fmt.printfln passes!
	m1, _ := find_mission("m1-wake")
	bad_m1 := run_odin_mission(&rt, m1, m1.dares[0].code, false, alloc)
	testing.expect(t, bad_m1.ok && !bad_m1.passed && bad_m1.phase == "compile", "Go func main() must fail compile")
	testing.expect(t, len(bad_m1.diagnostics) > 0, "Go func main() must emit structured diagnostic")

	custom_m1_code := `package main
import "core:fmt"
main :: proc() {
	name := "Kenji"
	fmt.printfln("Good morning, %s!", name)
}
`
	good_m1 := run_odin_mission(&rt, m1, custom_m1_code, false, alloc)
	testing.expect(t, good_m1.ok && good_m1.passed, "Custom valid Odin M1 greeting must pass")
	testing.expect(t, strings.contains(good_m1.stdout, "Good morning, Kenji!"), "Real stdout must be captured")

	// 2. M4: Photocopy trap repaired with renamed parameter & arithmetic passes!
	m4, _ := find_mission("m4-wire")
	bad_m4 := run_odin_mission(&rt, m4, m4.starter_code, false, alloc)
	testing.expect(t, bad_m4.ok && !bad_m4.passed, "M4 photocopy starter must not pass")
	testing.expect(t, has_reaction(bad_m4.reactions, "photocopy_trap"), "M4 starter must trigger photocopy_trap")

	alt_ptr_m4 := `package main
import "core:fmt"
heal :: proc(pet: ^Cat) {
	pet.hp += 2
}
main :: proc() {
	heal(&cat)
	fmt.println("patched!")
}
`
	good_m4 := run_odin_mission(&rt, m4, alt_ptr_m4, false, alloc)
	testing.expect(t, good_m4.ok && good_m4.passed, "Renamed pointer fix must pass M4")
	testing.expect(t, has_reaction(good_m4.reactions, "brass_wire_heal"), "Pointer fix must emit brass_wire_heal")

	// 3. M4 creative return-by-value fix ALSO passes with tailored praise!
	ret_val_m4 := `package main
heal :: proc(c: Cat) -> Cat {
	out := c
	out.hp = out.max_hp
	return out
}
main :: proc() {
	cat = heal(cat)
}
`
	creative_m4 := run_odin_mission(&rt, m4, ret_val_m4, false, alloc)
	testing.expect(t, creative_m4.ok && creative_m4.passed, "Creative return-by-value M4 fix must pass")
	testing.expect(t, has_reaction(creative_m4.reactions, "creative_return_copy"), "Return-by-value fix should emit creative_return_copy")

	// 4. M8 compile-time expression constant (zero regex!)
	m8, _ := find_mission("m8-physics")
	expr_m8 := `package main
import rl "vendor:raylib"
JUMP_VEL :: f32(-220 * 2)
GRAVITY  :: f32(490 * 2)
step_jump :: proc(y, vy: ^f32, raw_dt: f32, jump_pressed: bool) {
	dt := min(raw_dt, 0.05)
	if jump_pressed || rl.IsKeyPressed(.SPACE) { vy^ = JUMP_VEL }
	vy^ += GRAVITY * dt
	y^ += vy^ * dt
}
`
	expr_resp := run_odin_mission(&rt, m8, expr_m8, false, alloc)
	testing.expect(t, expr_resp.ok && expr_resp.passed, "Constant expression M8 must pass")
	testing.expect_value(t, expr_resp.telemetry.jump_vel, -440.0)
}

@(test)
test_extreme_reactions_timeout_and_truncation :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	arena: virtual.Arena
	testing.expect(t, virtual.arena_init_growing(&arena) == nil, "arena init")
	defer virtual.arena_destroy(&arena)
	alloc := virtual.arena_allocator(&arena)

	repo_root := find_test_repo_root(alloc)
	rt := make_test_runner(repo_root)

	// M2 negative fuel -> cubby_frost, huge fuel -> cubby_overflow
	m2, _ := find_mission("m2-cubbies")
	r_frost := run_odin_mission(&rt, m2, m2.dares[1].code, false, alloc)
	testing.expect(t, !r_frost.passed && has_reaction(r_frost.reactions, "cubby_frost"), "M2 negative fuel -> cubby_frost")

	r_over := run_odin_mission(&rt, m2, m2.dares[2].code, false, alloc)
	testing.expect(t, r_over.passed && has_reaction(r_over.reactions, "cubby_overflow"), "M2 huge fuel -> cubby_overflow")

	// M3 infinite loop -> timed_out + steam_governor cleanly reaped!
	m3, _ := find_mission("m3-conveyor")
	r_inf := run_odin_mission(&rt, m3, m3.dares[0].code, false, alloc)
	testing.expect(t, r_inf.timed_out && !r_inf.passed, "M3 infinite loop must time out cleanly")
	testing.expect(t, has_reaction(r_inf.reactions, "steam_governor"), "M3 timeout -> steam_governor")

	// M4 hp = 99 -> supercharged_cat; hp = 0 -> dizzy_snooze
	m4, _ := find_mission("m4-wire")
	r_super := run_odin_mission(&rt, m4, m4.dares[1].code, false, alloc)
	testing.expect(t, r_super.passed && has_reaction(r_super.reactions, "supercharged_cat"), "M4 hp=99 -> supercharged_cat")

	r_snooze := run_odin_mission(&rt, m4, m4.dares[2].code, false, alloc)
	testing.expect(t, !r_snooze.passed && has_reaction(r_snooze.reactions, "dizzy_snooze"), "M4 hp=0 -> dizzy_snooze")

	// M5 starter -> ghost_coins
	m5, _ := find_mission("m5-slices")
	r_ghost := run_odin_mission(&rt, m5, m5.starter_code, false, alloc)
	testing.expect(t, !r_ghost.passed && has_reaction(r_ghost.reactions, "ghost_coins"), "M5 starter -> ghost_coins")

	// M6 starter -> exact leaked bytes > 0 & leak_tubes
	m6, _ := find_mission("m6-tubes")
	r_leak6 := run_odin_mission(&rt, m6, m6.starter_code, false, alloc)
	testing.expect(t, !r_leak6.passed && r_leak6.telemetry.leaks > 0 && r_leak6.telemetry.leaked_bytes > 0, "M6 starter must report exact leaks")
	testing.expect(t, has_reaction(r_leak6.reactions, "leak_tubes"), "M6 starter -> leak_tubes")

	// M8 extremes: -1500 lamp_bonk, +300 desk_squash, 0 zero_g, 3000 lead_brick
	m8, _ := find_mission("m8-physics")
	r_bonk := run_odin_mission(&rt, m8, m8.dares[0].code, false, alloc)
	testing.expect(t, !r_bonk.passed && has_reaction(r_bonk.reactions, "lamp_bonk"), "M8 JUMP_VEL=-1500 -> lamp_bonk")

	r_squash := run_odin_mission(&rt, m8, m8.dares[1].code, false, alloc)
	testing.expect(t, !r_squash.passed && has_reaction(r_squash.reactions, "desk_squash"), "M8 JUMP_VEL=300 -> desk_squash")

	r_zerog := run_odin_mission(&rt, m8, m8.dares[2].code, false, alloc)
	testing.expect(t, !r_zerog.passed && has_reaction(r_zerog.reactions, "zero_g"), "M8 GRAVITY=0 -> zero_g")

	r_lead := run_odin_mission(&rt, m8, m8.dares[3].code, false, alloc)
	testing.expect(t, !r_lead.passed && has_reaction(r_lead.reactions, "lead_brick"), "M8 GRAVITY=3000 -> lead_brick")

	// M11 starter -> dual Tracking_Allocator detects heap + temp leaked bytes!
	m11, _ := find_mission("m11-arena")
	r_leak11 := run_odin_mission(&rt, m11, m11.starter_code, false, alloc)
	testing.expect(t, !r_leak11.passed && r_leak11.telemetry.leaked_bytes > 0 && r_leak11.telemetry.temp_leaked_bytes > 0, "M11 starter must report heap + temp leaks")
	testing.expect(t, has_reaction(r_leak11.reactions, "leak_tubes"), "M11 starter -> leak_tubes")

	// M12 starter -> aba_hijack
	m12, _ := find_mission("m12-finale")
	r_aba := run_odin_mission(&rt, m12, m12.starter_code, false, alloc)
	testing.expect(t, !r_aba.passed && has_reaction(r_aba.reactions, "aba_hijack"), "M12 starter -> aba_hijack")

	// Act III extreme dares (M13-M17)
	m13, _ := find_mission("m13-pathfinding")
	r_m13_block := run_odin_mission(&rt, m13, m13.dares[0].code, false, alloc)
	testing.expect(t, !r_m13_block.passed && has_reaction(r_m13_block.reactions, "path_blocked"), "M13 starter -> path_blocked")
	r_m13_tp := run_odin_mission(&rt, m13, m13.dares[1].code, false, alloc)
	testing.expect(t, !r_m13_tp.passed && has_reaction(r_m13_tp.reactions, "turbo_path"), "M13 diagonal dare -> turbo_path")

	m14, _ := find_mission("m14-aseprite-towers")
	r_m14_hyper := run_odin_mission(&rt, m14, m14.dares[0].code, false, alloc)
	testing.expect(t, !r_m14_hyper.passed && has_reaction(r_m14_hyper.reactions, "hyper_anim"), "M14 2ms dare -> hyper_anim")
	r_m14_sniper := run_odin_mission(&rt, m14, m14.dares[1].code, false, alloc)
	testing.expect(t, !r_m14_sniper.passed && has_reaction(r_m14_sniper.reactions, "sniper_globe"), "M14 9999px dare -> sniper_globe")

	m15, _ := find_mission("m15-projectiles-handles")
	r_m15_aba := run_odin_mission(&rt, m15, m15.dares[0].code, false, alloc)
	testing.expect(t, !r_m15_aba.passed && has_reaction(r_m15_aba.reactions, "aba_missile_hijack"), "M15 starter -> aba_missile_hijack")
	r_m15_nuke := run_odin_mission(&rt, m15, m15.dares[1].code, false, alloc)
	testing.expect(t, !r_m15_nuke.passed && has_reaction(r_m15_nuke.reactions, "nuke_bench"), "M15 280px splash -> nuke_bench")

	m16, _ := find_mission("m16-economy-upgrades")
	r_m16_gold := run_odin_mission(&rt, m16, m16.dares[0].code, false, alloc)
	testing.expect(t, !r_m16_gold.passed && has_reaction(r_m16_gold.reactions, "infinite_gold_glitch"), "M16 -500g -> infinite_gold_glitch")
	r_m16_spd := run_odin_mission(&rt, m16, m16.dares[1].code, false, alloc)
	testing.expect(t, !r_m16_spd.passed && has_reaction(r_m16_spd.reactions, "ludicrous_speed"), "M16 10x -> ludicrous_speed")

	m17, _ := find_mission("m17-game-testing")
	r_m17_leak := run_odin_mission(&rt, m17, m17.dares[0].code, false, alloc)
	testing.expect(t, !r_m17_leak.passed && has_reaction(r_m17_leak.reactions, "leak_alarm"), "M17 starter -> leak_alarm")
	r_m17_oom := run_odin_mission(&rt, m17, m17.dares[1].code, false, alloc)
	testing.expect(t, !r_m17_oom.passed && has_reaction(r_m17_oom.reactions, "oom_crash"), "M17 ignore OOM -> oom_crash")

	// Act IV extreme dares (M18-M22)
	m18, _ := find_mission("m18-threads-mutex")
	r_m18_race := run_odin_mission(&rt, m18, m18.dares[0].code, false, alloc)
	testing.expect(t, !r_m18_race.passed && has_reaction(r_m18_race.reactions, "data_race_corrupt"), "M18 unsynced -> data_race_corrupt")
	r_m18_join := run_odin_mission(&rt, m18, m18.dares[1].code, false, alloc)
	testing.expect(t, !r_m18_join.passed && has_reaction(r_m18_join.reactions, "forgotten_join"), "M18 early read -> forgotten_join")

	m19, _ := find_mission("m19-channels")
	r_m19_stall := run_odin_mission(&rt, m19, m19.dares[0].code, false, alloc)
	testing.expect(t, !r_m19_stall.passed && !r_m19_stall.timed_out && has_reaction(r_m19_stall.reactions, "tube_stall"), "M19 unclosed chan -> tube_stall")
	r_m19_tiny := run_odin_mission(&rt, m19, m19.dares[1].code, false, alloc)
	testing.expect(t, r_m19_tiny.passed && has_reaction(r_m19_tiny.reactions, "tiny_buffer_burst"), "M19 cap=1 32 parcels -> tiny_buffer_burst")

	m20, _ := find_mission("m20-worker-pool")
	r_m20_zero := run_odin_mission(&rt, m20, m20.dares[0].code, false, alloc)
	testing.expect(t, !r_m20_zero.passed && has_reaction(r_m20_zero.reactions, "pool_zero_stall"), "M20 workers=0 -> pool_zero_stall")
	r_m20_over := run_odin_mission(&rt, m20, m20.dares[1].code, false, alloc)
	testing.expect(t, r_m20_over.passed && has_reaction(r_m20_over.reactions, "pool_overdrive"), "M20 workers=64 -> pool_overdrive")

	m21, _ := find_mission("m21-atomics-shutdown")
	r_m21_cas := run_odin_mission(&rt, m21, m21.dares[0].code, false, alloc)
	testing.expect(t, !r_m21_cas.passed && has_reaction(r_m21_cas.reactions, "cas_starvation_storm"), "M21 naive max -> cas_starvation_storm")
	r_m21_kill := run_odin_mission(&rt, m21, m21.dares[1].code, false, alloc)
	testing.expect(t, !r_m21_kill.passed && has_reaction(r_m21_kill.reactions, "hard_kill_leak"), "M21 ignore shutdown -> hard_kill_leak")

	m22, _ := find_mission("m22-deadlock-backpressure")
	r_m22_dead := run_odin_mission(&rt, m22, m22.dares[0].code, false, alloc)
	testing.expect(t, !r_m22_dead.passed && !r_m22_dead.timed_out && has_reaction(r_m22_dead.reactions, "deadlock_freeze"), "M22 AB/BA -> deadlock_freeze")
	r_m22_bp := run_odin_mission(&rt, m22, m22.dares[1].code, false, alloc)
	testing.expect(t, r_m22_bp.passed && has_reaction(r_m22_bp.reactions, "queue_backpressure"), "M22 flood 32 -> queue_backpressure")

	// Act V extreme dares (M23-M27)
	m23, _ := find_mission("m23-http-framing")
	r_m23_smug := run_odin_mission(&rt, m23, m23.dares[0].code, false, alloc)
	testing.expect(t, !r_m23_smug.passed && has_reaction(r_m23_smug.reactions, "smuggling_alert"), "M23 CL+TE -> smuggling_alert")
	r_m23_big := run_odin_mission(&rt, m23, m23.dares[1].code, false, alloc)
	testing.expect(t, !r_m23_big.passed && has_reaction(r_m23_big.reactions, "payload_overflow"), "M23 256 KiB -> payload_overflow")

	m24, _ := find_mission("m24-router-arena")
	r_m24_leak := run_odin_mission(&rt, m24, m24.dares[0].code, false, alloc)
	testing.expect(t, !r_m24_leak.passed && has_reaction(r_m24_leak.reactions, "arena_leak_flood"), "M24 drop defer -> arena_leak_flood")
	r_m24_csrf := run_odin_mission(&rt, m24, m24.dares[1].code, false, alloc)
	testing.expect(t, !r_m24_csrf.passed && has_reaction(r_m24_csrf.reactions, "csrf_blocked"), "M24 cross-site -> csrf_blocked")

	m25, _ := find_mission("m25-json-contracts")
	r_m25_bad := run_odin_mission(&rt, m25, m25.dares[0].code, false, alloc)
	testing.expect(t, !r_m25_bad.passed && has_reaction(r_m25_bad.reactions, "malformed_json_jam"), "M25 broken JSON -> malformed_json_jam")
	r_m25_422 := run_odin_mission(&rt, m25, m25.dares[1].code, false, alloc)
	testing.expect(t, !r_m25_422.passed && has_reaction(r_m25_422.reactions, "cheat_score_422"), "M25 cheat score -> cheat_score_422")

	m26, _ := find_mission("m26-auth-ratelimit")
	r_m26_key := run_odin_mission(&rt, m26, m26.dares[0].code, false, alloc)
	testing.expect(t, !r_m26_key.passed && has_reaction(r_m26_key.reactions, "timing_leak_warn"), "M26 forged key -> timing_leak_warn")
	r_m26_rl := run_odin_mission(&rt, m26, m26.dares[1].code, false, alloc)
	testing.expect(t, r_m26_rl.passed && has_reaction(r_m26_rl.reactions, "rate_limit_burst"), "M26 burst 12 -> rate_limit_burst")

	m27, _ := find_mission("m27-prod-ops")
	r_m27_502 := run_odin_mission(&rt, m27, m27.dares[0].code, false, alloc)
	testing.expect(t, !r_m27_502.passed && has_reaction(r_m27_502.reactions, "drain_502_hazard"), "M27 readyz 200 on drain -> drain_502_hazard")
	r_m27_flat := run_odin_mission(&rt, m27, m27.dares[1].code, false, alloc)
	testing.expect(t, !r_m27_flat.passed && has_reaction(r_m27_flat.reactions, "metrics_flatline"), "M27 skip counter -> metrics_flatline")

	// >64 KiB stdout spam drains without pipe deadlock and marks truncated=true
	m1, _ := find_mission("m1-wake")
	spam_m1 := `package main
import "core:fmt"
main :: proc() {
	for _ in 0 ..< 4000 {
		fmt.println("0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")
	}
}
`
	r_spam := run_odin_mission(&rt, m1, spam_m1, false, alloc)
	testing.expect(t, r_spam.ok && !r_spam.timed_out && r_spam.truncated, ">64 KiB stdout must drain cleanly with truncated=true")
}

@(test)
test_raylib_dry_run_build :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	arena: virtual.Arena
	testing.expect(t, virtual.arena_init_growing(&arena) == nil, "arena init")
	defer virtual.arena_destroy(&arena)
	alloc := virtual.arena_allocator(&arena)

	repo_root := find_test_repo_root(alloc)
	rt := make_test_runner(repo_root)

	// Reject NaN/Inf safely
	nan_resp := build_or_launch_raylib(&rt, Launch_Raylib_Request{
		mission_id = "m8-physics",
		jump_vel   = math.nan_f32(),
		gravity    = 980,
	}, true, alloc)
	testing.expect(t, !nan_resp.ok, "NaN jumpVel must be rejected")

	// Valid clamped constants compile cleanly in temp dir without mutating starter-project/
	ok_resp := build_or_launch_raylib(&rt, Launch_Raylib_Request{
		mission_id = "m8-physics",
		jump_vel   = -520,
		gravity    = 820,
	}, true, alloc)
	testing.expectf(t, ok_resp.ok && ok_resp.dry_run, "dry_run Raylib build must pass (msg=%s)", ok_resp.message)
	testing.expect_value(t, ok_resp.jump_vel, f32(-520))
	testing.expect_value(t, ok_resp.gravity, f32(820))
}

@(test)
test_tower_defense_dry_run_build :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	arena: virtual.Arena
	testing.expect(t, virtual.arena_init_growing(&arena) == nil, "arena init")
	defer virtual.arena_destroy(&arena)
	alloc := virtual.arena_allocator(&arena)

	repo_root := find_test_repo_root(alloc)
	rt := make_test_runner(repo_root)

	nan_resp := build_or_launch_tower_defense(&rt, Launch_TD_Request{
		mission_id  = "m16-economy-upgrades",
		start_gold  = 120,
		wave_speed  = math.nan_f32(),
		tower_range = 140.0,
	}, true, alloc)
	testing.expect(t, !nan_resp.ok, "NaN waveSpeed must be rejected")

	inf_resp := build_or_launch_tower_defense(&rt, Launch_TD_Request{
		mission_id  = "m16-economy-upgrades",
		start_gold  = 120,
		wave_speed  = 1.0,
		tower_range = math.inf_f32(1),
	}, true, alloc)
	testing.expect(t, !inf_resp.ok, "Inf towerRange must be rejected")

	ok_resp := build_or_launch_tower_defense(&rt, Launch_TD_Request{
		mission_id  = "m16-economy-upgrades",
		start_gold  = 5000,
		wave_speed  = 2.0,
		tower_range = 180.0,
	}, true, alloc)
	testing.expectf(t, ok_resp.ok && ok_resp.dry_run, "dry_run TD build must pass (msg=%s)", ok_resp.message)
	testing.expect_value(t, ok_resp.start_gold, 2000)
	testing.expect_value(t, ok_resp.wave_speed, f32(2.0))
	testing.expect_value(t, ok_resp.tower_range, f32(180.0))
}

@(test)
test_live_http_server_roundtrip_and_zero_leaks :: proc(t: ^testing.T) {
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
	scratch_alloc := virtual.arena_allocator(&arena)

	repo_root := find_test_repo_root(scratch_alloc)
	odin_bin := find_test_odin_bin(scratch_alloc)
	state, ok_start := start_server(0, odin_bin, repo_root, context.allocator)
	testing.expect(t, ok_start && state != nil && state.port > 0, "ephemeral loopback server must start")
	defer stop_server(state)

	p := state.port

	// 1. GET /
	r_root, ok1 := send_raw_http(p, fmt.tprintf("GET / HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch_alloc)
	testing.expect(t, ok1 && strings.has_prefix(r_root, "HTTP/1.1 200 OK"), "GET / must return 200")
	testing.expect(t, strings.contains(r_root, "Connection: close"), "must always send Connection: close")

	// 2. GET /api/health
	r_health, ok2 := send_raw_http(p, fmt.tprintf("GET /api/health HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch_alloc)
	testing.expect(t, ok2 && strings.has_prefix(r_health, "HTTP/1.1 200 OK") && strings.contains(r_health, `"ok":true`), "GET /api/health must return ok:true")

	// 3. GET /api/missions (Acts I-V: 27 missions + 5-Act Blueprints)
	r_missions, ok3 := send_raw_http(p, fmt.tprintf("GET /api/missions HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch_alloc)
	testing.expect(t, ok3 && strings.has_prefix(r_missions, "HTTP/1.1 200 OK") && strings.contains(r_missions, `"m18-threads-mutex"`) && strings.contains(r_missions, `"m27-prod-ops"`) && strings.contains(r_missions, `"blueprints"`), "GET /api/missions must return M1-M27 and blueprints")

	// 3b. POST /api/launch-tower-defense?dryRun=1 & cross-site rejection
	td_body := `{"missionId":"m16-economy-upgrades","startGold":160,"waveSpeed":1.5,"towerRange":160}`
	td_req := fmt.tprintf(
		"POST /api/launch-tower-defense?dryRun=1 HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nOrigin: http://127.0.0.1:%d\r\nContent-Type: application/json\r\nSec-Fetch-Site: same-origin\r\nContent-Length: %d\r\n\r\n%s",
		p, p, len(td_body), td_body,
	)
	r_td, ok_td := send_raw_http(p, td_req, scratch_alloc)
	testing.expect(t, ok_td && strings.has_prefix(r_td, "HTTP/1.1 200 OK") && strings.contains(r_td, `"dryRun":true`), "POST /api/launch-tower-defense?dryRun=1 must succeed")

	td_xsite := fmt.tprintf(
		"POST /api/launch-tower-defense?dryRun=1 HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nContent-Type: application/json\r\nSec-Fetch-Site: cross-site\r\nContent-Length: %d\r\n\r\n%s",
		p, len(td_body), td_body,
	)
	r_td_xsite, _ := send_raw_http(p, td_xsite, scratch_alloc)
	testing.expect(t, strings.has_prefix(r_td_xsite, "HTTP/1.1 403 Forbidden"), "cross-site POST /api/launch-tower-defense -> 403")

	// 4. GET /api/server-source whitelist
	r_src, ok4 := send_raw_http(p, fmt.tprintf("GET /api/server-source?file=runner.odin HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch_alloc)
	testing.expect(t, ok4 && strings.has_prefix(r_src, "HTTP/1.1 200 OK") && strings.contains(r_src, "run_command_with_timeout"), "GET /api/server-source?file=runner.odin must return source")

	r_bad_src, ok5 := send_raw_http(p, fmt.tprintf("GET /api/server-source?file=../Makefile HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch_alloc)
	testing.expect(t, ok5 && strings.has_prefix(r_bad_src, "HTTP/1.1 404 Not Found"), "traversal on server-source must return 404")

	// 5. POST /_ga-runner/odin & alias POST /api/run
	body_bytes, _ := json.marshal(Run_Request{
		mission_id = "m1-wake",
		code       = "package main\nimport \"core:fmt\"\nmain :: proc() { fmt.println(\"Hello from HTTP!\") }\n",
	}, {}, scratch_alloc)
	body_str := string(body_bytes)

	post_req := fmt.tprintf(
		"POST /_ga-runner/odin HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nOrigin: http://127.0.0.1:%d\r\nContent-Type: application/json\r\nSec-Fetch-Site: same-origin\r\nContent-Length: %d\r\n\r\n%s",
		p, p, len(body_str), body_str,
	)
	r_run, ok6 := send_raw_http(p, post_req, scratch_alloc)
	testing.expect(t, ok6 && strings.has_prefix(r_run, "HTTP/1.1 200 OK") && strings.contains(r_run, `"passed":true`), "POST /_ga-runner/odin must run real Odin and pass")

	alias_req := fmt.tprintf(
		"POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nContent-Type: application/json\r\nContent-Length: %d\r\n\r\n%s",
		p, len(body_str), body_str,
	)
	r_alias, ok7 := send_raw_http(p, alias_req, scratch_alloc)
	testing.expect(t, ok7 && strings.has_prefix(r_alias, "HTTP/1.1 200 OK") && strings.contains(r_alias, `"passed":true`), "POST /api/run alias must work")

	// 6. Security rejections over real HTTP
	r_bad_host, _ := send_raw_http(p, "GET /api/health HTTP/1.1\r\nHost: evil.com:8686\r\n\r\n", scratch_alloc)
	testing.expect(t, strings.has_prefix(r_bad_host, "HTTP/1.1 400 Bad Request"), "non-loopback Host -> 400")

	r_xsite, _ := send_raw_http(p, fmt.tprintf(
		"POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nContent-Type: application/json\r\nSec-Fetch-Site: cross-site\r\nContent-Length: 2\r\n\r\n{}",
		p,
	), scratch_alloc)
	testing.expect(t, strings.has_prefix(r_xsite, "HTTP/1.1 403 Forbidden"), "Sec-Fetch-Site: cross-site -> 403")

	r_bad_origin, _ := send_raw_http(p, fmt.tprintf(
		"POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nOrigin: https://evil.com\r\nContent-Type: application/json\r\nContent-Length: 2\r\n\r\n{}",
		p,
	), scratch_alloc)
	testing.expect(t, strings.has_prefix(r_bad_origin, "HTTP/1.1 403 Forbidden"), "cross-origin POST -> 403")

	r_bad_ct, _ := send_raw_http(p, fmt.tprintf(
		"POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nContent-Type: text/plain\r\nContent-Length: 2\r\n\r\n{}",
		p,
	), scratch_alloc)
	testing.expect(t, strings.has_prefix(r_bad_ct, "HTTP/1.1 415 Unsupported Media Type"), "non-JSON POST -> 415")

	r_te, _ := send_raw_http(p, fmt.tprintf(
		"POST /api/run HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nTransfer-Encoding: chunked\r\nContent-Type: application/json\r\n\r\n0\r\n\r\n",
		p,
	), scratch_alloc)
	testing.expect(t, strings.has_prefix(r_te, "HTTP/1.1 400 Bad Request"), "Transfer-Encoding -> 400")

	r_trav, _ := send_raw_http(p, fmt.tprintf("GET /../server/main.odin HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n", p), scratch_alloc)
	testing.expect(t, strings.has_prefix(r_trav, "HTTP/1.1 404 Not Found"), "static traversal -> 404")
}

@(test)
test_check_mode_rewrite_raylib_and_act5_line_numbers :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	arena: virtual.Arena
	testing.expect(t, virtual.arena_init_growing(&arena) == nil, "arena init")
	defer virtual.arena_destroy(&arena)
	alloc := virtual.arena_allocator(&arena)

	repo_root := find_test_repo_root(alloc)
	rt := make_test_runner(repo_root)

	m4, ok_m4 := find_mission("m4-wire")
	testing.expect(t, ok_m4, "m4-wire must exist")
	chk_starter := run_odin_mission(&rt, m4, m4.starter_code, true, alloc)
	testing.expect(t, chk_starter.ok, "check_only on valid starter must return ok=true")
	testing.expect_value(t, chk_starter.phase, "check")
	testing.expect(t, !chk_starter.passed, "check_only must never mark mission passed")
	testing.expect_value(t, chk_starter.exit_code, 0)

	chk_solution := run_odin_mission(&rt, m4, m4.solution_code, true, alloc)
	testing.expect(t, chk_solution.ok && chk_solution.phase == "check" && !chk_solution.passed, "check_only on solution must also return phase=check and passed=false")

	m16, ok_m16 := find_mission("m16-economy-upgrades")
	testing.expect(t, ok_m16, "m16-economy-upgrades must exist")
	r_m16 := run_odin_mission(&rt, m16, m16.solution_code, false, alloc)
	testing.expect(t, r_m16.ok && r_m16.passed && r_m16.telemetry.start_gold == 120, "M16 must emit startGold telemetry")

	rw_tab := rewrite_raylib_import_for_sandbox("package main\nimport\trl\t`vendor:raylib`\n", alloc)
	testing.expect(t, strings.contains(rw_tab, `import	rl	"./mock_rl"`), "tab + backtick raylib import must rewrite")

	rw_semi := rewrite_raylib_import_for_sandbox("package main; import rl \"vendor:raylib\"\n", alloc)
	testing.expect(t, strings.contains(rw_semi, `package main; import rl "./mock_rl"`), "semicolon raylib import must rewrite")

	rw_block := rewrite_raylib_import_for_sandbox("/* header */ import rl `vendor:raylib` // keep comment \"vendor:raylib\"\n", alloc)
	testing.expect(t, strings.contains(rw_block, `/* header */ import rl "./mock_rl" // keep comment "vendor:raylib"`), "block-comment-prefixed import must rewrite without touching trailing comment")

	rw_line_comment := rewrite_raylib_import_for_sandbox("// import rl \"vendor:raylib\"\n", alloc)
	testing.expect_value(t, rw_line_comment, "// import rl \"vendor:raylib\"\n")

	for m in get_all_missions() {
		starter_lines := strings.split_lines(m.starter_code, alloc)
		prev_line_num := 0
		for ml in m.lines {
			testing.expectf(
				t,
				ml.line_num > prev_line_num,
				"mission %s line_num %d must be strictly increasing (prev=%d)",
				m.id,
				ml.line_num,
				prev_line_num,
			)
			prev_line_num = ml.line_num
			testing.expectf(
				t,
				ml.line_num >= 1 && ml.line_num <= len(starter_lines),
				"mission %s line_num %d out of range (len=%d)",
				m.id,
				ml.line_num,
				len(starter_lines),
			)
			if ml.line_num >= 1 && ml.line_num <= len(starter_lines) {
				testing.expectf(
					t,
					starter_lines[ml.line_num - 1] == ml.text,
					"mission %s line %d mismatch: got %q, want %q",
					m.id,
					ml.line_num,
					starter_lines[ml.line_num - 1],
					ml.text,
				)
			}
		}
	}
}

@(private = "file")
count_backtick_spans :: proc(s: string) -> int {
	count := 0
	in_span := false
	for i := 0; i < len(s); i += 1 {
		if s[i] == '`' {
			if in_span {
				count += 1
				in_span = false
			} else {
				in_span = true
			}
		}
	}
	return count
}

@(private = "file")
braces_are_balanced :: proc(src: string) -> bool {
	depth := 0
	rest := src
	for line in strings.split_lines_iterator(&rest) {
		in_dq := false
		in_bq := false
		in_sq := false
		i := 0
		for i < len(line) {
			ch := line[i]
			if in_dq {
				if ch == '\\' && i + 1 < len(line) {
					i += 2
					continue
				}
				if ch == '"' {
					in_dq = false
				}
				i += 1
				continue
			}
			if in_bq {
				if ch == '`' {
					in_bq = false
				}
				i += 1
				continue
			}
			if in_sq {
				if ch == '\\' && i + 1 < len(line) {
					i += 2
					continue
				}
				if ch == '\'' {
					in_sq = false
				}
				i += 1
				continue
			}
			if ch == '"' {
				in_dq = true
			} else if ch == '`' {
				in_bq = true
			} else if ch == '\'' {
				in_sq = true
			} else if ch == '/' && i + 1 < len(line) && line[i + 1] == '/' {
				break
			} else if ch == '{' {
				depth += 1
			} else if ch == '}' {
				depth -= 1
				if depth < 0 {
					return false
				}
			}
			i += 1
		}
	}
	return depth == 0
}

@(test)
test_provided_types_harness_entry_and_pedagogy :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, context.allocator)
	tracked := mem.tracking_allocator(&track)
	defer {
		testing.expect_value(t, len(track.allocation_map), 0)
		testing.expect_value(t, len(track.bad_free_array), 0)
		mem.tracking_allocator_destroy(&track)
	}

	payload := build_missions_payload(tracked)
	defer {
		for m in payload.missions {
			delete(m.harness_entry, tracked)
		}
		delete(payload.missions, tracked)
		delete(payload.beats, tracked)
	}

	testing.expect_value(t, len(payload.missions), 27)

	has_bench_state := proc(num: int) -> bool {
		switch num {
		case 4, 5, 6, 10, 12, 13, 14, 15, 16, 18, 19, 20, 21, 22, 24, 25, 26, 27:
			return true
		}
		return false
	}

	provided_count := 0
	harness_count := 0
	for m in payload.missions {
		if has_bench_state(m.number) {
			testing.expectf(t, len(m.provided_types) > 0, "M%d (%s) must expose non-empty provided_types", m.number, m.id)
			provided_count += 1
		} else {
			testing.expectf(t, len(m.provided_types) == 0, "M%d (%s) should not expose provided_types", m.number, m.id)
		}

		if m.harness_mode == .Tracking_Harness {
			harness_count += 1
			testing.expectf(t, len(m.harness_entry) > 0, "M%d (%s) must expose non-empty harness_entry", m.number, m.id)
			testing.expectf(t, strings.contains(m.harness_entry, "main :: proc()"), "M%d harness_entry must contain main :: proc()", m.number)
			testing.expectf(t, !strings.contains(m.harness_entry, "__NONCE__"), "M%d harness_entry must not leak __NONCE__", m.number)
			testing.expectf(t, !strings.contains(m.harness_entry, "@@CATBOT_EVENT"), "M%d harness_entry must not leak @@CATBOT_EVENT", m.number)
			testing.expectf(t, !strings.contains(m.harness_entry, "Bench_M"), "M%d harness_entry must not leak Bench_M", m.number)
			testing.expectf(t, !strings.contains(m.harness_entry, "./mock_rl"), "M%d harness_entry must rewrite ./mock_rl", m.number)
			testing.expectf(t, !strings.contains(m.harness_entry, "mock_state"), "M%d harness_entry must not leak mock_state", m.number)
			testing.expectf(t, braces_are_balanced(m.harness_entry), "M%d harness_entry must have balanced braces", m.number)
			testing.expectf(t, len(m.harness_note) > 0, "M%d (%s) must expose harness_note", m.number, m.id)
		} else {
			testing.expectf(t, len(m.harness_entry) == 0, "M%d (%s) should have empty harness_entry", m.number, m.id)
		}

		if m.number == 7 {
			testing.expect(t, len(m.provided_types) == 0, "M7 must have empty provided_types")
			testing.expect(t, len(m.harness_entry) == 0, "M7 must have empty harness_entry")
			testing.expect(t, len(m.harness_note) == 0, "M7 must have empty harness_note")
		}
		if m.number == 1 {
			testing.expect(t, len(m.harness_note) == 0, "M1 must have empty harness_note")
		}
		if m.number == 4 {
			testing.expect(t, len(m.harness_note) > 0, "M4 must have non-empty harness_note")
		}

		if m.number == 14 {
			testing.expect(t, strings.contains(m.harness_entry, `import "core:encoding/json"`), "M14 harness_entry must keep json import for json.unmarshal")
			testing.expect(t, !strings.contains(m.harness_entry, `import "core:fmt"`), "M14 harness_entry must strip unused fmt import")
			testing.expect(t, strings.contains(m.harness_entry, `import rl "vendor:raylib"`), "M14 harness_entry must rewrite raylib import")
		}
		if m.number == 23 || m.number == 27 {
			testing.expect(t, strings.contains(m.harness_entry, `import "core:fmt"`), "M23/M27 harness_entry must keep fmt import for fmt.tprintf")
			testing.expect(t, !strings.contains(m.harness_entry, `import "core:encoding/json"`), "M23/M27 harness_entry must strip unused json import")
		}
		if m.number == 6 || m.number == 11 {
			testing.expect(t, !strings.contains(m.harness_entry, `import "core:encoding/json"`), "M6/M11 harness_entry must strip unused json import even when comment mentions json.marshal")
		}
		if m.number == 19 {
			testing.expect(t, strings.contains(m.harness_entry, "run_pipe_watched"), "M19 harness_entry must keep helper proc run_pipe_watched")
			testing.expect(t, strings.contains(m.harness_entry, "os.exit(0)"), "M19 harness_entry must keep os.exit(0)")
		}
		if m.number == 22 {
			testing.expect(t, strings.contains(m.harness_entry, "transfer_worker"), "M22 harness_entry must keep transfer_worker")
			testing.expect(t, strings.contains(m.harness_entry, "flood_worker"), "M22 harness_entry must keep flood_worker")
			testing.expect(t, strings.contains(m.harness_entry, "os.exit(0)"), "M22 harness_entry must keep os.exit(0)")
		}
		if m.number == 27 {
			testing.expect(t, strings.contains(m.harness_entry, "mini_server_proc"), "M27 harness_entry must keep mini_server_proc")
		}
	}
	testing.expect_value(t, provided_count, 18)
	testing.expect_value(t, harness_count, 24)

	// M2 pedagogy checks
	m2 := payload.missions[1]
	testing.expect(t, strings.contains(m2.starter_code, "total := fuel + coins"), "M2 starter must contain total := fuel + coins")
	testing.expect_value(t, len(m2.lines), 10)
	if len(m2.lines) >= 5 {
		testing.expect(t, count_backtick_spans(m2.lines[1].plain_english) >= 2, "M2 step 2 must keep >=2 inline glossary tokens")
		testing.expect(t, strings.contains(m2.lines[2].plain_english, "proc"), "M2 step 3 must mention proc")
		testing.expect_value(t, m2.lines[4].line_num, 7)
		testing.expect_value(t, m2.lines[4].text, "\tfuel = 8 + empty_cubby")
		testing.expect(t, strings.contains(m2.lines[4].plain_english, "named return"), "M2 L7 must mention named return")
	}
	testing.expect(t, strings.contains(m2.goal_summary, "88/100"), "M2 goal_summary must contain 88/100")
	testing.expect(t, strings.contains(m2.goal_summary, "Edit & Run"), "M2 goal_summary must contain Edit & Run")
	testing.expectf(t, len(m2.goal_summary) <= 115, "M2 goal_summary must be <= 115 chars (got %d)", len(m2.goal_summary))

	// M25 valid Odin prose checks
	m25 := payload.missions[24]
	testing.expect(t, !strings.contains(m25.goal_summary, "2..=24"), "M25 goal_summary must not use 2..=24")
	testing.expect(t, !strings.contains(m25.goal_summary, "in 2..=24"), "M25 goal_summary must not use in 2..=24")
	testing.expect(t, !strings.contains(m25.goal_summary, `in {"catbot86"`), "M25 goal_summary must not use in {\"catbot86\"")
	for ml in m25.lines {
		testing.expect(t, !strings.contains(ml.plain_english, "in 2..=24"), "M25 lines must not use in 2..=24")
		testing.expect(t, !strings.contains(ml.plain_english, `in {"catbot86"`), "M25 lines must not use in {\"catbot86\"")
		testing.expect(t, !strings.contains(ml.plain_english, "2..=24"), "M25 lines must not use 2..=24")
	}

	// M26 prose checks
	m26 := payload.missions[25]
	m26_has_math := false
	m26_has_transmute := false
	m26_has_bucket := false
	for ml in m26.lines {
		if strings.contains(ml.plain_english, "core:math") {
			m26_has_math = true
		}
		if strings.contains(ml.plain_english, "transmute") {
			m26_has_transmute = true
		}
		if strings.contains(ml.plain_english, "Token_Bucket") {
			m26_has_bucket = true
		}
	}
	testing.expect(t, m26_has_math, "M26 lines must mention core:math")
	testing.expect(t, m26_has_transmute, "M26 lines must mention transmute")
	testing.expect(t, m26_has_bucket, "M26 lines must mention Token_Bucket")

	// M27 raw backtick string prose check (double-backtick Markdown)
	m27 := payload.missions[26]
	m27_has_raw_str := false
	for ml in m27.lines {
		if strings.contains(ml.plain_english, "`` `{\"status\":\"draining\"}` ``") {
			m27_has_raw_str = true
		}
	}
	testing.expect(t, m27_has_raw_str, "M27 lines must mention raw backtick string using double-backtick Markdown")
}
