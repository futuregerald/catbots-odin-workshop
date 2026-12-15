package workshop_server

import "core:encoding/json"
import "core:fmt"
import "core:mem"
import "core:strconv"
import "core:strings"

Diagnostic :: struct {
	file:    string `json:"file"`,
	line:    int    `json:"line"`,
	col:     int    `json:"col"`,
	kind:    string `json:"kind"`,
	message: string `json:"message"`,
	tip:     string `json:"tip"`,
}

Reaction :: struct {
	id:         string `json:"id"`,
	severity:   string `json:"severity"`,
	title:      string `json:"title"`,
	kenji_line: string `json:"kenjiLine"`,
	animation:  string `json:"animation"`,
}

Telemetry_Data :: struct {
	ok:                bool    `json:"ok"`,
	fuel:              int     `json:"fuel"`,
	coins:             int     `json:"coins"`,
	charge:            f64     `json:"charge"`,
	zero_init_ok:      bool    `json:"zeroInitOk"`,
	steps:             int     `json:"steps"`,
	speed:             int     `json:"speed"`,
	slow_count:        int     `json:"slowCount"`,
	cruise_count:      int     `json:"cruiseCount"`,
	turbo_count:       int     `json:"turboCount"`,
	sorted_ok:         bool    `json:"sortedOk"`,
	hp:                int     `json:"hp"`,
	max_hp:            int     `json:"maxHp"`,
	takes_ptr:         bool    `json:"takesPtr"`,
	collected:         int     `json:"collected"`,
	total_coins:       int     `json:"totalCoins"`,
	score:             int     `json:"score"`,
	hud_label:         string  `json:"hudLabel"`,
	crate_count:       int     `json:"crateCount"`,
	total_weight:      int     `json:"totalWeight"`,
	leaks:             int     `json:"leaks"`,
	leaked_bytes:      int     `json:"leakedBytes"`,
	bad_frees:         int     `json:"badFrees"`,
	temp_leaked_bytes: int     `json:"tempLeakedBytes"`,
	defer_tag:         string  `json:"deferTag"`,
	handled_error:     bool    `json:"handledError"`,
	window_opened:     bool    `json:"windowOpened"`,
	window_closed:     bool    `json:"windowClosed"`,
	frames:            int     `json:"frames"`,
	jump_vel:          f64     `json:"jumpVel"`,
	gravity:           f64     `json:"gravity"`,
	apex_height:       f64     `json:"apexHeight"`,
	jumped:            bool    `json:"jumped"`,
	clamped_dt:        bool    `json:"clampedDt"`,
	mirrored:          bool    `json:"mirrored"`,
	sprite_w:          f64     `json:"spriteW"`,
	sprite_h:          f64     `json:"spriteH"`,
	draw_calls:        int     `json:"drawCalls"`,
	world_x:           f64     `json:"worldX"`,
	world_y:           f64     `json:"worldY"`,
	camera_zoom:       f64     `json:"cameraZoom"`,
	removed:           int     `json:"removed"`,
	remaining:         int     `json:"remaining"`,
	skipped_removed:   bool    `json:"skippedRemoved"`,
	built_tiles:       int     `json:"builtTiles"`,
	screen_label:      string  `json:"screenLabel"`,
	bit_flags_ok:      bool    `json:"bitFlagsOk"`,
	distinct_ok:       bool    `json:"distinctOk"`,
	stale_rejected:    bool    `json:"staleRejected"`,
	live_resolved:     bool    `json:"liveResolved"`,
	spark_count:       int     `json:"sparkCount"`,
	custom_msg:        string  `json:"customMsg"`,
	// Act III (Tower Defense)
	path_len:          int     `json:"pathLen"`,
	path_blocked:      bool    `json:"pathBlocked"`,
	placed_rejected:   bool    `json:"placedRejected"`,
	shortest_ok:       bool    `json:"shortestOk"`,
	frame_count:       int     `json:"frameCount"`,
	frame_ms:          int     `json:"frameMs"`,
	anim_tag:          string  `json:"animTag"`,
	target_idx:        int     `json:"targetIdx"`,
	tower_range:       f64     `json:"towerRange"`,
	splash_hits:       int     `json:"splashHits"`,
	splash_radius:     f64     `json:"splashRadius"`,
	aba_hijacked:      bool    `json:"abaHijacked"`,
	start_gold:        int     `json:"startGold,omitempty"`,
	gold_left:         int     `json:"goldLeft"`,
	tower_tier:        int     `json:"towerTier"`,
	speed_mult:        f64     `json:"speedMult"`,
	tests_passed:      int     `json:"testsPassed"`,
	oom_handled:       bool    `json:"oomHandled"`,
	wave_leaks:        int     `json:"waveLeaks"`,
	// Act IV (Concurrency)
	expected_count:    int     `json:"expectedCount"`,
	actual_count:      int     `json:"actualCount"`,
	race_detected:     bool    `json:"raceDetected"`,
	lock_used:         bool    `json:"lockUsed"`,
	sent_count:        int     `json:"sentCount"`,
	recv_count:        int     `json:"recvCount"`,
	chan_closed:       bool    `json:"chanClosed"`,
	worker_count:      int     `json:"workerCount"`,
	jobs_done:         int     `json:"jobsDone"`,
	arena_leaks:       int     `json:"arenaLeaks"`,
	cas_swaps:         int     `json:"casSwaps"`,
	drained_cleanly:   bool    `json:"drainedCleanly"`,
	deadlock_avoided:  bool    `json:"deadlockAvoided"`,
	rejected_503:      int     `json:"rejected503"`,
	accepted_jobs:     int     `json:"acceptedJobs"`,
	// Act V (REST API)
	http_status:       int     `json:"httpStatus"`,
	smuggling_blocked: bool    `json:"smugglingBlocked"`,
	body_cap_enforced: bool    `json:"bodyCapEnforced"`,
	route_matched:     string  `json:"routeMatched"`,
	request_id:        string  `json:"requestId"`,
	arena_destroyed:   bool    `json:"arenaDestroyed"`,
	json_valid:        bool    `json:"jsonValid"`,
	error_code:        string  `json:"errorCode"`,
	hmac_valid:        bool    `json:"hmacValid"`,
	constant_time_ok:  bool    `json:"constantTimeOk"`,
	rate_limited:      int     `json:"rateLimited"`,
	retry_after_sec:   int     `json:"retryAfterSec"`,
	health_ok:         bool    `json:"healthOk"`,
	metrics_requests:  int     `json:"metricsRequests"`,
	ephemeral_port:    int     `json:"ephemeralPort"`,
}

