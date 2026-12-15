package workshop_server

import "core:fmt"
import "core:mem"
import "core:strings"

evaluate_act3_5_outcome :: proc(
	mission_id: string,
	data: Telemetry_Data,
	list: ^[dynamic]Reaction,
	alloc: mem.Allocator,
) -> (passed: bool, kenji_summary: string, handled: bool) {
	switch mission_id {
	case "m13-pathfinding":
		if data.path_blocked || !data.placed_rejected {
			push_reaction(
				list,
				"path_blocked",
				"quirk",
				"Bastion Exit Walled Off!",
				"Bonk! Clockwork creeps marched right into the brass wall with cartoon `?` bubbles — place `.Wall` with `defer` restore and check `dist[spawn.y][spawn.x] >= 0`!",
				"path_blocked",
				alloc,
			)
			return false, strings.clone("Choke tile was allowed! Temporarily set `.Wall`, `defer` restoring `.Empty`, and reject when `dist[spawn.y][spawn.x] < 0`.", alloc), true
		}
		if data.path_len > 0 && data.path_len < 17 {
			push_reaction(
				list,
				"turbo_path",
				"quirk",
				"Zero-Cost Diagonal Teleport!",
				"ZAP! Clockwork creeps zipped diagonally across brass tiles in lightning trails — keep BFS to the 4 cardinal neighbors!",
				"turbo_path",
				alloc,
			)
			return false, fmt.aprintf("Shortest path was %d steps (< 17 cardinal minimum) — stick to 4-way cardinal neighbors!", data.path_len, allocator = alloc), true
		}
		if data.ok && data.shortest_ok && data.placed_rejected {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"BFS Flow Field Locked!",
				"Every brass tile points toward the Bastion gate (17 steps) and choke-point walls are rejected without mutating the grid!",
				"flow_pass",
				alloc,
			)
			return true, fmt.aprintf("Clean BFS flow-field (%d steps) with choke-point rejection!", data.path_len, allocator = alloc), true
		}
		return false, strings.clone("Compute exact 4-way BFS distances from `exit` and validate choke placement with `defer` rollback.", alloc), true

	case "m14-aseprite-towers":
		if data.frame_ms > 0 && data.frame_ms <= 5 {
			push_reaction(
				list,
				"hyper_anim",
				"quirk",
				"Hyper-Speed Brass Blur!",
				"Whirrrr! At 2ms per frame, the turret spun into a comic golden afterimage blur — restore a readable frame duration like `110`ms!",
				"hyper_anim",
				alloc,
			)
			return false, fmt.aprintf("Frame duration %dms is in hyper-blur territory — dial `FRAME_MS` back to ~110ms.", data.frame_ms, allocator = alloc), true
		}
		if data.tower_range >= 900.0 {
			push_reaction(
				list,
				"sniper_globe",
				"quirk",
				"Workshop-Wide Brass Telescope!",
				fmt.tprintf("Whoa! Range %.0fpx extended a comical brass telescope across the entire workshop bench — tune `CANNON_RANGE` back around `140.0`!", data.tower_range),
				"sniper_globe",
				alloc,
			)
			return false, fmt.aprintf("Sniper range %.0fpx reaches the next street! Keep `CANNON_RANGE` around `140.0`.", data.tower_range, allocator = alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Aseprite & Targeting AI Online!",
				"Crisp `.POINT` sprites, pingpong Aseprite `frameTags`, `[Tower_Kind]Tower_Spec`, and `.First`/`.Closest`/`.Strongest` targeting all clicked!",
				"towers_pass",
				alloc,
			)
			return true, fmt.aprintf("Parsed %d Aseprite frames (`%s` pingpong) and locked all 3 targeting modes!", data.frame_count, data.anim_tag, allocator = alloc), true
		}
		return false, strings.clone("Filter creeps within `TOWER_SPECS[kind].range` and handle `.First`, `.Closest`, and `.Strongest` in `select_target`.", alloc), true

	case "m15-projectiles-handles":
		if data.aba_hijacked {
			push_reaction(
				list,
				"aba_missile_hijack",
				"quirk",
				"ABA Stale-Missile Hijack!",
				"Alarm bell! A stale missile swerved mid-air into an innocent newborn creep in slot 0 — check `slot.gen != h.gen` inside `resolve_creep`!",
				"aba_missile_hijack",
				alloc,
			)
			return false, strings.clone("ABA hijack! Stale missile damaged a recycled creep slot — check `slot.gen != h.gen` in `resolve_creep`.", alloc), true
		}
		if data.splash_radius > 200.0 {
			push_reaction(
				list,
				"nuke_bench",
				"quirk",
				"Workbench-Shaking Mega Blast!",
				"KABOOM! That 280px splash ring rattled the hanging desk lamp and hit every creep on the bench! Keep `SPLASH_RADIUS` around `48.0`.",
				"nuke_bench",
				alloc,
			)
			return false, fmt.aprintf("Mega splash radius %.0fpx hit %d creeps and shook the bench! Dial `SPLASH_RADIUS` back to ~48.0.", data.splash_radius, data.splash_hits, allocator = alloc), true
		}
		if data.ok && !data.aba_hijacked && data.splash_hits == 2 {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Generational Homing & Splash Locked!",
				"Stale missiles fizzle cleanly on recycled slots, while live shells blast every creep inside `SPLASH_RADIUS` with `#soa` sparks!",
				"projectiles_pass",
				alloc,
			)
			return true, fmt.aprintf("Stale missile fizzled safely and live AoE hit %d creeps with %d `#soa` sparks!", data.splash_hits, data.spark_count, allocator = alloc), true
		}
		return false, fmt.aprintf("Splash hit %d creep(s) (expected 2 inside `SPLASH_RADIUS`) — loop `w.creeps` and check `dx*dx + dy*dy <= r*r`!", data.splash_hits, allocator = alloc), true

	case "m16-economy-upgrades":
		if data.gold_left > 200 {
			push_reaction(
				list,
				"infinite_gold_glitch",
				"quirk",
				"Infinite Brass Coin Cascade!",
				"Clink-clank-clatter! A negative tower cost overflowed the coin purse into a brass fountain — reject `cost <= 0` inside `buy_tower`!",
				"infinite_gold_glitch",
				alloc,
			)
			return false, fmt.aprintf("Negative-cost exploit inflated gold to %dg! Reject `cost <= 0 || gold^ < cost` in `buy_tower`.", data.gold_left, allocator = alloc), true
		}
		if data.speed_mult > 4.0 {
			push_reaction(
				list,
				"ludicrous_speed",
				"quirk",
				"Ludicrous 10× Steam Overdrive!",
				"WHOOSH! Clockwork creeps blurred into horizontal brass speedlines — clamp `speed_mult` into `[0.5, 4.0]` inside `step_wave_dt`!",
				"ludicrous_speed",
				alloc,
			)
			return false, fmt.aprintf("Wave speed %.1f× exceeded safe limit! Clamp `speed_mult` to `[0.5, 4.0]`.", data.speed_mult, allocator = alloc), true
		}
		if data.ok && data.tower_tier == 3 {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Bastion Economy & Launch Unlocked!",
				"Tile snapping, gold guards, `Tier_Overclock` upgrades, and clamped wave speed all passed — click **Launch Tower Defense** to play on desktop!",
				"economy_pass",
				alloc,
			)
			return true, fmt.aprintf("Economy guarded (%dg left), upgraded to Mk%d, speed %.1f× — Launch Tower Defense unlocked!", data.gold_left, data.tower_tier, data.speed_mult, allocator = alloc), true
		}
		return false, strings.clone("Guard `cost <= 0 || gold^ < cost` in `buy_tower` and `clamp(speed_mult, 0.5, 4.0)` in `step_wave_dt`.", alloc), true

	case "m17-game-testing":
		if data.wave_leaks > 0 || data.leaked_bytes > 0 {
			push_reaction(
				list,
				"leak_alarm",
				"quirk",
				"Red Brass Leak Gauge!",
				fmt.tprintf("Tracking_Allocator caught %d leak(s) (%d B) during wave reset! Pair both `make(...)` slices with `defer delete(..., alloc)`.", data.wave_leaks, data.leaked_bytes),
				"leak_alarm",
				alloc,
			)
			return false, fmt.aprintf("Wave reset leaked %d allocation(s) (%d B) — add `defer delete(..., alloc)` to both buffers!", data.wave_leaks, data.leaked_bytes, allocator = alloc), true
		}
		if !data.oom_handled {
			push_reaction(
				list,
				"oom_crash",
				"quirk",
				"Fault-Injection OOM Swallowed!",
				"The vacuum tubes dimmed! Custom `Failing_Allocator` injected `.Out_Of_Memory` and it wasn't propagated — use `or_return` on both `make(...)` calls!",
				"oom_crash",
				alloc,
			)
			return false, strings.clone("OOM fault injection wasn't returned — propagate `make(...) or_return` on `scratch` too!", alloc), true
		}
		if data.ok && data.tests_passed >= 4 && data.wave_leaks == 0 && data.oom_handled {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Act III Complete · 4/4 Nixie Lamps Green!",
				"Table-driven BFS tests, 0-leak wave reset, and OOM fault injection all passed spotless! Check out the Act III Build-It-Yourself Blueprints!",
				"testing_pass",
				alloc,
			)
			return true, fmt.aprintf("All %d/4 Nixie tests green, 0 B leaked, and OOM fault injection handled cleanly!", data.tests_passed, allocator = alloc), true
		}
		return false, fmt.aprintf("%d/4 tests passed — verify table-driven BFS, 0-leak `defer delete`, and OOM `or_return`.", data.tests_passed, allocator = alloc), true

	case "m18-threads-mutex":
		if !data.lock_used || data.race_detected {
			push_reaction(
				list,
				"data_race_corrupt",
				"quirk",
				"Dual-Arm Data Race Collision!",
				fmt.tprintf("Clank! Both brass arms collided on `s.count` and only landed %d/%d gears — wrap the increment in `if sync.guard(&s.mu)`!", data.actual_count, data.expected_count),
				"data_race_corrupt",
				alloc,
			)
			return false, fmt.aprintf("Data race dropped gears (%d/%d)! Guard `s.count += 1` with `sync.guard(&s.mu)` and return `true`.", data.actual_count, data.expected_count, allocator = alloc), true
		}
		if data.actual_count < data.expected_count {
			push_reaction(
				list,
				"forgotten_join",
				"quirk",
				"Early Read Before `thread.join`!",
				fmt.tprintf("Whoa! You read `hopper.count` (%d/%d) while both robot arms were still swinging — call `thread.join` BEFORE reading shared results!", data.actual_count, data.expected_count),
				"forgotten_join",
				alloc,
			)
			return false, fmt.aprintf("Read %d/%d before `thread.join` finished! Always join both threads before reading `hopper.count`.", data.actual_count, data.expected_count, allocator = alloc), true
		}
		if data.leaks > 0 {
			return false, fmt.aprintf("Leaked %d thread descriptor(s) — pair every `thread.join(t)` with `thread.destroy(t)`!", data.leaks, allocator = alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Brass Interlock Synchronized!",
				fmt.tprintf("Exact %d/%d gears counted with `sync.guard(&s.mu)`, clean joins, and 0 leaked threads!", data.actual_count, data.expected_count),
				"arms_pass",
				alloc,
			)
			return true, fmt.aprintf("Dual arms synchronized cleanly (%d/%d gears, 0 leaks)!", data.actual_count, data.expected_count, allocator = alloc), true
		}
		return false, strings.clone("Guard `s.count += 1` with `sync.guard(&s.mu)`, join + destroy both threads, and return `(hopper.count, true)`.", alloc), true

	case "m19-channels":
		if !data.chan_closed {
			push_reaction(
				list,
				"tube_stall",
				"quirk",
				"Pneumatic Tube Stall!",
				"Hiss! Brass capsules jammed in the glass tube because the producer never closed the channel — add `chan.close(ctx.ch)` (by value!) after the send loop!",
				"tube_stall",
				alloc,
			)
			return false, strings.clone("Tube stalled! Call `chan.close(ctx.ch)` by value when the producer finishes sending.", alloc), true
		}
		if data.ok && data.sent_count >= 32 {
			push_reaction(
				list,
				"tiny_buffer_burst",
				"quirk",
				"1-Slot Pneumatic Pulse Burst!",
				fmt.tprintf("Pop-pop-pop! All %d brass capsules pulsed back-to-back through a tight cap-1 glass tube with 0 leaks!", data.recv_count),
				"tiny_buffer_burst",
				alloc,
			)
			return true, fmt.aprintf("All %d/%d parcels pulsed through a 1-slot channel with 0 leaks!", data.recv_count, data.sent_count, allocator = alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Pneumatic Channel Pipeline Clear!",
				fmt.tprintf("All %d/%d typed parcels flowed cleanly through `as_send`/`as_recv`, closed by value, and freed with 0 leaks!", data.recv_count, data.sent_count),
				"channels_pass",
				alloc,
			)
			return true, fmt.aprintf("Delivered %d/%d parcels cleanly via typed `core:sync/chan` with 0 leaks!", data.recv_count, data.sent_count, allocator = alloc), true
		}
		return false, fmt.aprintf("Delivered %d/%d parcels (leaks=%d) — close `ch` by value and `defer chan.destroy(ch)`.", data.recv_count, data.sent_count, data.leaks, allocator = alloc), true

	case "m20-worker-pool":
		if data.worker_count <= 0 {
			push_reaction(
				list,
				"pool_zero_stall",
				"quirk",
				"0 Workers Seated — Manifold Locked!",
				"Good catch guarding `worker_count <= 0` before `thread.pool_init`! Set `WORKERS :: 4` so the brass pistons can sort all 24 parcels.",
				"pool_zero_stall",
				alloc,
			)
			return false, strings.clone("0 workers seated! Your `worker_count <= 0` guard stopped an empty pool — restore `WORKERS :: 4`.", alloc), true
		}
		if data.arena_leaks > 0 || data.leaks > 0 {
			push_reaction(
				list,
				"leak_tubes",
				"quirk",
				"Per-Worker Arena Leak!",
				fmt.tprintf("Warning! %d per-worker `virtual.Arena` instance(s) stayed open — add `defer destroy_worker_arena(&local_arena, ctx.tracker)` inside `manifold_task`!", data.arena_leaks),
				"leak_tubes",
				alloc,
			)
			return false, fmt.aprintf("Leaked %d worker arena(s) — add `defer destroy_worker_arena(&local_arena, ctx.tracker)` in `manifold_task`!", data.arena_leaks, allocator = alloc), true
		}
		if data.worker_count >= 32 && data.ok {
			push_reaction(
				list,
				"pool_overdrive",
				"quirk",
				"64-Piston Manifold Overdrive!",
				fmt.tprintf("WHOA! %d miniature brass pistons blurred in steam overdrive and sorted all %d jobs with 0 leaked arenas!", data.worker_count, data.jobs_done),
				"pool_overdrive",
				alloc,
			)
			return true, fmt.aprintf("Overdrive %d-worker pool completed all %d jobs with 0 arena leaks!", data.worker_count, data.jobs_done, allocator = alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Sorting Manifold Fan-Out/Fan-In Clear!",
				fmt.tprintf("%d pool workers processed %d jobs using lock-free per-worker arenas and 0 leaks!", data.worker_count, data.jobs_done),
				"pool_pass",
				alloc,
			)
			return true, fmt.aprintf("%d-worker pool finished all %d jobs with 0 arena/heap leaks!", data.worker_count, data.jobs_done, allocator = alloc), true
		}
		return false, strings.clone("Guard `worker_count <= 0` before `thread.pool_init` and destroy every per-worker `virtual.Arena` via `defer`.", alloc), true

	case "m21-atomics-shutdown":
		if data.actual_count < data.expected_count {
			push_reaction(
				list,
				"cas_starvation_storm",
				"quirk",
				"Pressure Peak Clobbered!",
				fmt.tprintf("Sparks! Naive non-atomic writes clobbered the peak reading down to %d (expected %d) — use a `sync.atomic_compare_exchange_strong` CAS loop!", data.actual_count, data.expected_count),
				"cas_starvation_storm",
				alloc,
			)
			return false, fmt.aprintf("Peak clobbered to %d (expected %d)! Use `sync.atomic_compare_exchange_strong` in a retry loop.", data.actual_count, data.expected_count, allocator = alloc), true
		}
		if !data.drained_cleanly || data.arena_leaks > 0 {
			push_reaction(
				list,
				"hard_kill_leak",
				"quirk",
				"SIGTERM Ignored — Orphaned Arenas!",
				fmt.tprintf("Red SIGTERM lamp! %d worker arena(s) stayed orphaned — check `for !sync.atomic_load(w.stop_flag)` and clean up in `defer`!", data.arena_leaks),
				"hard_kill_leak",
				alloc,
			)
			return false, fmt.aprintf("Workers ignored SIGTERM (`%d` orphaned arenas) — loop `for !sync.atomic_load(w.stop_flag)` with `defer` cleanup!", data.arena_leaks, allocator = alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Lock-Free CAS & Cooperative Drain Ready!",
				fmt.tprintf("CAS loop preserved peak %d (%d swap(s)) and SIGTERM drained all 3 workers cleanly with 0 leaks!", data.actual_count, data.cas_swaps),
				"atomics_pass",
				alloc,
			)
			return true, fmt.aprintf("CAS max (%d) and cooperative SIGTERM drain passed with 0 leaks!", data.actual_count, allocator = alloc), true
		}
		return false, strings.clone("Implement the CAS retry loop in `atomic_update_max` and check `sync.atomic_load(w.stop_flag)` in `run_drain_worker`.", alloc), true

	case "m22-deadlock-backpressure":
		if !data.deadlock_avoided {
			push_reaction(
				list,
				"deadlock_freeze",
				"quirk",
				"AB/BA Vault Deadlock Freeze!",
				"CLANG! Both brass vault gears locked teeth until the 150ms watchdog snapped — always acquire the lower `vault.id` mutex first (and guard `from == to`)!",
				"deadlock_freeze",
				alloc,
			)
			return false, strings.clone("AB/BA deadlock caught by watchdog! Sort locks by `vault.id` before acquiring `from.mu` and `to.mu`.", alloc), true
		}
		if data.rejected_503 == 0 {
			return false, strings.clone("Queue blocked instead of shedding 503 Busy — switch `chan.send` to non-blocking `chan.try_send`!", alloc), true
		}
		if data.ok && data.rejected_503 >= 20 {
			push_reaction(
				list,
				"queue_backpressure",
				"quirk",
				"503 Busy Flood Deflected Cleanly!",
				fmt.tprintf("Crisp load shedding! Intake accepted %d jobs and cleanly deflected %d overflow tokens to `503 BUSY` without stalling!", data.accepted_jobs, data.rejected_503),
				"queue_backpressure",
				alloc,
			)
			return true, fmt.aprintf("Zero deadlocks and clean 503 backpressure (%d accepted, %d shed under flood)!", data.accepted_jobs, data.rejected_503, allocator = alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Act IV Complete · Deadlock-Free & Shedding 503!",
				fmt.tprintf("Canonical lock ordering prevented AB/BA deadlock and `chan.try_send` shed %d overflow requests with 0 leaks! Check Act IV Blueprints!", data.rejected_503),
				"deadlock_pass",
				alloc,
			)
			return true, fmt.aprintf("Deadlock-free vault transfers + `chan.try_send` backpressure (%d accepted, %d rejected 503)!", data.accepted_jobs, data.rejected_503, allocator = alloc), true
		}
		return false, strings.clone("Order locks by `vault.id` (guarding `from == to`) and use non-blocking `chan.try_send` for 503 backpressure.", alloc), true

	case "m23-http-framing":
		if !data.smuggling_blocked {
			push_reaction(
				list,
				"smuggling_alert",
				"quirk",
				"HTTP Request Smuggling Alert!",
				"Alarm bell! A `Transfer-Encoding` + duplicate `Content-Length` packet slipped past — reject BOTH with `400 Bad Request`!",
				"smuggling_alert",
				alloc,
			)
			return false, strings.clone("HTTP smuggling unblocked! Reject `transfer-encoding` and duplicate `content-length` with `400`.", alloc), true
		}
		if data.http_status == 413 {
			push_reaction(
				list,
				"payload_overflow",
				"quirk",
				"413 Payload Too Large!",
				"CLANG! The cargo scale tipped immediately on that 256 KiB payload and stamped `413` before allocating a single byte! Restore `DEMO_BODY_BYTES :: 64` to pass.",
				"payload_overflow",
				alloc,
			)
			return false, strings.clone("Cargo scale enforced `413 Payload Too Large` on the 256 KiB dare — restore `DEMO_BODY_BYTES :: 64` to complete!", alloc), true
		}
		if !data.body_cap_enforced {
			return false, strings.clone("Oversized body (> 64 KiB) was not rejected — return `413, 0` when `n > MAX_BODY_BYTES`!", alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Hardened HTTP/1.1 Framing Locked!",
				"16 KiB header cap (`431`), 64 KiB body cap (`413`), and CL+TE smuggling defense (`400`) all snapped shut cleanly!",
				"framing_pass",
				alloc,
			)
			return true, strings.clone("HTTP/1.1 framing hardened: 431 headers, 413 body cap, and 400 CL+TE smuggling defense!", alloc), true
		}
		return false, strings.clone("Reject `transfer-encoding`, duplicate `content-length` (`400`), and `n > MAX_BODY_BYTES` (`413`).", alloc), true

	case "m24-router-arena":
		if !data.arena_destroyed || data.arena_leaks > 0 {
			push_reaction(
				list,
				"arena_leak_flood",
				"quirk",
				"Per-Request Arena Sight-Glass Flood!",
				fmt.tprintf("Amber alarm! %d request `virtual.Arena` instance(s) leaked — add `defer destroy_req_arena(&arena, tracker)` right after init!", data.arena_leaks),
				"arena_leak_flood",
				alloc,
			)
			return false, fmt.aprintf("Leaked %d request arena(s)! Add `defer destroy_req_arena(&arena, tracker)` right after `init_req_arena`.", data.arena_leaks, allocator = alloc), true
		}
		if data.http_status == 403 {
			push_reaction(
				list,
				"csrf_blocked",
				"quirk",
				"403 Cross-Site Drawbridge Lifted!",
				"CLANK! Middleware caught `Sec-Fetch-Site: cross-site` on `POST` and lifted the brass drawbridge with `403 FORBIDDEN`! Flip `DEMO_CSRF_POST :: false` to pass.",
				"csrf_blocked",
				alloc,
			)
			return false, strings.clone("Cross-site POST cleanly blocked with `403 Forbidden`! Set `DEMO_CSRF_POST :: false` to finish.", alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Switchboard Router & Arena Clean!",
				fmt.tprintf("Extracted `:game = %s`, stamped `%s`, blocked cross-site POST (`403`), and destroyed every request arena with 0 leaks!", data.route_matched, data.request_id),
				"router_pass",
				alloc,
			)
			return true, fmt.aprintf("Routed `/api/v1/scores/%s` (%s), blocked CSRF 403, and destroyed all request arenas cleanly!", data.route_matched, data.request_id, allocator = alloc), true
		}
		return false, strings.clone("Add `defer destroy_req_arena`, block `cross-site` POST with `403`, and extract `:game` after `/api/v1/scores/`.", alloc), true

	case "m25-json-contracts":
		if data.http_status == 400 && data.error_code == "invalid_json" {
			push_reaction(
				list,
				"malformed_json_jam",
				"quirk",
				"400 INVALID_JSON Stamp!",
				"Thump! `json.unmarshal(...) or_return` caught the broken `{score: NaN` syntax and stamped `400 invalid_json` with 0 leaks!",
				"malformed_json_jam",
				alloc,
			)
			return false, strings.clone("Broken JSON cleanly stamped `400 invalid_json`! Clear `DEMO_PAYLOAD :: \"\"` to finish.", alloc), true
		}
		if data.http_status == 422 || data.error_code == "cheat_unblocked" {
			push_reaction(
				list,
				"cheat_score_422",
				"quirk",
				"422 Validation Calipers Snapped!",
				"SNAP! Cheat scores outside `0..=1_000_000` (or invalid player/game) must trigger `Validation_Error` -> `422 validation_failed`!",
				"cheat_score_422",
				alloc,
			)
			if data.error_code == "cheat_unblocked" {
				return false, strings.clone("999M cheat score slipped through as 200! Validate `player`, `game`, and `score` in `parse_score_strict` -> 422.", alloc), true
			}
			return false, strings.clone("Validation calipers caught the 999M cheat score with `422 validation_failed`! Clear `DEMO_PAYLOAD :: \"\"` to finish.", alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Typed JSON Assay Scales Verified!",
				"`union #shared_nil` + `or_return` cleanly separated `200 ok`, `400 invalid_json`, and `422 validation_failed` with 0 leaks!",
				"json_pass",
				alloc,
			)
			return true, strings.clone("All 200/400/422 JSON contract envelopes verified with 0 leaked bytes!", alloc), true
		}
		return false, strings.clone("Validate `len(player) in 2..=24`, `game` in `{\"catbot86\",\"brass_bastion\"}`, and `score in 0..=1_000_000`.", alloc), true

	case "m26-auth-ratelimit":
		if !data.constant_time_ok || !data.hmac_valid {
			push_reaction(
				list,
				"timing_leak_warn",
				"quirk",
				"401 HMAC Padlock / Timing Check!",
				"Click! Either the forged key tripped `401 UNAUTHORIZED` in constant time, or `hmac.sum` needs `(msg, key)` order + `crypto.compare_constant_time(...) == 1`!",
				"timing_leak_warn",
				alloc,
			)
			if !data.constant_time_ok {
				return false, strings.clone("Use `hmac.sum(.SHA256, mac[:], msg, key)` (msg FIRST!) and `crypto.compare_constant_time(mac[:], provided) == 1`!", alloc), true
			}
			return false, strings.clone("Forged HMAC key rejected `401` in constant time! Flip `USE_BAD_KEY :: false` to pass.", alloc), true
		}
		if data.rate_limited == 0 {
			return false, strings.clone("Token bucket never returned 429! Guard with `sync.guard(&b.mu)` and reject when `b.tokens < 1.0` with `retry_after_sec >= 1`.", alloc), true
		}
		if data.ok && data.rate_limited >= 7 {
			push_reaction(
				list,
				"rate_limit_burst",
				"quirk",
				"429 Retry-After Burst Throttled!",
				fmt.tprintf("Clink! Burst emptied the cap-5 brass token bucket and stamped `429 Retry-After: %ds` on %d excess requests!", data.retry_after_sec, data.rate_limited),
				"rate_limit_burst",
				alloc,
			)
			return true, fmt.aprintf("Constant-time HMAC passed and Token Bucket throttled %d burst requests with `429 Retry-After: %ds`!", data.rate_limited, data.retry_after_sec, allocator = alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"HMAC-SHA256 & Token Bucket Armed!",
				fmt.tprintf("Constant-time HMAC verified (`(msg, key)` order) and mutex Token Bucket stamped `429 Retry-After: %ds` cleanly with 0 leaks!", data.retry_after_sec),
				"auth_pass",
				alloc,
			)
			return true, fmt.aprintf("Constant-time HMAC-SHA256 & thread-safe 429 Token Bucket (%d throttled) passed with 0 leaks!", data.rate_limited, allocator = alloc), true
		}
		return false, strings.clone("Verify `hmac.sum(.SHA256, mac[:], msg, key)`, `compare_constant_time == 1`, and mutex `Token_Bucket` 429 + `Retry-After`.", alloc), true

	case "m27-prod-ops":
		if !data.drained_cleanly {
			push_reaction(
				list,
				"drain_502_hazard",
				"quirk",
				"502 Bad Gateway Drain Hazard!",
				"ALARM! `/readyz` kept returning `200` while `ops.draining` was true — return `503` on `/readyz` when `sync.atomic_load(&ops.draining)` is true!",
				"drain_502_hazard",
				alloc,
			)
			return false, strings.clone("`/readyz` returned 200 during shutdown! Flip `/readyz` to `503` when `sync.atomic_load(&ops.draining)` is true.", alloc), true
		}
		if data.metrics_requests == 0 {
			push_reaction(
				list,
				"metrics_flatline",
				"quirk",
				"Prometheus `/metrics` Flatline!",
				"The Prometheus needle is stuck at `0`! Increment `_ = sync.atomic_add(&ops.requests_total, 1)` on every incoming request.",
				"metrics_flatline",
				alloc,
			)
			return false, strings.clone("`/metrics` stayed at 0! Increment `sync.atomic_add(&ops.requests_total, 1)` inside `route_ops_endpoint`.", alloc), true
		}
		if data.ok {
			push_reaction(
				list,
				"clean_pass",
				"pass",
				"Act V Complete · Production Odin REST Server Ready!",
				fmt.tprintf("Live ephemeral server on `127.0.0.1:%d` passed `/healthz`, `/readyz` 200->503 drain, `/metrics` (%d reqs), and 0 leaks! Explore `rest-api-starter/` & Act V Blueprints!", data.ephemeral_port, data.metrics_requests),
				"ops_pass",
				alloc,
			)
			return true, fmt.aprintf("Ephemeral `:0` server (port %d) passed `/healthz`, `/readyz` 503 drain, `/metrics` (%d reqs), 0 leaks!", data.ephemeral_port, data.metrics_requests, allocator = alloc), true
		}
		return false, strings.clone("Increment `ops.requests_total` atomically and return `503` from `/readyz` when `ops.draining` is true.", alloc), true
	}

	return false, "", false
}
