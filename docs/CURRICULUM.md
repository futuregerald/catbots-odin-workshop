# Curriculum Deep Dive — Catbot's Odin Workshop

Catbot's Odin Workshop teaches idiomatic modern **Odin (`dev-2026-12`)** from line 0 through **`vendor:raylib`** 2D games, **Aseprite** pixel-art pipelines, **multi-threaded concurrency**, and a **deployable pure-Odin REST API server** across **27 bite-sized missions** (`8–15 min` each), **15 End-of-Act "Build It Yourself" Blueprints**, and **4 standalone projects**.

---

## Pedagogical Principles

1. **Zero-forward-reference ordering & guided line-by-line walkthrough (Line 0 upward):** Every concept builds strictly on what the learner has already touched. Mission 1 explains every token of a 4-line Odin file (`package main`, `import "core:fmt"`, `main :: proc()`, `fmt.println(...)`) before introducing variables, loops, or pointers. Every mission (`M1–M27`) auto-starts on **Line 1/N** of Kenji's guided walkthrough (`← Prev · Line 1/N · Next → · Goal`) with an always-visible **GOAL** strip pairing each line with its bench toy and plain-English explanation.
2. **Always-on Beginner Reference (66-Term Field Manual + Clickable Term Explainers):** Learners never have to guess what `f32`, `proc`, `^T`, `defer`, `#soa`, `#load`, `chan`, `sync.guard`, or `hmac` mean:
   - **Key Terms row:** Every mission surfaces 5–7 curated brass term pills (`MISSION_TERMS` in `web/glossary.js`) right inside Kenji's strip.
   - **Clickable inline Odin chips (`.term-inline`):** Code terms inside Kenji's prose and compiler tips resolve automatically via `resolveInlineTermId` and open the anchored **Brass Term Explainer** overlay — showing plain-English meaning, valid values & inputs, a copyable real Odin snippet, a common gotcha, mission cross-links, and an official `odin-lang.org` docs link.
   - **Searchable Odin Beginner's Field Manual (`G`):** Houses **66 beginner-zero entries** across **9 topic categories** (`Basics`, `Types`, `Procedures`, `Loops`, `Memory`, `Data`, `Raylib`, `Concurrency`, `REST API`, plus `All`), searchable by keyword, Odin symbol, or mission number (`M1`–`M27`).
3. **Physical toys unlock only when taught:** The Brass Diorama stage never dumps abstract syntax tables or future concepts onto the screen. RAM cubbies appear when learning `::` vs `:=`, vacuum tubes appear for allocators, Aseprite sprites & BFS tiles appear in Act III, multi-arm synchronization & pneumatic channels appear in Act IV, and HTTP framing/router/auth/metrics consoles appear in Act V.
4. **Real Odin compiler diagnostics with Kenji translations:** User code is compiled with the real local `odin` binary (`odin build -debug`). Temporary directory prefixes (including macOS `/private/var/...` aliases) are stripped cleanly, error locations pin straight to the editor gutter, and `friendly_compiler_tip` in `server/telemetry.odin` translates common Go/JS/C habits into clear Odin guidance.
5. **Open-ended behavioral verification (never string matching):** Every mission runs your compiled binary inside a behavioral Odin harness (`Mode A`, `Mode B`, or `Mode C`) checking **observed runtime behavior**, never source-code regexes.
6. **Failure as comedy:** Extreme or buggy inputs are rewarded with custom stage animations, synthesized Web Audio foley, Kenji commentary, and persistent **Workshop Quirk** discoveries (auto-saved in browser `localStorage` under `odin_lab_state_v1`) rather than sterile red `FAIL` banners.

---

## Behavioral Harness Modes

The sandbox builder (`build_mission_sandbox_files` in `server/missions.odin`, dispatching into `missions_act1_2.odin`, `missions_act3_td.odin`, `missions_act4_concurrency.odin`, and `missions_act5_rest.odin`) pairs your `user.odin` with a mission harness and a cryptographic 16-hex-char per-run nonce (`@@CATBOT_EVENT_<nonce> <json>`):