Run_Request :: struct {
	mission_id: string `json:"missionId"`,
	code:       string `json:"code"`,
	mode:       string `json:"mode"`,
}

Run_Response :: struct {
	ok:                      bool           `json:"ok"`,
	phase:                   string         `json:"phase"`,
	passed:                  bool           `json:"passed"`,
	exit_code:               int            `json:"exitCode"`,
	timed_out:               bool           `json:"timedOut"`,
	truncated:               bool           `json:"truncated"`,
	compile_ms:              i64            `json:"compileMs"`,
	run_ms:                  i64            `json:"runMs"`,
	stdout:                  string         `json:"stdout"`,
	stderr:                  string         `json:"stderr"`,
	diagnostics:             []Diagnostic   `json:"diagnostics"`,
	telemetry:               Telemetry_Data `json:"telemetry"`,
	reactions:               []Reaction     `json:"reactions"`,
	discovered_reaction_ids: []string       `json:"discoveredReactionIds"`,
	kenji_summary:           string         `json:"kenjiSummary"`,
}

Launch_Raylib_Request :: struct {
	mission_id: string `json:"missionId"`,
	jump_vel:   f32    `json:"jumpVel"`,
	gravity:    f32    `json:"gravity"`,
}

Launch_Raylib_Response :: struct {
	ok:         bool   `json:"ok"`,
	pid:        int    `json:"pid"`,
	dry_run:    bool   `json:"dryRun"`,
	jump_vel:   f32    `json:"jumpVel"`,
	gravity:    f32    `json:"gravity"`,
	compile_ms: i64    `json:"compileMs"`,
	message:    string `json:"message"`,
}

Launch_TD_Request :: struct {
	mission_id:  string `json:"missionId"`,
	start_gold:  int    `json:"startGold"`,
	wave_speed:  f32    `json:"waveSpeed"`,
	tower_range: f32    `json:"towerRange"`,
}

Launch_TD_Response :: struct {
	ok:          bool   `json:"ok"`,
	pid:         int    `json:"pid"`,
	dry_run:     bool   `json:"dryRun"`,
	start_gold:  int    `json:"startGold"`,
	wave_speed:  f32    `json:"waveSpeed"`,
	tower_range: f32    `json:"towerRange"`,
	compile_ms:  i64    `json:"compileMs"`,
	message:     string `json:"message"`,
}

strip_tmp_dir_prefixes :: proc(text, tmp_dir: string, alloc: mem.Allocator) -> string {
	if len(tmp_dir) == 0 {
		return strings.clone(text, alloc)
	}
	with_slash := fmt.tprintf("%s/", strings.trim_right(tmp_dir, "/"))
	cur := text
	// Strip the longer macOS `/private/var/...` alias FIRST so `/var/...` doesn't leave `/private` behind.
	if strings.has_prefix(with_slash, "/var/") {
		priv := fmt.tprintf("/private%s", with_slash)
		cur, _ = strings.replace_all(cur, priv, "", context.temp_allocator)
	}
	out, _ := strings.replace_all(cur, with_slash, "", alloc)
	return out
}

