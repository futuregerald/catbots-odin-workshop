package workshop_server

Blueprint_Project :: struct {
	id:          string   `json:"id"`,
	title:       string   `json:"title"`,
	minutes:     int      `json:"minutes"`,
	difficulty:  string   `json:"difficulty"`,
	starter_dir: string   `json:"starterDir"`,
	pitch:       string   `json:"pitch"`,
	steps:       []string `json:"steps"`,
	verify_cmd:  string   `json:"verifyCmd"`,
}

Act_Blueprint :: struct {
	act:               int                 `json:"act"`,
	act_title:         string              `json:"actTitle"`,
	unlock_mission_id: string              `json:"unlockMissionId"`,
	kenji_congrats:    string              `json:"kenjiCongrats"`,
	projects:          []Blueprint_Project `json:"projects"`,
}

@(rodata)
ACT_BLUEPRINTS := [5]Act_Blueprint{
	{
		act               = 1,
		act_title         = "Act I · Brass Fundamentals",
		unlock_mission_id = "m6-tubes",
		kenji_congrats    = "Act I complete! You've mastered Odin syntax, pointers, slices, defer, Tracking_Allocator, and error handling. Try building one of these standalone CLI tools from scratch!",
		projects          = {
			{
				id          = "bp-act1-inventory",
				title       = "Workshop CLI Inventory Tool",
				minutes     = 20,
				difficulty  = "Warmup",
				starter_dir = "exercises/",
				pitch       = "Build a CLI gear tracker using `os.args`, `[dynamic]Part`, and `core:encoding/json` save/load with 0 leaks.",
				steps       = {
					"Define `Part :: struct { name: string, qty: int, weight: f32 }` and parse `os.args` for `add` / `list`.",
					"Load `inventory.json` with `os.read_entire_file` + `json.unmarshal`, freeing buffers via `defer delete`.",
					"Wrap `main` in `mem.Tracking_Allocator` under `when ODIN_DEBUG` and confirm `0` leaks on exit.",
				},
				verify_cmd  = "odin run exercises/inventory -debug -- add brass_gear 4",
			},
			{
				id          = "bp-act1-csv-sorter",
				title       = "CSV Brass Parts Sorter",
				minutes     = 25,
				difficulty  = "Builder",
				starter_dir = "exercises/",
				pitch       = "Stream CSV lines with `strings.split_lines_iterator`, price items via an enumerated `[Part_Kind]int` table, and sort with `slice.sort_by`.",
				steps       = {
					"Declare `Part_Kind :: enum { Cog, Spring, Tube }` and `[Part_Kind]int` price lookup table.",
					"Split each CSV line using `strings.split_lines_iterator` and `strconv.parse_int` without extra allocations.",
					"Sort parsed rows by total value descending with `slice.sort_by` and print a formatted table.",
				},
				verify_cmd  = "odin test exercises/csv_sorter -debug -strict-style -vet",
			},
			{
				id          = "bp-act1-log-tail",
				title       = "Zero-Leak Log Tail & Filter",
				minutes     = 30,
				difficulty  = "Boss",
				starter_dir = "exercises/",
				pitch       = "Scan log files with `context.temp_allocator`, `union #shared_nil`, and `or_return` error propagation.",
				steps       = {
					"Create `Scan_Error :: union #shared_nil { os.Error, Parse_Error }` and propagate errors cleanly via `or_return`.",
					"Filter matching log lines using `context.temp_allocator` and flush with `defer free_all(context.temp_allocator)`.",
					"Add a `@(test)` verifying missing files return a typed error with `0` leaked bytes.",
				},
				verify_cmd  = "odin test exercises/log_tail -debug -strict-style -vet",
			},
		},
	},
	{
		act               = 2,
		act_title         = "Act II · Raylib Platformer",
		unlock_mission_id = "m12-finale",
		kenji_congrats    = "Act II complete! Catbot '86 is alive on your desktop. Extend `starter-project/` with pro platformer game feel!",
		projects          = {
			{
				id          = "bp-act2-coyote",
				title       = "Coyote Time & Jump Buffering",
				minutes     = 20,
				difficulty  = "Warmup",
				starter_dir = "starter-project/",
				pitch       = "Add `coyote_t` (0.10s grace after walking off a ledge) and `jump_buf_t` (0.12s pre-land press) to `starter-project/game.odin`.",
				steps       = {
					"Add `coyote_t, jump_buf_t: f32` fields to `Player` in `starter-project/game.odin`.",
					"Refill `coyote_t = 0.10` while `.Grounded in flags`, tick both timers down by `dt`, and trigger jump when both are active.",
					"Add a `@(test)` in `starter-project/game_test.odin` proving a late ledge jump still fires cleanly.",
				},
				verify_cmd  = "odin test starter-project -debug -strict-style -vet",
			},
			{
				id          = "bp-act2-moving-plats",
				title       = "Moving Brass Platforms & One-Way Ledges",
				minutes     = 35,
				difficulty  = "Builder",
				starter_dir = "starter-project/",
				pitch       = "Introduce `Platform_Kind :: enum { Solid, One_Way, Moving }` and swept AABB carry velocity.",
				steps       = {
					"Extend `Rect` or wrap `Platform :: struct { box: Rect, kind: Platform_Kind, vx: f32 }` in `starter-project/game.odin`.",
					"Allow jumping upward through `.One_Way` ledges while landing cleanly from above.",
					"Carry Catbot horizontally by `plat.vx * dt` while standing on a `.Moving` platform.",
				},
				verify_cmd  = "odin run starter-project -debug",
			},
			{
				id          = "bp-act2-editor-slots",
				title       = "Save/Load Custom Level Editor Slots",
				minutes     = 45,
				difficulty  = "Boss",
				starter_dir = "starter-project/",
				pitch       = "Persist F2-placed platforms into numbered JSON slots and trigger `#soa` brass dust puffs on landing.",
				steps       = {
					"Bind `F5` (save) and `F9` (load) to `save_level_json` / `load_level_json` inside `starter-project/main.odin`.",
					"Emit 8 `#soa` dust sparks via `queue_spark_burst` whenever Catbot transitions from airborne to `.Grounded`.",
					"Verify save/load round-trip leaves `0` leaks in `starter-project/game_test.odin`.",
				},
				verify_cmd  = "odin test starter-project -debug -strict-style -vet",
			},
		},
	},
	{
		act               = 3,
		act_title         = "Act III · Brass Bastion Tower Defense",
		unlock_mission_id = "m17-game-testing",
		kenji_congrats    = "Act III complete! Your Aseprite-powered Brass Bastion defends the workshop cleanly with 0 leaks and ASan green. Level up `tower-defense-starter/`!",
		projects          = {
			{
				id          = "bp-act3-chain-tesla",
				title       = "Frost Slow & Chain-Lightning Tesla Arcs",
				minutes     = 25,
				difficulty  = "Warmup",
				starter_dir = "tower-defense-starter/",
				pitch       = "Make Tesla hits arc to up to 2 nearby creeps and draw crisp emerald lightning bolts between targets.",
				steps       = {
					"Add a `chain_jumps: int` field to `Tower_Spec` in `tower-defense-starter/game.odin` (`2` for `.Tesla`).",
					"On Tesla missile impact in `detonate_missile`, scan `w.creeps` for the closest unhit creep within `72px` and deal 60% arc damage.",
					"Add a `@(test)` verifying chain lightning never hits dead or recycled stale-handle slots.",
				},
				verify_cmd  = "odin test tower-defense-starter -debug -strict-style -vet",
			},
			{
				id          = "bp-act3-dual-lane",
				title       = "Multi-Spawn Dual-Lane Flow Field",
				minutes     = 35,
				difficulty  = "Builder",
				starter_dir = "tower-defense-starter/",
				pitch       = "Seed reverse BFS from 2 Bastion exits simultaneously and toggle a live `F3` flow-arrow debug overlay.",
				steps       = {
					"Update `build_flow_field` in `tower-defense-starter/grid.odin` to accept `exits: []Coord` and enqueue all exits at distance `0`.",
					"Update `can_place_tower` so BOTH spawns must retain `dist >= 0` before allowing a tower.",
					"Draw small brass directional arrows in `main.odin` when `F3` toggles debug overlay.",
				},
				verify_cmd  = "odin run tower-defense-starter -debug",
			},
			{
				id          = "bp-act3-boss-fuzz",
				title       = "Custom Aseprite Boss Creep + OOM Fuzz Test",
				minutes     = 45,
				difficulty  = "Boss",
				starter_dir = "tower-defense-starter/",
				pitch       = "Add a crowned `boss_walk` Aseprite tag in `tools/gen_aseprite_sheets.py` and fuzz `Failing_Allocator` across every allocation point.",
				steps       = {
					"Extend `tools/gen_aseprite_sheets.py` with a 2-frame `boss_walk` tag and regenerate both asset directories.",
					"Spawn a high-HP boss creep every 5th wave using the new tag in `tower-defense-starter/game.odin`.",
					"Loop `fail_after` from `0` to `4` in `game_test.odin` proving zero leaks at every single OOM injection point.",
				},
				verify_cmd  = "odin test tower-defense-starter -debug -sanitize:address",
			},
		},
	},
	{
		act               = 4,
		act_title         = "Act IV · Concurrency Mastery",
		unlock_mission_id = "m22-deadlock-backpressure",
		kenji_congrats    = "Act IV complete! You can tame threads, channels, worker pools, atomics, lock ordering, and backpressure without deadlocks or leaks.",
		projects          = {
			{
				id          = "bp-act4-par-wc",
				title       = "Parallel Directory Line & Token Counter",
				minutes     = 20,
				difficulty  = "Warmup",
				starter_dir = "exercises/",
				pitch       = "Fan out file paths across `thread.Pool`, give each worker its own `virtual.Arena`, and fan results into a typed channel.",
				steps       = {
					"Guard `worker_count <= 0`, initialize `thread.Pool`, and enqueue one task per `.odin` file.",
					"Initialize and `defer virtual.arena_destroy` a local `virtual.Arena` inside each worker task.",
					"Collect `File_Stats` via `chan.Chan(File_Stats)` and verify `0` leaks under `odin test -debug -sanitize:address`.",
				},
				verify_cmd  = "odin test exercises/par_wc -debug -sanitize:address",
			},
			{
				id          = "bp-act4-spsc-ring",
				title       = "Lock-Free Ring Telemetry Bus",
				minutes     = 35,
				difficulty  = "Builder",
				starter_dir = "exercises/",
				pitch       = "Build a fixed-size SPSC ring buffer using `sync.atomic_load` / `sync.atomic_store` and verify throughput under ASan.",
				steps       = {
					"Define `Ring_Bus :: struct { slots: [256]Event, head: u64, tail: u64 }` with power-of-two masking.",
					"Implement non-blocking `try_push` and `try_pop` using atomic head/tail indices without mutex locks.",
					"Stress-test 100,000 events across a producer + consumer thread with `sync.Barrier` start alignment.",
				},
				verify_cmd  = "odin test exercises/ring_bus -debug -sanitize:address",
			},
			{
				id          = "bp-act4-priority-shed",
				title       = "Bounded Priority Job Scheduler with 503 Shedding",
				minutes     = 45,
				difficulty  = "Boss",
				starter_dir = "exercises/",
				pitch       = "Combine high/low priority `chan.try_send` queues with cooperative atomic `SIGTERM` draining.",
				steps       = {
					"Create bounded `high_q` and `low_q` channels; reject overflow immediately via `chan.try_send` returning `503`.",
					"Have workers check `chan.try_recv(high_rx)` first before pulling from `low_rx`.",
					"Flip atomic `draining` flag, close both queues cleanly, wait with `wait_group_wait_with_timeout`, and assert `0` leaks.",
				},
				verify_cmd  = "odin test exercises/priority_sched -debug -strict-style -vet",
			},
		},
	},
	{
		act               = 5,
		act_title         = "Act V · Production REST API",
		unlock_mission_id = "m27-prod-ops",
		kenji_congrats    = "Act V complete! You built a hardened, constant-time HMAC, rate-limited, Prometheus-instrumented REST API in pure Odin. Ship it!",
		projects          = {
			{
				id          = "bp-act5-live-scores",
				title       = "Wire Catbot '86 / Brass Bastion Live Score Submit",
				minutes     = 25,
				difficulty  = "Warmup",
				starter_dir = "rest-api-starter/",
				pitch       = "Sign game-over scores with `core:crypto/hmac` and `POST /api/v1/scores` directly from either starter game.",
				steps       = {
					"Compute `hmac.sum(.SHA256, mac[:], body, secret)` and hex-encode `X-Signature`.",
					"Dial `127.0.0.1:8080` via `core:net` on a background thread so gameplay never stalls.",
					"Confirm the new high score appears in `GET /api/v1/scores?game=brass_bastion`.",
				},
				verify_cmd  = "odin test rest-api-starter -debug -strict-style -vet",
			},
			{
				id          = "bp-act5-histograms",
				title       = "Sliding-Window Per-Route Rate Limiter & /metrics Histograms",
				minutes     = 35,
				difficulty  = "Builder",
				starter_dir = "rest-api-starter/",
				pitch       = "Extend `rest-api-starter/auth.odin` with per-route buckets and export latency histogram buckets on `/metrics`.",
				steps       = {
					"Key token buckets by `fmt.tprintf(\"%s:%s\", client_ip, route)` inside `rest-api-starter/auth.odin`.",
					"Record request latency in atomic microsecond buckets (`<1ms`, `<5ms`, `<25ms`, `+Inf`).",
					"Verify Prometheus `/metrics` output and `429 Retry-After` behavior in `rest-api-starter/api_test.odin`.",
				},
				verify_cmd  = "odin test rest-api-starter -debug -sanitize:address",
			},
			{
				id          = "bp-act5-sqlite-ffi",
				title       = "Swap JSON Store to SQLite via Odin C FFI",
				minutes     = 45,
				difficulty  = "Boss",
				starter_dir = "rest-api-starter/",
				pitch       = "Bind `sqlite3_open` / `sqlite3_exec` via `foreign import` behind `store.odin`'s interface and keep `:0` tests green.",
				steps       = {
					"Declare `foreign import sqlite \"system:sqlite3\"` with typed C procs for `sqlite3_open`, `sqlite3_prepare_v2`, and `sqlite3_step`.",
					"Implement `store_add_score` and `store_list_scores` backed by a `scores(game, player, score, created_at)` table.",
					"Run the full `:0` ephemeral HTTP integration suite against an in-memory `:memory:` SQLite DB with `0` leaks.",
				},
				verify_cmd  = "odin test rest-api-starter -debug -strict-style -vet",
			},
		},
	},
}

get_all_blueprints :: proc() -> []Act_Blueprint {
	return ACT_BLUEPRINTS[:]
}