| Mode | Enum Value | Missions | How It Works |
|---|---|---|---|
| **Mode A** | `Standalone_Main` | `M1` | You write `main :: proc()`. `bench_fini.odin` attaches an `@(fini)` procedure that emits the nonced telemetry event after `main` exits, and the evaluator inspects your clean `stdout`. |
| **Mode B** | `Bench_State_Fini` | `M4`, `M7` | You write `main :: proc()` against shared package-level state (`bench_state.odin` declares `Cat` and `cat` in `M4`; `./mock_rl` provides headless Raylib state in `M7`). `bench_fini.odin` runs at `@(fini)` — using Odin's runtime `type_info_of(type_of(heal))` reflection in `M4` to distinguish `^Cat` pointer wiring from return-by-value solutions. |
| **Mode C** | `Tracking_Harness` | `M2`, `M3`, `M5`, `M6`, `M8–M27` | You implement specific Odin procedures without defining `main`. `bench_main.odin` drives your procedures with test cases, dual `mem.Tracking_Allocator` wrappers, mock Raylib probes, real threads/channels/atomics, or loopback `:0` HTTP sockets and emits nonced JSON telemetry. |

> **Mock `vendor:raylib` in `M7–M10`, `M14`, `M16`:** When `mission.uses_mock_rl` is `true`, the sandbox stages a pure-Odin headless `mock_rl/raylib.odin` package (including `LoadImageFromMemory`, `LoadTextureFromImage`, `SetTextureFilter(.POINT)`, `DrawTexturePro`, and `GetScreenToWorld2D`) and rewrites `import rl "vendor:raylib"` to `import rl "./mock_rl"` inside the temporary build directory. Clicking **Launch Raylib** or **Launch Tower Defense** always builds and runs the real bundled `vendor:raylib`.

---

## Act I: Pure Odin on the Brass Bench (`M1–M6`)

- **M1 · Wake Up, Catbot! (`m1-wake`, `main.odin`, 8 min):** `package main`, `import "core:fmt"`, `main :: proc()`, `fmt.println`. Toy: `wake_bench`.
- **M2 · Wooden RAM Cubbies (`m2-cubbies`, `cubbies.odin`, 10 min):** `::` constants vs `:=` variables, guaranteed zero-init, explicit `f32(...)` casts, named multi-value return. Toy: `ram_cubbies`.
- **M3 · The Brass Gear Conveyor (`m3-conveyor`, `conveyor.odin`, 10 min):** Single `for` keyword, half-open `0 ..< len(s)`, inclusive `..=` range `switch` with automatic break. Toy: `gear_conveyor`.
- **M4 · Photocopy vs. Brass Wire (`m4-wire`, `wire.odin`, 12 min):** Value copies vs `^T` pointers, `&cat`, struct auto-deref `c.hp`, runtime `type_info_of` reflection in harness. Toy: `photocopy_wire`.
- **M5 · Coin Tray & Pointer Loops (`m5-slices`, `coins.odin`, 12 min):** `struct`, `enum`, `[Coin_Kind]int` enumerated arrays, slices `[]Coin`, `for &coin`, `fmt.ctprintf` on `context.temp_allocator`. Toy: `coin_tray`.
- **M6 · Vacuum Tubes & Zero Leaks (`m6-tubes`, `tubes.odin`, 15 min):** `[dynamic]T`, `map`, `or_else`, lexical `defer`, modern `core:os` + JSON, `union #shared_nil`, `or_return`, dual `Tracking_Allocator` (`0 B` heap & temp leaks). Toy: `vacuum_tubes`.

---

## Act II: Plugging In `vendor:raylib` (`M7–M12`)

- **M7 · Raylib 60 FPS Cartridge Window (`m7-window`, `window.odin`, 10 min):** `import rl "vendor:raylib"`, `InitWindow`, `defer rl.CloseWindow()`, `BeginDrawing`/`EndDrawing`. Toy: `raylib_window`.
- **M8 · Jump Arcs & The Desk Lamp (`m8-physics`, `physics.odin`, 12 min):** Screen-space Y-down physics (`JUMP_VEL < 0`, `GRAVITY > 0`), clamped `dt := min(raw_dt, 0.05)`, `.SPACE` dot-inference, live playable canvas + desktop **Launch Raylib** tuning sync. Toy: `raylib_physics`.
- **M9 · Zoetrope Sprite Slicing (`m9-sprites`, `sprites.odin`, 12 min):** `rl.DrawTexturePro`, `srcrec`/`dstrec`/`origin`, negative `srcrec.width` horizontal mirror. Toy: `zoetrope_sprites`.
- **M10 · Camera2D & Reverse Erase (`m10-camera`, `camera.odin`, 12 min):** `rl.Camera2D`, `rl.GetScreenToWorld2D`, `#reverse for` + O(1) `unordered_remove`. Toy: `camera_editor`.
- **M11 · Arenas & The Implicit Context (`m11-arena`, `arena.odin`, 15 min):** `core:mem/virtual` growing `Arena`, `defer virtual.arena_destroy`, `context.temp_allocator` + `free_all`. Toy: `arena_tubes`.
- **M12 · Grand Brass Cartridge Finale (`m12-finale`, `finale.odin`, 15 min):** Exhaustive `union #no_nil`, `distinct u32` IDs, `bit_set`, `#soa[N]T`, `[dynamic; 16]T`, `when ODIN_DEBUG`, generational `{idx, gen}` handles. Toy: `grand_finale`.