friendly_compiler_tip :: proc(file, message: string) -> string {
	if strings.has_prefix(file, "bench_") || file == "workshop_bench" {
		return "The workshop test bench couldn't match your procedure name or parameter types. Keep the expected proc signature from the starter code while writing your own body inside it."
	}

	lower := strings.to_lower(message, context.temp_allocator)
	switch {
	case strings.contains(lower, "func") || strings.contains(lower, "expected a declaration, got 'identifier'"):
		return "Odin declares procedures with `name :: proc()` (double colon + `proc`), not Go/JS `func` or `function`."
	case strings.contains(lower, "redeclaration of 'main'"):
		return "This workshop bench already provides `main :: proc()` to run tests on your procedure automatically — remove the second `main` in your file."
	case strings.contains(lower, "cannot assign to") && strings.contains(lower, "for"):
		return "Loop values in `for item in slice` are read-only copies. Write `for &item in slice` to wire directly to each element."
	case strings.contains(lower, "cannot assign to") && strings.contains(lower, "parameter"):
		return "Odin procedure parameters are immutable values by default. Use a pointer `c: ^Cat` and pass `&cat` to mutate the original."
	case strings.contains(lower, "cannot assign") && strings.contains(lower, "f32") && strings.contains(lower, "int"):
		return "Odin never hides number conversions. Wrap integers explicitly with `f32(value)` when mixing with `f32`."
	case strings.contains(lower, "cannot assign") && strings.contains(lower, "^cat"):
		return "Pass Catbot's address with `&cat` when a procedure expects a pointer `^Cat`."
	case strings.contains(lower, "cannot assign") && strings.contains(lower, "distinct"):
		return "`distinct` types protect you from swapping IDs by mistake (like passing a `Drone_Id` where a `Player_Id` is expected)."
	case strings.contains(lower, "undeclared name: fmt"):
		return "Add `import \"core:fmt\"` below `package main` so you can call `fmt.println`."
	case strings.contains(lower, "expected 'package'"):
		return "Every Odin file begins with a package declaration — put `package main` on line 1."
	case strings.contains(lower, "not all cases are handled") || strings.contains(lower, "unhandled switch case"):
		return "Odin checks that every `union #no_nil` or `enum` variant is handled in `switch` (or use `#partial switch` when intentionally handling a subset)."
	case strings.contains(lower, "is not a constant") || strings.contains(lower, "cannot be a constant"):
		return "Use `::` for compile-time constants and procedures, and `:=` for runtime variables that can change."
	case strings.contains(lower, "chan") && strings.contains(lower, "^chan"):
		return "Pass channels by value (`chan.close(ch)` / `chan.destroy(ch)`), NOT `&ch` — Odin's `chan.Chan` already embeds `using impl: ^Raw_Chan`."
	case strings.contains(lower, "sync.guard"):
		return "`sync.guard(&mu)` uses `@(deferred_in=mutex_unlock)` and unlocks automatically at the end of its enclosing `{ }` block."
	case strings.contains(lower, "hmac"):
		return "`hmac.sum(.SHA256, dst[:], msg, key)` takes `msg` BEFORE `key`!"
	case strings.contains(lower, "compare_constant_time"):
		return "`crypto.compare_constant_time(a, b)` returns `int` (`1` when equal, `0` otherwise), so compare with `== 1`."
	}
	return ""
}

parse_odin_diagnostics :: proc(stderr, tmp_dir: string, alloc: mem.Allocator) -> []Diagnostic {
	cleaned := strip_tmp_dir_prefixes(stderr, tmp_dir, context.temp_allocator)
	diags := make([dynamic]Diagnostic, 0, 8, alloc)

	rest := cleaned
	for line in strings.split_lines_iterator(&rest) {
		trimmed := strings.trim_space(line)
		if len(trimmed) == 0 {
			continue
		}

		// Standard Odin format: file.odin(line:col) Error: message
		lparen := strings.index_byte(trimmed, '(')
		rparen := strings.index_byte(trimmed, ')')
		if lparen <= 0 || rparen <= lparen + 1 {
			continue
		}

		file_part := trimmed[:lparen]
		if !strings.has_suffix(file_part, ".odin") {
			continue
		}

		loc_part := trimmed[lparen + 1 : rparen]
		colon := strings.index_byte(loc_part, ':')
		if colon <= 0 {
			continue
		}

		line_num, ok_line := strconv.parse_int(loc_part[:colon])
		col_num, ok_col := strconv.parse_int(loc_part[colon + 1:])
		if !ok_line || !ok_col {
			continue
		}

		after := strings.trim_space(trimmed[rparen + 1:])
		kind := "error"
		msg := after
		if strings.has_prefix(after, "Error:") {
			kind = "error"
			msg = strings.trim_space(after[len("Error:"):])
		} else if strings.has_prefix(after, "Warning:") {
			kind = "warning"
			msg = strings.trim_space(after[len("Warning:"):])
		} else if strings.has_prefix(after, "Syntax Error:") {
			kind = "error"
			msg = strings.trim_space(after[len("Syntax Error:"):])
		}

		display_file := file_part
		if strings.has_prefix(file_part, "bench_") {
			display_file = "workshop_bench"
		}

		tip := friendly_compiler_tip(file_part, msg)
		append(&diags, Diagnostic{
			file    = strings.clone(display_file, alloc),
			line    = line_num,
			col     = col_num,
			kind    = strings.clone(kind, alloc),
			message = strings.clone(msg, alloc),
			tip     = strings.clone(tip, alloc),
		})
	}

	return diags[:]
}

extract_nonced_events :: proc(
	raw_stdout: string,
	nonce: string,
	alloc: mem.Allocator,
) -> (clean_stdout: string, data: Telemetry_Data, found: bool) {
	prefix := fmt.tprintf("@@CATBOT_EVENT_%s ", nonce)
	sb := strings.builder_make(alloc)
	first_line := true

	rest := raw_stdout
	for line in strings.split_lines_iterator(&rest) {
		if strings.has_prefix(line, prefix) {
			payload := strings.trim_space(line[len(prefix):])
			if err := json.unmarshal(transmute([]byte)payload, &data, allocator = alloc); err == nil {
				found = true
			}
			continue
		}
		if !first_line {
			strings.write_byte(&sb, '\n')
		}
		strings.write_string(&sb, line)
		first_line = false
	}

	return strings.to_string(sb), data, found
}

push_reaction :: proc(
	list: ^[dynamic]Reaction,
	id, severity, title, kenji_line, animation: string,
	alloc: mem.Allocator,
) {
	append(list, Reaction{
		id         = strings.clone(id, alloc),
		severity   = strings.clone(severity, alloc),
		title      = strings.clone(title, alloc),
		kenji_line = strings.clone(kenji_line, alloc),
		animation  = strings.clone(animation, alloc),
	})
}

evaluate_mission_outcome :: proc(
	mission_id: string,
	compiled: bool,
	timed_out: bool,
	exit_code: int,
	clean_stdout: string,
	data: Telemetry_Data,
	has_event: bool,
	alloc: mem.Allocator,
) -> (passed: bool, reactions: []Reaction, kenji_summary: string) {
	list := make([dynamic]Reaction, 0, 4, alloc)

	if timed_out {
		push_reaction(
			&list,
			"steam_governor",
			"quirk",
			"Brass Steam Governor Tripped",
			"Hiss! The 2.5-second Brass Steam Governor cut power cleanly so your loop never hangs the workshop.",
			"steam_overdrive",
			alloc,
		)
		return false, list[:], strings.clone("Steam governor tripped at 2.5s — check your loop exit condition!", alloc)
	}

	if !compiled {
		return false, list[:], strings.clone("Odin spotted a wiring snag before launch — peek at the gutter pin and real compiler note below.", alloc)
	}

	if exit_code != 0 {
		push_reaction(
			&list,
			"runtime_halt",
			"warn",
			"Workbench Breaker Tripped",
			"Your code compiled cleanly, then halted at runtime. Check bounds, nil pointers, or early exits.",
			"spark_pop",
			alloc,
		)
		return false, list[:], strings.clone("Compiled cleanly, but the binary exited with an error.", alloc)
	}

	if !has_event && mission_id != "m1-wake" {
		push_reaction(
			&list,
			"missing_telemetry",
			"warn",
			"Silent Telemetry Relay",
			"The program exited early before the workshop relay could read results (did something call `os.exit` or trap?).",
			"tube_flicker",
			alloc,
		)
		return false, list[:], strings.clone("Program finished without reaching the workshop telemetry relay.", alloc)
	}

	switch mission_id {
	case "m1-wake":
		trimmed := strings.trim_space(clean_stdout)
		if len(trimmed) == 0 {
			push_reaction(
				&list,
				"shy_whisper",
				"quirk",
				"Whisper-Quiet Speaker",
				"Catbot peeps a tiny '...' bubble! Give `fmt.println` a cheerful wake-up message.",
				"shy_whisper",
				alloc,
			)
			return false, list[:], strings.clone("Whisper-quiet! Print any non-empty greeting to wake Catbot.", alloc)
		}
		line_count := strings.count(trimmed, "\n") + 1
		if len(trimmed) > 60 || line_count > 2 {
			push_reaction(
				&list,
				"megaphone_blast",
				"quirk",
				"Brass Megaphone Blast!",
				"Whoa! Your megaphone rattled the hanging desk lamp — the whole street heard Catbot wake up!",
				"megaphone_blast",
				alloc,
			)
		}
		push_reaction(
			&list,
			"clean_pass",
			"pass",
			"Catbot Is Awake!",
			"Wound up and chirping! Real Odin compiled and ran your code on the workbench.",
			"wake_celebrate",
			alloc,
		)
		return true, list[:], strings.clone("Catbot is awake and chirping! Ready for Mission 2.", alloc)

	case "m2-cubbies":
		if data.fuel < 0 || data.coins < 0 {
			push_reaction(
				&list,
				"cubby_frost",
				"quirk",
				"Sub-Zero RAM Cubby!",
				"Brrr! Frost crystals just coated the wooden RAM cubbies. Keep `fuel` and `coins` non-negative to charge cleanly.",
				"cubby_frost",
				alloc,
			)
			return false, list[:], strings.clone("Sub-zero RAM cubby! Negative fuel froze the gauge.", alloc)
		}
		if data.fuel > 9999 || data.coins > 9999 {
			push_reaction(
				&list,
				"cubby_overflow",
				"quirk",
				"Brass Cubby Overflow!",
				"Clatter! The cubby latch burst open and spilled golden gears all over the desk!",
				"cubby_overflow",
				alloc,
			)
		}
		if data.charge >= 100.0 && data.zero_init_ok {
			push_reaction(
				&list,
				"clean_pass",
				"pass",
				"Launch Charge Ready!",
				"Explicit `f32(...)` casts and zero-initialized cubbies charged Catbot right past 100%!",
				"charge_glow",
				alloc,
			)
			return true, list[:], strings.clone("RAM cubbies charged cleanly past 100.0 with explicit Odin casts!", alloc)
		}
		return false, list[:], fmt.aprintf("Charge reached %.1f — tune `fuel`, `coins`, or `scale` so `charge >= 100.0`.", data.charge, allocator = alloc)

	case "m3-conveyor":
		if data.steps > 50_000 {
			push_reaction(
				&list,
				"steam_governor",
				"quirk",
				"Conveyor Overdrive!",
				"Too many belt steps! Keep the loop tight to the exact crate slice length.",
				"steam_overdrive",
				alloc,
			)
			return false, list[:], strings.clone("Conveyor spun into overdrive! Match the exact slice length.", alloc)
		}
		if data.steps == 0 {
			push_reaction(
				&list,
				"quiet_belt",
				"quirk",
				"Quiet Dust-Mote Belt",
				"Zero steps — the brass belt never moved! Iterate `for i in 0 ..< len(speeds)`.",
				"quiet_belt",
				alloc,
			)
			return false, list[:], strings.clone("Zero steps ran — iterate across every gear in `speeds`.", alloc)
		}
		if data.speed < 0 {
			push_reaction(
				&list,
				"reverse_conveyor",
				"quirk",
				"Reverse Conveyor!",
				"Whoa, negative speed rolled the crates right back up the brass chute!",
				"reverse_belt",
				alloc,
			)
		}
		if data.sorted_ok {
			push_reaction(
				&list,
				"clean_pass",
				"pass",
				"Every Gear Sorted!",
				"Half-open `0 ..< len(speeds)` and range `switch` sorted every single crate with zero off-by-one slips!",
				"conveyor_pass",
				alloc,
			)
			return true, list[:], strings.clone("All 5 gears sorted cleanly into Slow, Cruise, and Turbo bins!", alloc)
		}
		push_reaction(
			&list,
			"off_by_one",
			"warn",
			"Stray Gear Left on Belt",
			"Check your loop bound (`0 ..< len(speeds)`) and `switch` ranges (`0 ..< 40`, `40 ..= 140`).",
			"belt_stutter",
			alloc,
		)
		return false, list[:], fmt.aprintf("Sorted %d steps (slow=%d, cruise=%d, turbo=%d) — check loop end and switch ranges.", data.steps, data.slow_count, data.cruise_count, data.turbo_count, allocator = alloc)

	case "m4-wire":
		if data.hp <= 0 {
			push_reaction(
				&list,
				"dizzy_snooze",
				"quirk",
				"Cozy Standby Snooze",
				"Zzz... Catbot folded his brass ears into standby at 0 HP. Wire him back up to 3/3 hearts!",
				"dizzy_snooze",
				alloc,
			)
			return false, list[:], strings.clone("Catbot powered down into snooze mode! Restore `hp` to at least 3.", alloc)
		}
		if data.hp >= 10 {
			push_reaction(
				&list,
				"supercharged_cat",
				"quirk",
				"Supercharged Catbot!",
				"Golden sparks and orbiting brass halo hearts! That pointer wire delivered mega-voltage!",
				"supercharged_cat",
				alloc,
			)
		}
		if data.hp >= data.max_hp && data.max_hp > 0 {
			if data.takes_ptr {
				push_reaction(
					&list,
					"brass_wire_heal",
					"pass",
					"Brass Pointer Wire Connected!",
					"Direct `^Cat` wire patched Catbot in place — zero paper photocopies wasted!",
					"brass_wire_heal",
					alloc,
				)
				return true, list[:], fmt.aprintf("Brass pointer wire healed Catbot to %d/%d HP!", data.hp, data.max_hp, allocator = alloc)
			}
			push_reaction(
				&list,
				"creative_return_copy",
				"quirk",
				"Clever Return-by-Value!",
				"Nice! Returning a healed `Cat` works in Odin too — next try `c: ^Cat` + `heal(&cat)` to mutate in place without copying.",
				"brass_wire_heal",
				alloc,
			)
			return true, list[:], fmt.aprintf("Clever! Catbot reached %d/%d HP via return-by-value.", data.hp, data.max_hp, allocator = alloc)
		}
		if !data.takes_ptr {
			push_reaction(
				&list,
				"photocopy_trap",
				"quirk",
				"Photocopy Trap!",
				"The photocopier healed a paper copy and tossed it in the bin — real Catbot is still dizzy at 1/3! Switch `c: Cat` to `c: ^Cat` and pass `&cat`.",
				"photocopy_trap",
				alloc,
			)
			return false, list[:], strings.clone("Photocopy trap! `heal(cat)` modified a copy. Use `c: ^Cat` and `heal(&cat)`.", alloc)
		}
		return false, list[:], fmt.aprintf("Pointer wired, but Catbot HP is %d/%d — heal him up to at least %d!", data.hp, data.max_hp, data.max_hp, allocator = alloc)

	case "m5-slices":
		if data.collected == 0 {
			push_reaction(
				&list,
				"ghost_coins",
				"quirk",
				"Ghost Coins in the Tray!",
				"Those coin flags only changed on temporary copies! Use `for &coin in coins` to wire directly into the slice.",
				"ghost_coins",
				alloc,
			)
			return false, list[:], strings.clone("Ghost coins! The real slice was untouched — switch to `for &coin in coins`.", alloc)
		}
		if data.collected >= 10 {
			push_reaction(
				&list,
				"massive_hoard",
				"quirk",
				"Overflowing Coin Tray!",
				"Clink-clank! That brass coin tray is overflowing with treasure!",
				"coin_shower",
				alloc,
			)
		}
		if data.collected >= 3 && data.score >= 16 && len(data.hud_label) > 0 {
			push_reaction(
				&list,
				"clean_pass",
				"pass",
				"Coin Tray & HUD Wired!",
				"`for &coin in coins`, `[Coin_Kind]int`, and `fmt.ctprintf` all clicked together like brass clockwork!",
				"coin_pass",
				alloc,
			)
			return true, list[:], fmt.aprintf("Collected %d coins (score %d) with HUD `%s`!", data.collected, data.score, data.hud_label, allocator = alloc)
		}
		return false, list[:], fmt.aprintf("Collected %d/%d coins (score %d) — collect all coins in range and format the `cstring` label.", data.collected, data.total_coins, data.score, allocator = alloc)

	case "m6-tubes":
		if data.defer_tag == "inner_first" {
			push_reaction(
				&list,
				"trapdoor_early",
				"quirk",
				"Lexical Trapdoor Verified!",
				"Aha! Odin's `defer` fires at the end of its `{ }` block — unlike Go's function-end `defer`.",
				"trapdoor_early",
				alloc,
			)
		}
		if data.bad_frees > 0 {
			push_reaction(
				&list,
				"bad_free_spark",
				"quirk",
				"Popped Vacuum-Tube Fuse!",
				fmt.tprintf("Bzzap! %d bad free(s) popped a brass fuse cap — never free the same allocation twice!", data.bad_frees),
				"bad_free_spark",
				alloc,
			)
		}
		if data.leaks > 0 || data.leaked_bytes > 0 || data.temp_leaked_bytes > 0 {
			push_reaction(
				&list,
				"leak_tubes",
				"quirk",
				"Ruby Vacuum-Tube Leak!",
				fmt.tprintf("Vacuum tubes are glowing ruby: %d leak(s), %d B heap + %d B temp unfreed! Add `defer delete(...)` and clean up temp buffers.", data.leaks, data.leaked_bytes, data.temp_leaked_bytes),
				"leak_tubes",
				alloc,
			)
			return false, list[:], fmt.aprintf("Tracking_Allocator caught %d leak(s) (%d B heap, %d B temp) — add `defer delete`!", data.leaks, data.leaked_bytes, data.temp_leaked_bytes, allocator = alloc)
		}
		if data.handled_error {
			push_reaction(
				&list,
				"clean_or_return",
				"pass",
				"Clean `or_return` Latch!",
				"`union #shared_nil` + `or_return` caught the missing-file error cleanly without crashing.",
				"clean_latch",
				alloc,
			)
		}
		if data.crate_count >= 3 && data.total_weight > 0 && data.leaks == 0 && data.bad_frees == 0 && data.temp_leaked_bytes == 0 {
			push_reaction(
				&list,
				"clean_pass",
				"pass",
				"0 B Leaked — Pure Amber Glow!",
				"All three vacuum tubes are glowing calm tungsten amber: 0 leaks, 0 bad frees, clean JSON round-trip!",
				"tubes_clean",
				alloc,
			)
			return true, list[:], strings.clone("0 leaks, 0 bad frees, and clean `core:os` + JSON `or_return` archive!", alloc)
		}
		return false, list[:], strings.clone("Archive at least 3 crates through `core:os` + JSON with 0 leaks.", alloc)

	case "m7-window":
		if !data.window_opened {
			return false, list[:], strings.clone("Call `rl.InitWindow(...)` to open the workshop viewport.", alloc)
		}
		if !data.window_closed {
			push_reaction(
				&list,
				"missing_close_window",
				"quirk",
				"Unlatched Raylib Window!",
				"You opened the window but forgot `defer rl.CloseWindow()`! Pair every `InitWindow` with `defer rl.CloseWindow()`.",
				"window_latch_warn",
				alloc,
			)
			return false, list[:], strings.clone("Add `defer rl.CloseWindow()` right after `rl.InitWindow(...)`!", alloc)
		}
		if data.frames == 0 {
			push_reaction(
				&list,
				"zero_frames",
				"quirk",
				"Frozen Shutter!",
				"Zero frames were drawn — run `for !rl.WindowShouldClose()` with `BeginDrawing` / `EndDrawing`!",
				"shutter_stuck",
				alloc,
			)
			return false, list[:], strings.clone("Loop `for !rl.WindowShouldClose()` and draw at least 1 frame!", alloc)
		}
		if data.frames >= 10 {
			push_reaction(
				&list,
				"hyper_frames",
				"quirk",
				"High-Speed Shutter!",
				"Whirrr! That brass shutter raced through extra frames cleanly!",
				"shutter_fast",
				alloc,
			)
		}
		push_reaction(
			&list,
			"clean_pass",
			"pass",
			"60 FPS Cartridge Window Ready!",
			"`InitWindow`, `defer CloseWindow`, `BeginDrawing`, and `EndDrawing` swapped frames like butter!",
			"window_pass",
			alloc,
		)
		return true, list[:], fmt.aprintf("Clean Raylib loop rendered %d headless frames and closed cleanly!", data.frames, allocator = alloc)

	case "m8-physics":
		if data.jump_vel < -700.0 {
			push_reaction(
				&list,
				"lamp_bonk",
				"quirk",
				"CLANG! Desk Lamp Bonk!",
				"BONK! Catbot rocketed straight into the overhead brass desk lamp! Tune `JUMP_VEL` between `-340` and `-650` to land neatly on the shelf.",
				"lamp_bonk",
				alloc,
			)
			return false, list[:], fmt.aprintf("CLANG! `JUMP_VEL = %.0f` bonked the brass lamp! Try `-380` to `-540`.", data.jump_vel, allocator = alloc)
		}
		if data.jump_vel > 0.0 {
			push_reaction(
				&list,
				"desk_squash",
				"quirk",
				"Walnut Desk Squash!",
				"SPLAT! Remember screen Y points DOWN — positive `JUMP_VEL` squashes Catbot flat into the walnut desk! Use a negative velocity.",
				"desk_squash",
				alloc,
			)
			return false, list[:], fmt.aprintf("SPLAT! Positive `JUMP_VEL = %.0f` pushed Catbot downward — use a negative number!", data.jump_vel, allocator = alloc)
		}
		if data.gravity <= 0.0 {
			push_reaction(
				&list,
				"zero_g",
				"quirk",
				"Zero-G Brass Float!",
				"Wheee! With `GRAVITY <= 0`, Catbot is floating upside-down among the workshop rafters! Set a positive gravity like `980.0`.",
				"zero_g",
				alloc,
			)
			return false, list[:], fmt.aprintf("Zero-G float (`GRAVITY = %.0f`)! Give Catbot positive downward gravity.", data.gravity, allocator = alloc)
		}
		if data.gravity > 2200.0 {
			push_reaction(
				&list,
				"lead_brick",
				"quirk",
				"Lead-Brick Gravity Thud!",
				"THUD! The walnut desk rattled and vacuum tubes shook — `GRAVITY > 2200` makes Catbot feel like solid lead!",
				"lead_brick",
				alloc,
			)
			return false, list[:], fmt.aprintf("Lead-brick thud (`GRAVITY = %.0f`)! Dial gravity closer to `800..1200`.", data.gravity, allocator = alloc)
		}
		if data.jumped && data.clamped_dt && data.apex_height >= 55.0 {
			push_reaction(
				&list,
				"clean_pass",
				"pass",
				"Crisp Jump Arc Tuned!",
				"Smooth parabola, clamped `dt`, and clean shelf clearance! Hit Launch Native Raylib anytime to play on desktop.",
				"jump_pass",
				alloc,
			)
			return true, list[:], fmt.aprintf("Clean jump arc (apex %.0f px, clamped dt) with JUMP_VEL=%.0f, GRAVITY=%.0f!", data.apex_height, data.jump_vel, data.gravity, allocator = alloc)
		}
		if !data.clamped_dt {
			return false, list[:], strings.clone("Clamp `dt := min(raw_dt, 0.05)` so window-drag spikes never tunnel Catbot through floors!", alloc)
		}
		return false, list[:], fmt.aprintf("Jump apex was %.0f px — tune `JUMP_VEL` and `GRAVITY` so Catbot clears at least 55 px.", data.apex_height, allocator = alloc)

	case "m9-sprites":
		if data.sprite_w <= 0 || data.sprite_h <= 0 {
			push_reaction(
				&list,
				"inverted_dest",
				"quirk",
				"Inside-Out Blueprint Tape!",
				"Destination width/height must stay positive (`dstrec`) — only negate `srcrec.width` to mirror a sprite!",
				"blueprint_twist",
				alloc,
			)
			return false, list[:], strings.clone("Keep `dstrec` width/height positive — negate `srcrec.width` to flip horizontally!", alloc)
		}
		if data.sprite_w > 256 {
			push_reaction(
				&list,
				"giant_sprite",
				"quirk",
				"Kaiju Catbot!",
				"Whoa! Giant Catbot barely fits under the brass lamp shade!",
				"giant_sprite",
				alloc,
			)
		}
		if !data.mirrored {
			push_reaction(
				&list,
				"unflipped_sprite",
				"quirk",
				"Moonwalking Catbot!",
				"Catbot is running left while looking right! Negate `srcrec.width` when `facing_left` is true.",
				"unflipped_sprite",
				alloc,
			)
			return false, list[:], strings.clone("Negate `srcrec.width` when `facing_left` is true to mirror Catbot cleanly!", alloc)
		}
		if data.draw_calls >= 2 && data.mirrored {
			push_reaction(
				&list,
				"flipped_mirror",
				"pass",
				"Zoetrope Sprite Slicing Locked!",
				"Clean `DrawTexturePro` `srcrec`/`dstrec`/`origin` with instant negative-width horizontal mirroring!",
				"sprite_pass",
				alloc,
			)
			return true, list[:], strings.clone("`DrawTexturePro` sliced frames and mirrored Catbot cleanly!", alloc)
		}
		return false, list[:], strings.clone("Call `rl.DrawTexturePro` with frame slice `srcrec` and mirrored width when `facing_left`.", alloc)

	case "m10-camera":
		if data.camera_zoom > 3.0 {
			push_reaction(
				&list,
				"zoom_microscope",
				"quirk",
				"Brass Microscope Zoom!",
				"You zoomed so far in we can see the wood grain on a single pixel!",
				"zoom_microscope",
				alloc,
			)
		} else if data.camera_zoom > 0 && data.camera_zoom < 0.35 {
			push_reaction(
				&list,
				"zoom_telescope",
				"quirk",
				"Tiny Workshop Telescope!",
				"Zoomed way out — Catbot looks like a speck of brass dust!",
				"zoom_telescope",
				alloc,
			)
		}
		if data.skipped_removed {
			push_reaction(
				&list,
				"forward_skip_bug",
				"quirk",
				"Forward-Loop Skip Bug!",
				"`unordered_remove` swapped the last platform into index `i`, and the forward loop skipped right past it! Switch to `#reverse for plat, i in plats`.",
				"forward_skip",
				alloc,
			)
			return false, list[:], strings.clone("Adjacent overlapping brick was skipped! Use `#reverse for` with `unordered_remove`.", alloc)
		}
		if data.removed >= 2 && data.remaining == 1 && data.camera_zoom > 0 {
			push_reaction(
				&list,
				"clean_pass",
				"pass",
				"Camera2D & Reverse Erase Ready!",
				"`GetScreenToWorld2D` + `#reverse for` + `unordered_remove` cleared every overlapping brick with O(1) swaps!",
				"camera_pass",
				alloc,
			)
			return true, list[:], fmt.aprintf("Camera world mapping (%.0f, %.0f) and `#reverse for` removed %d bricks cleanly!", data.world_x, data.world_y, data.removed, allocator = alloc)
		}
		return false, list[:], strings.clone("Convert mouse screen coords via `rl.GetScreenToWorld2D` and remove all overlapping bricks with `#reverse for`.", alloc)

	case "m11-arena":
		if data.bad_frees > 0 {
			push_reaction(
				&list,
				"bad_free_spark",
				"quirk",
				"Popped Vacuum-Tube Fuse!",
				fmt.tprintf("Bzzap! %d bad free(s) detected — arena memory frees all at once via `arena_destroy`, never individual `delete`!", data.bad_frees),
				"bad_free_spark",
				alloc,
			)
		}
		if data.leaks > 0 || data.leaked_bytes > 0 || data.temp_leaked_bytes > 0 {
			push_reaction(
				&list,
				"leak_tubes",
				"quirk",
				"Vacuum-Tube Leak Alert!",
				fmt.tprintf("Dual Tracking_Allocator caught %d leak(s): %d B heap + %d B temp! Destroy the `virtual.Arena` and flush `free_all(context.temp_allocator)`.", data.leaks, data.leaked_bytes, data.temp_leaked_bytes),
				"leak_tubes",
				alloc,
			)
			return false, list[:], fmt.aprintf("Leaked %d B heap + %d B temp — add `defer virtual.arena_destroy(&arena)` and `free_all(context.temp_allocator)`!", data.leaked_bytes, data.temp_leaked_bytes, allocator = alloc)
		}
		if data.built_tiles >= 24 && data.leaks == 0 && data.bad_frees == 0 && data.temp_leaked_bytes == 0 {
			push_reaction(
				&list,
				"zero_leak_tubes",
				"pass",
				"Zero-Leak Arena & Temp Flush!",
				"All vacuum tubes read `0 B`! Persistent `virtual.Arena` + frame `free_all(context.temp_allocator)` ran spotless.",
				"tubes_clean",
				alloc,
			)
			return true, list[:], fmt.aprintf("Built %d arena tiles with 0 B heap leaks and 0 B temp leaks!", data.built_tiles, allocator = alloc)
		}
		return false, list[:], strings.clone("Build all 24 tiles inside a `virtual.Arena` and flush `context.temp_allocator` with 0 leaks.", alloc)

	case "m12-finale":
		if !data.stale_rejected {
			push_reaction(
				&list,
				"aba_hijack",
				"quirk",
				"ABA Stale-Handle Hijack!",
				"Zap! A stale drone handle just hit the newly recycled drone in slot 0! Compare `w.drones[h.idx].gen != h.gen` in `resolve_drone`.",
				"aba_hijack",
				alloc,
			)
			return false, list[:], strings.clone("ABA hijack! Stale handle matched a recycled slot — check `w.drones[h.idx].gen == h.gen`!", alloc)
		}
		if data.spark_count >= 32 {
			push_reaction(
				&list,
				"firework_finale",
				"quirk",
				"Grand Brass Firework Finale!",
				"Spark fountains across the whole workshop! `#soa` sparks and generational handles shining bright!",
				"firework_finale",
				alloc,
			)
		}
		if data.stale_rejected && data.live_resolved && data.bit_flags_ok && data.distinct_ok && len(data.screen_label) > 0 && data.spark_count > 0 {
			push_reaction(
				&list,
				"clean_pass",
				"pass",
				"Master Clockmaker of Odin!",
				"Exhaustive `union #no_nil`, `distinct` IDs, `bit_set`, `#soa` sparks, and generational `{idx, gen}` handles all passed!",
				"finale_pass",
				alloc,
			)
			return true, list[:], strings.clone("Grand Workshop Finale complete! Launch your native Raylib cartridge or tackle Capstone Breakout!", alloc)
		}
		return false, list[:], strings.clone("Complete `screen_name`, generational `resolve_drone`, and `#soa` `emit_sparks` to finish the finale.", alloc)
	}

	if act_passed, act_summary, handled := evaluate_act3_5_outcome(mission_id, data, &list, alloc); handled {
		return act_passed, list[:], act_summary
	}

	return true, list[:], strings.clone("Run complete!", alloc)
}