---

## Act III: Brass Bastion Tower Defense (`M13–M17`)

- **M13 · Flow-Field Pathfinding AI (`m13-pathfinding`, `pathfinding.odin`, 14 min):**
  - **Concepts:** 2D `[ROWS][COLS]Tile` grid, fixed-capacity ring/array reverse BFS queue seeded from `EXIT_COORD`, and speculative placement validation (`can_place_tower`) that rejects choke points without mutating the grid.
  - **Toy (`td_flow_grid`):** Interactive tile grid with distance heatmap arrows, clockwork creep march, and red barrier rollback animation on choke attempts.
- **M14 · Aseprite Sheets & Targeting AI (`m14-aseprite-towers`, `towers.odin`, 15 min):**
  - **Concepts:** Compile-time `#load` of Aseprite `.png` + `.json` sprite sheets (`tools/gen_aseprite_sheets.py`), parsing `frameTags` (`forward` & `pingpong` directions), `rl.SetTextureFilter(tex, .POINT)` crisp pixel art, `[Tower_Kind]Tower_Spec` enumerated lookup tables, and `.First` / `.Closest` / `.Strongest` targeting AI.
  - **Toy (`td_aseprite_towers`):** Renders real `web/assets/{clockwork_creep,brass_towers,fx_sparks}.png` frames driven by their Aseprite JSON metadata with range rings and live target reticles.
- **M15 · Missiles, Splash AoE & Slot Churn (`m15-projectiles-handles`, `projectiles.odin`, 14 min):**
  - **Concepts:** Generational `{idx, gen}` homing handles under wave slot churn (preventing ABA missile hijacks), splash AoE radius damage, and `#soa[MAX_SPARKS]Hit_Spark` impact bursts.
  - **Toy (`td_projectiles`):** Brass cannon & Tesla volleys firing across the grid with live ABA slot-reuse hazard indicator and `#soa` spark trails.
- **M16 · Economy, Upgrades & Launch TD (`m16-economy-upgrades`, `economy.odin`, 14 min):**
  - **Concepts:** `rl.GetScreenToWorld2D` tile snapping, exhaustive `union #no_nil` tower upgrade tiers (`Tier_Base` → `Tier_Mk2` → `Tier_Overclock`), non-negative gold guards, and 1-click **Launch Tower Defense** (`POST /api/launch-tower-defense`) syncing `START_GOLD`, `WAVE_SPEED`, and `TOWER_RANGE`.
  - **Toy (`td_economy`):** Brass vault ledger, upgrade anvil, and live desktop TD launch preview.
- **M17 · Odin Game Testing & OOM Injection (`m17-game-testing`, `td_tests.odin`, 15 min):**
  - **Concepts:** Table-driven `@(test)` suites, `mem.Tracking_Allocator` zero-leak wave reset verification, custom `Failing_Allocator` OOM fault injection, and AddressSanitizer (`odin test -debug -sanitize:address`).
  - **Toy (`td_testing`):** Brass QA test bench with OOM breaker switch, leak gauge, and ASan pass lamps.

---

## Act IV: Concurrency Mastery (`M18–M22`)

- **M18 · Threads & Mutex Guards (`m18-threads-mutex`, `robot_arms.odin`, 14 min):**
  - **Concepts:** `core:thread` (`thread.create_and_start_with_poly_data`, `thread.join`, `thread.destroy`), `sync.Mutex`, and lexical `sync.guard(&mu)` eliminating torn increments.
  - **Toy (`conc_arms_mutex`):** Twin brass robot arms contending on a shared workshop counter behind a brass mutex gate.
- **M19 · Typed Channels & Pipelines (`m19-channels`, `pneumatic_tubes.odin`, 14 min):**
  - **Concepts:** `core:sync/chan` buffered channels, directional views (`chan.as_send` / `chan.as_recv`), `for item in chan.recv(rx)` fan-out, and deterministic `chan.close(ch)` + `chan.destroy(ch)` lifecycle.
  - **Toy (`conc_channels`):** Pressurized brass pneumatic tubes routing capsules between producer and consumer stations.
- **M20 · Worker Pool & Fan-Out / Fan-In (`m20-worker-pool`, `sorting_manifold.odin`, 15 min):**
  - **Concepts:** `thread.Pool` initialization & shutdown, `sync.Wait_Group`, per-worker `virtual.Arena` (eliminating cross-thread allocator contention and leaks), and guarding `worker_count <= 0`.
  - **Toy (`conc_worker_pool`):** Multi-lane brass sorting manifold fanning jobs across isolated arena workers.
- **M21 · Atomics, CAS & SIGTERM Drain (`m21-atomics-shutdown`, `atomics_valve.odin`, 15 min):**
  - **Concepts:** Lock-free `sync.atomic_load` / `atomic_store` / `atomic_add` (highlighting Odin's return of the **previous** value!), `sync.atomic_compare_exchange_strong` CAS loops, and cooperative atomic `SIGTERM` draining.
  - **Toy (`conc_atomics`):** Brass pressure valve, CAS spinner dial, and graceful drain shutter.
- **M22 · Deadlocks, Backpressure & ASan (`m22-deadlock-backpressure`, `deadlock_guard.odin`, 15 min):**
  - **Concepts:** Canonical lock ordering (preventing AB/BA deadlocks), non-blocking `chan.try_send` for `503` backpressure load shedding, `sync.Barrier` start synchronization, and `sync.wait_group_wait_with_timeout`.
  - **Toy (`conc_deadlock_bp`):** Interlocking brass gear vaults with overflow `503` relief chute and deadlock watchdog.

---

## Act V: Production REST API Server (`M23–M27`)

- **M23 · Hardened HTTP/1.1 Framing (`m23-http-framing`, `http_framing.odin`, 14 min):**
  - **Concepts:** Bounded HTTP/1.1 parsing: 16 KiB header limit (`431`), 64 KiB body limit (`413`), HTTP request-smuggling rejection (`Transfer-Encoding` and duplicate `Content-Length` → `400`), and slowloris receive deadlines.
  - **Toy (`rest_framing`):** Brass telegraph intake gate inspecting raw wire frames with red smuggling alarm shutters.
- **M24 · Router, Middleware & Request Arena (`m24-router-arena`, `router_middleware.odin`, 14 min):**
  - **Concepts:** Path parameter extraction (`/api/v1/scores/:game`), `X-Request-Id` correlation headers, structured `core:log`, `Sec-Fetch-Site: cross-site` CSRF defense (`403`), and zero-leak per-request `virtual.Arena` teardown.
  - **Toy (`rest_router`):** Brass pneumatic switchboard routing requests through middleware rings into ephemeral request arenas.
- **M25 · Typed JSON Contracts & Envelopes (`m25-json-contracts`, `contracts.odin`, 14 min):**
  - **Concepts:** `core:encoding/json` typed structs, `union #shared_nil` + `or_return` error envelopes, distinguishing `400 invalid_json` (malformed syntax) from `422 validation_failed` (domain bounds violations).
  - **Toy (`rest_json`):** Hollerith schema punch-card validator sorting valid scores from `400`/`422` rejects.
- **M26 · HMAC Auth & Token-Bucket Limiter (`m26-auth-ratelimit`, `auth_ratelimit.odin`, 15 min):**
  - **Concepts:** `core:crypto/hmac` (`hmac.sum(.SHA256, dst[:], msg, key)`), timing-safe verification (`crypto.compare_constant_time(...) == 1`), `sync.Mutex` per-client Token Bucket (`429 Too Many Requests` + `Retry-After`), and atomic temp-file + `os.rename` persistence.
  - **Toy (`rest_auth_rl`):** Brass cryptographic wax-seal comparator paired with a refillable token-bucket pressure gauge.
- **M27 · Prod Ops, Drain & Ephemeral `:0` Tests (`m27-prod-ops`, `prod_ops.odin`, 15 min):**
  - **Concepts:** `/healthz` liveness, `/readyz` readiness (`200 → 503` during graceful shutdown drain), lock-free atomic Prometheus `/metrics`, and real loopback `:0` ephemeral-port TCP integration testing.
  - **Toy (`rest_prod_ops`):** Full brass operations dashboard with live `/healthz`, `/readyz`, `/metrics` dials and loopback `:0` probe indicator.

---

## End-of-Act "Build It Yourself" Blueprints (15 Projects)

Served via `GET /api/missions` (`blueprints[]`, defined in `server/blueprints.odin`) and displayed in the **Mission Map (`M`)** drawer, each Act unlocks 3 standalone projects (`Warmup`, `Builder`, `Boss`) with step-by-step checklists and copyable `odin` verification commands:

| Act | Unlocked At | Blueprint Projects |
|---|---|---|
| **Act I · Brass Fundamentals** | `M6` | 1. Workshop CLI Inventory Tool (`20m`) · 2. CSV Brass Parts Sorter (`25m`) · 3. Zero-Leak Log Tail & Filter (`30m`) |
| **Act II · Raylib Platformer** | `M12` | 1. Coyote Time & Jump Buffering (`20m`) · 2. Moving Brass Platforms & One-Way Ledges (`35m`) · 3. Save/Load Custom Level Editor Slots (`45m`) |
| **Act III · Brass Bastion TD** | `M17` | 1. Frost Slow & Chain-Lightning Tesla Arcs (`25m`) · 2. Multi-Spawn Dual-Lane Flow Field (`35m`) · 3. Custom Aseprite Boss Creep + OOM Fuzz Test (`45m`) |
| **Act IV · Concurrency Mastery** | `M22` | 1. Parallel Directory Line & Token Counter (`20m`) · 2. Lock-Free Ring Telemetry Bus (`35m`) · 3. Bounded Priority Job Scheduler with 503 Shedding (`45m`) |
| **Act V · Production REST API** | `M27` | 1. Wire Catbot '86 / Brass Bastion Live Score Submit (`25m`) · 2. Sliding-Window Per-Route Rate Limiter & `/metrics` Histograms (`35m`) · 3. Swap JSON Store to SQLite via Odin C FFI (`45m`) |

---

## Extreme-Value & Creative Reaction Tags (`Workshop Quirks`)

Evaluated in `server/telemetry.odin` (`M1–M12`) and `server/telemetry_act3_5.odin` (`M13–M27`), animated in `web/stage.js`, `web/stage_act3.js`, and `web/stage_act4_5.js` with procedural foley in `web/audio.js`:

### Acts I–II Quirks (`M1–M12`)

| Reaction ID | Mission | Trigger Condition |
|---|---|---|
| `shy_whisper` / `megaphone_blast` | M1 | Empty `stdout` / >60 chars or >2 lines |
| `cubby_frost` / `cubby_overflow` | M2 | Negative `fuel`/`coins` / `> 9999` |
| `steam_governor` / `quiet_belt` / `reverse_conveyor` / `off_by_one` | M3 / Any | `2.5s` timeout or runaway loop / 0 steps / negative speed / incomplete sort |
| `photocopy_trap` / `brass_wire_heal` / `creative_return_copy` / `supercharged_cat` / `dizzy_snooze` | M4 | Value copy vs `^Cat` wire vs return-by-value vs `hp >= 10` vs `hp <= 0` |
| `ghost_coins` / `massive_hoard` | M5 | Unmutated caller slice (`collected == 0`) / `>= 10` coins |
| `trapdoor_early` / `leak_tubes` / `bad_free_spark` / `clean_or_return` | M6, M11 | Inner lexical `defer` / heap or temp leaks / bad frees / clean `or_return` |
| `missing_close_window` / `zero_frames` / `hyper_frames` | M7 | Missing `CloseWindow` / 0 frames / `>= 10` frames |
| `lamp_bonk` / `desk_squash` / `zero_g` / `lead_brick` | M8 | `JUMP_VEL < -700` / `> 0` / `GRAVITY <= 0` / `> 2200` |
| `unflipped_sprite` / `inverted_dest` / `giant_sprite` | M9 | `srcrec.width >= 0` left-facing / non-positive `dstrec` / `dstrec.width > 256` |
| `forward_skip_bug` / `zoom_microscope` / `zoom_telescope` | M10 | Forward swap-erase skip / `zoom > 3.0` / `zoom < 0.35` |
| `zero_leak_tubes` | M11 | `>= 24` tiles built with `0 B` heap & temp leaks |
| `aba_hijack` / `firework_finale` | M12 | Stale `{idx, gen}` accepted / `>= 32` `#soa` sparks |

### Acts III–V Quirks (`M13–M27`)

| Reaction ID | Mission | Trigger Condition |
|---|---|---|
| `path_blocked` / `turbo_path` | M13 | Choke point blocks creep exit / ultra-short open path |
| `sniper_globe` / `hyper_anim` | M14 | Extreme tower range (`>= 400`) / hyper-speed Aseprite frame duration |
| `aba_missile_hijack` / `nuke_bench` | M15 | Stale `{idx, gen}` missile hits recycled creep / extreme splash AoE radius |
| `infinite_gold_glitch` / `ludicrous_speed` | M16 | Missing gold guard lets gold go negative or unbounded / `WAVE_SPEED > 3.5` |
| `oom_crash` / `leak_alarm` | M17 | Unhandled `Failing_Allocator` OOM / leaked wave memory on reset |
| `data_race_corrupt` / `forgotten_join` | M18 | Missing `sync.guard(&mu)` causes lost counter updates / unjoined threads |
| `tube_stall` / `tiny_buffer_burst` | M19 | Unclosed channel stall / undersized channel buffer |
| `pool_zero_stall` / `pool_overdrive` / `leak_tubes` | M20 | `worker_count <= 0` / excessive workers / unfreed worker arena |
| `cas_starvation_storm` / `hard_kill_leak` | M21 | Runaway CAS retry contention / abrupt shutdown leaving in-flight work |
| `deadlock_freeze` / `queue_backpressure` | M22 | Lock-order inversion deadlock / bounded queue shedding overflow with `503` |
| `smuggling_alert` / `payload_overflow` | M23 | `Transfer-Encoding` or duplicate `Content-Length` / `> 16 KiB` headers or `> 64 KiB` body |
| `csrf_blocked` / `arena_leak_flood` | M24 | `Sec-Fetch-Site: cross-site` rejected (`403`) / missing `virtual.arena_destroy` |
| `malformed_json_jam` / `cheat_score_422` | M25 | Corrupt JSON syntax (`400`) / out-of-bounds score validation (`422`) |
| `timing_leak_warn` / `rate_limit_burst` | M26 | Non-constant-time signature check / burst exceeding token bucket (`429 Retry-After`) |
| `drain_502_hazard` / `metrics_flatline` | M27 | `/readyz` still returning `200` during drain / `/metrics` atomic counters stuck at `0` |

---

## Standalone Graduation Projects

1. **[`starter-project/`](../starter-project/README.md) (`package game`):** 60 Hz Raylib platformer consolidating `M1–M12` (`when ODIN_DEBUG` `Tracking_Allocator`, `virtual.Arena`, JSON save/load, `#soa`, generational handles).
2. **[`tower-defense-starter/`](../tower-defense-starter/README.md) (`package td_game`):** Playable Aseprite-powered Raylib Tower Defense consolidating `M13–M17` (`#load` sprites, `.POINT` filtering, reverse BFS flow field, `[Tower_Kind]Tower_Spec`, generational handles, `Failing_Allocator` OOM tests, ASan clean).
3. **[`rest-api-starter/`](../rest-api-starter/README.md) (`package leaderboard_api`):** Deployable pure-Odin Leaderboard REST API consolidating `M18–M27` (`Caddyfile`, `Dockerfile`, hardened HTTP/1.1 framing, `virtual.Arena`, HMAC-SHA256 constant-time auth, token-bucket `429`, atomic persistence + SQLite C FFI seam, `/healthz`/`/readyz`/`/metrics`, ephemeral `:0` integration tests, ASan clean).
4. **[`exercises/capstone-breakout/`](../exercises/capstone-breakout/SPEC.md) (`package breakout`):** Blank-file 60 Hz Breakout capstone with starter `@(test)` suite in `logic_test.odin`.
