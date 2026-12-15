# Curriculum Deep Dive — Catbot's Odin Workshop

Catbot's Odin Workshop teaches idiomatic modern **Odin (`dev-2026-12`)** from line 0 through **`vendor:raylib`** 2D games, **Aseprite** pixel-art pipelines, **multi-threaded concurrency**, and a **deployable pure-Odin REST API server** across **27 bite-sized missions** (`8–15 min` each, ~6 hours total), **15 End-of-Act "Build It Yourself" Blueprints**, and **4 standalone projects**.

---

## 5-Act Learning Journey Overview

| Act | Missions | Est. Time | What You Build | Key Odin (`dev-2026-12`) Milestones | Graduation Project |
|---|---|---|---|---|---|
| **Act I · Pure Odin on the Brass Bench** | `M1–M6` | 67 min | Console diagnostics, RAM charge calculator, gear sorter, pointer healer, coin collector, zero-leak JSON crate archiver | `::` vs `:=`, zero-init, explicit casts, `..<`/`..=`, `^T` pointers, `[Enum]T`, `for &x`, lexical `defer`, `union #shared_nil`, `or_return`, dual `Tracking_Allocator` | 3 CLI Blueprints (`exercises/`) |
| **Act II · Plugging In `vendor:raylib`** | `M7–M12` | 76 min | 60 FPS window loop, playable jump physics, mirrored sprite slicer, world-space camera editor, arena frame builder, full entity cartridge | `vendor:raylib`, clamped `dt`, `DrawTexturePro`, `Camera2D`, `#reverse for` + `unordered_remove`, `virtual.Arena`, `context.temp_allocator`, `union #no_nil`, `distinct`, `bit_set`, `#soa`, `{idx, gen}` handles | [`starter-project/`](../starter-project/README.md) (Catbot '86 Platformer) + [`capstone-breakout`](../exercises/capstone-breakout/SPEC.md) |
| **Act III · Brass Bastion Tower Defense** | `M13–M17` | 72 min | Reverse-BFS flow field, Aseprite sprite-sheet animator & targeting AI, homing splash missiles, upgrade economy, OOM fault-injection game test suite | Fixed-cap stack BFS, speculative `defer` rollback, `#load` Aseprite JSON `frameTags`, `.POINT` filter, `{idx, gen}` slot churn, `Failing_Allocator` OOM injection, `-sanitize:address` | [`tower-defense-starter/`](../tower-defense-starter/README.md) (Brass Bastion TD) |
| **Act IV · Concurrency Mastery** | `M18–M22` | 73 min | Synchronized dual robot arms, typed channel pipeline, multi-arena worker pool, lock-free CAS peak meter & `SIGTERM` drain, deadlock-free vaults + `503` backpressure | `core:thread`, `sync.guard(&mu)`, `core:sync/chan` (`as_send`/`as_recv`, `close(ch)` by value), `thread.Pool`, `sync.Wait_Group`, `atomic_add` (previous value), `atomic_compare_exchange_strong`, `sync.Barrier`, `chan.try_send` | 3 Concurrent Systems Blueprints (`exercises/`) |
| **Act V · Production REST API Server** | `M23–M27` | 72 min | Hardened HTTP/1.1 framing gate, `:game` router & per-request arena, `400`/`422` JSON contract validator, constant-time HMAC + `429` rate limiter, `/healthz`/`/readyz`/`/metrics` ops console | `431`/`413`/`400` smuggling defense, `Sec-Fetch-Site` `403`, per-request `virtual.Arena`, `core:encoding/json`, `hmac.sum(.SHA256, dst, msg, key)`, `compare_constant_time == 1`, ephemeral `:0` TCP integration tests | [`rest-api-starter/`](../rest-api-starter/README.md) (Brass Arcade Leaderboard API) |

---

## Pedagogical Principles

1. **Zero-forward-reference ordering & guided line-by-line walkthrough (Line 0 upward):** Every concept builds strictly on what the learner has already touched. Mission 1 explains every token of a 4-line Odin file (`package main`, `import "core:fmt"`, `main :: proc()`, `fmt.println(...)`) before introducing variables, loops, or pointers. Every mission (`M1–M27`) auto-starts on **Line 1/N** of Kenji's guided walkthrough (`← Prev · Line 1/N · Next → · Goal`) with an always-visible **GOAL** strip pairing each line with its bench toy and plain-English explanation.
2. **Always-on Beginner Reference (66-Term Field Manual + Clickable Term Explainers):** Learners never have to guess what `f32`, `proc`, `->`, `::`, `:=`, `^T`, `defer`, `#soa`, `#load`, `chan`, `sync.guard`, or `hmac` mean:
   - **Key Terms row:** Every mission surfaces 5–7 curated brass term pills (`MISSION_TERMS` in `web/glossary.js`) right inside Kenji's strip.
   - **Clickable inline Odin chips (`.term-inline`):** Code terms inside Kenji's prose and compiler tips resolve automatically via `resolveInlineTermId` and open the anchored **Brass Term Explainer** overlay — showing plain-English meaning, valid values & inputs, a copyable real Odin snippet, a common gotcha, mission cross-links, and an official `odin-lang.org` docs link.
   - **Searchable Odin Beginner's Field Manual (`G`):** Houses **66 beginner-zero entries** across **9 topic categories** (`Basics`, `Types`, `Procedures`, `Loops`, `Memory`, `Data`, `Raylib`, `Concurrency`, `REST API`, plus `All`), searchable by keyword, Odin symbol, or mission number (`M1`–`M27`).
3. **Physical toys unlock only when taught:** The Brass Diorama stage never dumps abstract syntax tables or future concepts onto the screen. RAM cubbies appear when learning `::` vs `:=`, a photocopier vs. brass pointer wire appears in Mission 4, glowing vacuum tubes appear when learning heap/temp allocators in Missions 6 and 11, Raylib hardware appears in Act II, Aseprite sprites & BFS tiles appear in Act III, multi-arm synchronization & pneumatic channels appear in Act IV, and HTTP framing/router/auth/metrics consoles appear in Act V.
4. **Real Odin compiler diagnostics with Kenji translations:** User code is compiled with the real local `odin` binary (`odin build -debug`). Temporary directory prefixes (including macOS `/private/var/...` aliases) are stripped cleanly, error locations pin straight to the editor gutter, and `friendly_compiler_tip` in `server/telemetry.odin` translates common Go/JS/C habits (`func main()`, read-only `for` loop values, immutable parameters, implicit `int`↔`f32` mixing, `distinct` mismatches, non-exhaustive `switch`) into clear Odin guidance.
5. **Open-ended behavioral verification (never string matching):** Every mission runs your compiled binary inside a behavioral Odin harness (`Mode A`, `Mode B`, or `Mode C`). You can name local variables anything you like, structure helper expressions freely, or solve a problem in an unexpected way — the bench checks **observed runtime behavior**, not source-code regexes.
6. **Failure as comedy:** Extreme or buggy inputs are rewarded with custom stage animations, synthesized Web Audio foley, Kenji commentary, and persistent **Workshop Quirk** discoveries (auto-saved in browser `localStorage` under `odin_lab_state_v1`) rather than sterile red `FAIL` banners.

---

## Behavioral Harness Modes

The sandbox builder (`build_mission_sandbox_files` in `server/missions.odin`, dispatching into `missions_act1_2.odin`, `missions_act3_td.odin`, `missions_act4_concurrency.odin`, and `missions_act5_rest.odin`) pairs your `user.odin` with a mission harness and a cryptographic 16-hex-char per-run nonce (`@@CATBOT_EVENT_<nonce> <json>`):

| Mode | Enum Value | Missions | How It Works |
|---|---|---|---|
| **Mode A** | `Standalone_Main` | `M1` | You write `main :: proc()`. `bench_fini.odin` attaches an `@(fini)` procedure that emits the nonced telemetry event after `main` exits, and the evaluator inspects your clean `stdout`. |
| **Mode B** | `Bench_State_Fini` | `M4`, `M7` | You write `main :: proc()` against shared package-level state (`bench_state.odin` declares `Cat` and `cat` in `M4`; `./mock_rl` provides headless Raylib state in `M7`). `bench_fini.odin` runs at `@(fini)` — using Odin's runtime `type_info_of(type_of(heal))` reflection in `M4` to distinguish `^Cat` pointer wiring from return-by-value solutions. |
| **Mode C** | `Tracking_Harness` | `M2`, `M3`, `M5`, `M6`, `M8–M27` | You implement specific Odin procedures without defining `main`. `bench_main.odin` drives your procedures with test cases, dual `mem.Tracking_Allocator` wrappers (`M6`, `M11`), custom `Failing_Allocator` OOM fault injection (`M17`), mock Raylib probes (`M8–M10`, `M14`, `M16`), real OS threads/channels/atomics/barriers (`M18–M22`), or real ephemeral `:0` loopback TCP sockets (`M27`) and emits nonced JSON telemetry. |

> **Mock `vendor:raylib` in `M7–M10`, `M14`, `M16`:** When `mission.uses_mock_rl` is `true`, the sandbox stages a pure-Odin headless `mock_rl/raylib.odin` package (including `InitWindow`, `CloseWindow`, `IsKeyPressed`, `LoadImageFromMemory`, `LoadTextureFromImage`, `SetTextureFilter(.POINT)`, `DrawTexturePro`, and `GetScreenToWorld2D`) and rewrites `import rl "vendor:raylib"` to `import rl "./mock_rl"` inside the temporary build directory. Learners write 100% authentic `vendor:raylib` code that compiles and executes in `<200ms` with zero Cocoa/OpenGL window hang. Clicking **Launch Raylib** or **Launch Tower Defense** always builds and runs the real bundled `vendor:raylib`.

---

## Act I: Pure Odin on the Brass Bench (`M1–M6`)

### M1 · Wake Up, Catbot! (`m1-wake`, `main.odin`, 8 min)
- **Concepts taught:** `package main`, `import "core:fmt"`, `main :: proc()`, `fmt.println`.
- **Brass Diorama toy (`wake_bench`):** Folder crate (`package main`), cassette deck (`import`), wind-up key (`main :: proc()`), and desk speaker (`fmt.println`) around sleeping Catbot.
- **Mental-model bridge:** Like Go's `package main`, every `.odin` file in a folder shares one package with no header files; unlike Go's `func main()` or JS `function main()`, Odin binds compile-time procedures with `:: proc()`.
- **Verification (Mode A):** Any valid `main :: proc()` that compiles cleanly, exits `0`, and prints any non-empty greeting to `stdout` passes.
- **Built-in Dares:** `Try Go func Bug` (real compiler diagnostic + Kenji tip), `Try Empty Whisper` (`shy_whisper`), `Try Megaphone Blast` (`megaphone_blast`).

### M2 · Wooden RAM Cubbies (`m2-cubbies`, `cubbies.odin`, 10 min)
- **Concepts taught:** Compile-time constants `::` vs runtime variables `:=`, guaranteed zero-initialization (`empty_cubby: int` starts at `0`), explicit `f32(...)` numeric conversions, named multi-value return `(fuel: int, coins: int, charge: f32)`.
- **Brass Diorama toy (`ram_cubbies`):** Wooden RAM cubbies with brass tag (`BASE_BOOST`), zero cubby, float cubby, and brass caliper gauge showing launch charge.
- **Mental-model bridge:** Unlike C/C++, uninitialized variables never hold garbage; unlike JS/C, Odin refuses silent `int` → `f32` coercions so precision loss is always explicit.
- **Verification (Mode C):** Calls `compute_charge()`, verifies zero-init (`zero_probe: int == 0`), rejects negative `fuel`/`coins` with `cubby_frost`, and passes when `charge >= 100.0`.
- **Built-in Dares:** `Try Missing f32() Cast`, `Try Negative Fuel (-10)` (`cubby_frost`), `Try Huge Fuel (25000)` (`cubby_overflow`).

### M3 · The Brass Gear Conveyor (`m3-conveyor`, `conveyor.odin`, 10 min)
- **Concepts taught:** Single loop keyword `for`, half-open range `0 ..< len(speeds)`, inclusive range `40 ..= 140`, automatic-break `switch` with range cases.
- **Brass Diorama toy (`gear_conveyor`):** Motorized brass conveyor belt dropping gears through a sorting gate into Slow, Cruise, and Turbo bins, guarded by a 2.5s Brass Steam Governor.
- **Mental-model bridge:** Like Go, Odin folds `while` and `for` into a single `for` keyword; `switch` breaks automatically after every `case` (no accidental C fallthrough) and accepts inclusive `..=` ranges natively.
- **Verification (Mode C):** Feeds `[5]int{15, 40, 95, 140, 210}` into `sort_conveyor`, checks boundary calls on `speed_tier(0, 39, 40, 140, 141)`, and verifies all 5 steps sort cleanly (`slow=1, cruise=3, turbo=1`).
- **Built-in Dares:** `Try Infinite Loop (for {})` (trips the 2.5s `steam_governor`), `Try 0 Belt Steps` (`quiet_belt`).

### M4 · Photocopy vs. Brass Wire (`m4-wire`, `wire.odin`, 12 min)
- **Concepts taught:** Value semantics (immutable procedure parameters), pointer types `^T`, address-of `&cat`, automatic struct pointer dereferencing (`c.hp` instead of C's `c->hp`).
- **Brass Diorama toy (`photocopy_wire`):** Office photocopier spitting a healed paper Catbot into a wastebasket vs. a glowing coiled brass pointer wire plugged straight into Catbot's heart meter.
- **Mental-model bridge:** Odin uses `^T` for pointer types (instead of C/Go `*T`), makes procedure parameters immutable by default, and auto-dereferences struct pointers on `.field` access.
- **Verification (Mode B + Runtime Reflection):** Runs `main()` against `cat := Cat{hp = 1, max_hp = 3}`. At `@(fini)`, `bench_m4_fini` inspects `cat.hp` AND uses `type_info_of(type_of(heal))` to check whether `heal`'s first parameter is a pointer (`^runtime.Type_Info_Pointer`). Wiring `c: ^Cat` + `heal(&cat)` triggers `brass_wire_heal`; healing via return-by-value also passes with `creative_return_copy`; setting `hp = 99` triggers `supercharged_cat`!
- **Built-in Dares:** `Run Photocopy Trap` (`photocopy_trap`), `Try Supercharged (hp = 99)` (`supercharged_cat`), `Try Power Down (hp = 0)` (`dizzy_snooze`).

### M5 · Coin Tray & Pointer Loops (`m5-slices`, `coins.odin`, 12 min)
- **Concepts taught:** `struct`, `enum`, enumerated arrays `[Coin_Kind]int`, slices `[]Coin` (`{ptr, len}`), mutating slice elements in place with `for &coin in coins`, and zero-malloc C-string formatting via `fmt.ctprintf` on `context.temp_allocator`.
- **Brass Diorama toy (`coin_tray`):** Brass coin tray showing ghosted overlays when iterating by copy (`for coin in coins`) vs. real coins snapping into the tray and stamping the HUD label.
- **Mental-model bridge:** Unlike Go's `for _, v := range slice` trap where mutating `v` silently edits a copy, Odin catches accidental mutation of `for item in slice` at compile time and gives explicit `for &item`; `[Enum]T` guarantees every enum variant maps to a slot with zero bounds bugs.
- **Verification (Mode C):** Passes a 4-coin slice (3 in range, 1 out of range) to `collect_coins(40.0, coins[:])`, counts how many coins actually mutated `collected == true` in the caller's array (`>= 3`), checks `score >= 16`, and verifies a non-empty `cstring` HUD label.
- **Built-in Dare:** `Run Ghost Coins Bug` (`ghost_coins`).

### M6 · Vacuum Tubes & Zero Leaks (`m6-tubes`, `tubes.odin`, 15 min)
- **Concepts taught:** Growable `[dynamic]T` and `map[K]V` with explicit `mem.Allocator`, `or_else` map lookup defaults, **lexical** `defer` (fires at end of `{ }` block, unlike Go's function-end `defer`), modern `core:os` (`os.write_entire_file` / `os.read_entire_file` returning `(data, err)`), `core:encoding/json`, `union #shared_nil` error unions (`Crate_Error`), `or_return`, and `defer free_all(context.temp_allocator)`.
- **Brass Diorama toy (`vacuum_tubes`):** Three glass vacuum tubes (Heap, Temp, and Trapdoor/JSON) that glow ruby with exact leaked byte counts and calm into tungsten amber at `0 B` leaked.
- **Mental-model bridge:** Explicit allocators + `defer delete` eliminate garbage-collection frame spikes; unlike Go's function-scoped `defer`, Odin's `defer` is block-scoped (closer to C++ RAII destructors), and `or_return` composes `os.Error` and `json.Marshal_Error` through `union #shared_nil` like Rust's `?` operator without hidden traits.
- **Verification (Mode C + Dual `Tracking_Allocator`):** Wraps **both** `context.allocator` and `context.temp_allocator` in separate `mem.Tracking_Allocator` instances, runs `archive_crates` on a valid path and on a nonexistent directory (testing `or_return` error propagation), restores original allocators before marshaling telemetry, and passes only when `crate_count >= 3`, `total_weight > 0`, `leaks == 0`, `bad_frees == 0`, and `temp_leaked_bytes == 0`.
- **Built-in Dare:** `Run Leaking Starter` (`leak_tubes`).

---

## Act II: Plugging In `vendor:raylib` (`M7–M12`)

### M7 · Raylib 60 FPS Cartridge Window (`m7-window`, `window.odin`, 10 min)
- **Concepts taught:** `import rl "vendor:raylib"`, `rl.InitWindow`, `defer rl.CloseWindow()`, `for !rl.WindowShouldClose()`, `rl.BeginDrawing()`, `rl.ClearBackground`, `rl.EndDrawing()`.
- **Brass Diorama toy (`raylib_window`):** Brass cartridge viewport slot with mechanical frame shutter and window-latch indicator.
- **Mental-model bridge:** No CMake, pkg-config, or npm bundler needed — Odin ships `vendor:raylib` directly in its toolchain, and pairing `InitWindow` with `defer rl.CloseWindow()` guarantees clean OS window teardown on every exit path.
- **Verification (Mode B + Mock `rl`):** Runs user `main()` against `mock_rl` (which closes cleanly after `max_frames = 3`). At `@(fini)`, verifies `window_opened`, `window_closed`, and `frames >= 1`.
- **Built-in Dare:** `Run Missing CloseWindow` (`missing_close_window`).

### M8 · Jump Arcs & The Desk Lamp (`m8-physics`, `physics.odin`, 12 min)
- **Concepts taught:** Screen-space Y-down physics (`JUMP_VEL < 0`, `GRAVITY > 0`), delta-time clamping (`dt := min(raw_dt, 0.05)`), leading-dot enum inference (`rl.IsKeyPressed(.SPACE)`), and pointer output parameters (`y, vy: ^f32`).
- **Brass Diorama toy (`raylib_physics`):** Interactive mini-platformer right on the stage (`A`/`D` or Arrows + `Space` / on-stage buttons) with collectible coins, shelves, and a physics-driven swinging overhead brass desk lamp!
- **Mental-model bridge:** Unlike JS `requestAnimationFrame` tutorials that multiply directly by raw `dt` (tunneling through floors when a tab pauses), clamping `dt := min(raw_dt, 0.05)` keeps 2D integration deterministic; Odin's leading-dot `.SPACE` infers `rl.KeyboardKey.SPACE` from the parameter type (similar to Swift).
- **Verification (Mode C + Mock `rl`):** Simulates 120 frames at `1/60s` plus a `0.5s` frame-spike probe to verify `dt` clamping. Reads `JUMP_VEL` and `GRAVITY` directly from the compiled Odin binary (so expressions like `f32(-360 * 4)` evaluate accurately!), fires extreme-value comedy reactions outside safe ranges, and passes when `jumped`, `clamped_dt`, and `apex_height >= 55.0`. Also syncs your tuned `JUMP_VEL` / `GRAVITY` to the topbar **Launch Raylib** button.
- **Built-in Dares:** `JUMP_VEL :: -1500` (`lamp_bonk`), `JUMP_VEL :: 300` (`desk_squash`), `GRAVITY :: 0` (`zero_g`), `GRAVITY :: 3000` (`lead_brick`).

### M9 · Zoetrope Sprite Slicing (`m9-sprites`, `sprites.odin`, 12 min)
- **Concepts taught:** `rl.DrawTexturePro(sheet, srcrec, dstrec, origin, rotation, tint)`, sprite-sheet cell slicing, bottom-center foot pivot `origin`, and horizontal mirroring via negative `srcrec.width` (while keeping `dstrec` positive).
- **Brass Diorama toy (`zoetrope_sprites`):** Spinning brass zoetrope drum and Catbot running left/right on the bench — moonwalking backward until `srcrec.width` is negated! Includes a curated **Source Dive (`D`)** showing the real `vendor/raylib/raylib.odin` signature.
- **Mental-model bridge:** Instead of CSS `scaleX(-1)` or duplicating flipped PNGs, Raylib flips UVs in place when `srcrec.width < 0` while `dstrec` remains positive so your hitbox and foot pivot stay aligned.
- **Verification (Mode C + Mock `rl`):** Calls `draw_catbot_sprite` twice (`facing_left = false` and `true`) and verifies `draw_calls >= 2`, positive `dstrec` dimensions, and `mirrored == true`.
- **Built-in Dares:** `Run Moonwalk Bug` (`unflipped_sprite`), `Dare: Kaiju Catbot (320×320)` (`giant_sprite`).

### M10 · Camera2D & Reverse Erase (`m10-camera`, `camera.odin`, 12 min)
- **Concepts taught:** `rl.Camera2D{offset, target, zoom}`, `rl.GetScreenToWorld2D(mouse_screen, cam)`, O(1) swap-removal with `unordered_remove`, and why `#reverse for p, i in plats` prevents skipping adjacent matching items.
- **Brass Diorama toy (`camera_editor`):** Interactive blueprint mat (click to place/remove bricks!) with a brass magnifying lens and sweeper arm showing the forward-loop skip bug live.
- **Mental-model bridge:** In JS/Python you often allocate a new array with `.filter()`; in games, `unordered_remove` swaps the tail element into slot `i` in O(1) with zero allocation — which means iterating forward skips the freshly swapped item unless you iterate backward with `#reverse for`.
- **Verification (Mode C + Mock `rl`):** Places two overlapping bricks at indices `0` and `1` plus a distant brick at index `2`, maps the target world point through your `make_workshop_camera()`, calls `erase_platforms_at`, flags `forward_skip_bug` if only 1 brick was removed, and passes when `removed >= 2` and `remaining == 1`.
- **Built-in Dares:** `Run Forward-Skip Bug` (`forward_skip_bug`), `Dare: Microscope Zoom (4.5×)` (`zoom_microscope`).

### M11 · Arenas & The Implicit Context (`m11-arena`, `arena.odin`, 15 min)
- **Concepts taught:** Odin's implicit `context`, `core:mem/virtual` growing `Arena` (`virtual.arena_init_growing`, `virtual.arena_allocator`, `defer virtual.arena_destroy`), and per-frame `defer free_all(context.temp_allocator)`.
- **Brass Diorama toy (`arena_tubes`):** Dual vacuum tubes showing exact leaked heap bytes (`192 B` for 24 `int` tiles) and temp bytes (`128 B` scratch buffer) until moved into a destroyed arena and flushed temp allocator.
- **Mental-model bridge:** Rather than threading an allocator pointer through every helper (C/Zig) or paying for a tracing GC (Go/JS), Odin passes an implicit `context` into every procedure — letting you group allocations by lifetime (arena for level/request, `temp_allocator` for per-frame scratch) and free them in O(1).
- **Verification (Mode C + Dual `Tracking_Allocator`):** Wraps both `context.allocator` and `context.temp_allocator`, calls `build_workshop_frame(24)`, and passes when `built_tiles >= 24`, `leaks == 0`, `bad_frees == 0`, and `temp_leaked_bytes == 0`.
- **Built-in Dare:** `Run Dual-Leak Starter` (`leak_tubes`).

### M12 · Grand Brass Cartridge Finale (`m12-finale`, `finale.odin`, 15 min)
- **Concepts taught:** Exhaustive `union #no_nil` (`Game_Screen`) + `switch _ in s` (and `#partial switch`), `distinct u32` IDs (`Player_Id` vs `Drone_Id`), `bit_set[Status_Flag; u8]` (`in` / `not_in`), `#soa[MAX_SPARKS]Spark` Structure-of-Arrays, fixed-capacity `[dynamic; 16]Spark`, `when ODIN_DEBUG`, and generational `{idx, gen}` slot handles preventing ABA bugs.
- **Brass Diorama toy (`grand_finale`):** Full workshop switchboard, drone-slot shield (zapping the recycled drone on ABA hijack!), and `#soa` firework spark emitter.
- **Mental-model bridge:** Combines Rust-style exhaustive sum types (`union #no_nil`) and newtype safety (`distinct`) with C/DOD cache layout (`#soa` turns an array of structs into contiguous per-field arrays automatically) and compact bitflags (`bit_set`) without manual bitshift macros.
- **Verification (Mode C):** Spawns drone slot 0 at `gen = 1`, recycles slot 0 at `gen = 3`, tests both stale handle `h1` (must reject) and live handle `h2` (must resolve), verifies `screen_name`, `bit_set`, `distinct` ID, and `#soa` `emit_sparks` (`36` sparks triggers `firework_finale`).
- **Built-in Dare:** `Run ABA Stale-Handle Bug` (`aba_hijack`).

---

## Act III: Brass Bastion Tower Defense (`M13–M17`)

### M13 · Flow-Field Pathfinding AI (`m13-pathfinding`, `pathfinding.odin`, 14 min)
- **Concepts taught:** 2D fixed-size `[ROWS][COLS]Tile` grids (`ROWS :: 8`, `COLS :: 12`), stack-allocated fixed-capacity ring/array BFS queue (`queue: [ROWS * COLS]Coord` with `head`/`tail` indices — zero heap allocations), reverse breadth-first search seeded from `exit`, and speculative mutation + lexical `defer` rollback (`grid[pos.y][pos.x] = .Wall; defer grid[pos.y][pos.x] = .Empty`) inside `can_place_tower`.
- **Brass Diorama toy (`td_flow_grid`):** Interactive 2D brass tile grid with flow-field distance arrows pointing to the Bastion gate, clockwork creeps marching along the open lane, and a choke-point rollback barrier animation (plus `?` bonk bubbles or diagonal lightning trails on dares).
- **Mental-model bridge:** Instead of allocating a `deque` or running per-enemy A* like in Python/JS tutorials, a single reverse BFS from the exit computes shortest steps for 100+ creeps in one `O(ROWS * COLS)` stack pass; pairing speculative `.Wall` placement with `defer grid[pos.y][pos.x] = .Empty` guarantees the map is never left corrupted on any return branch.
- **Verification (Mode C):** Builds an `8×12` grid with `spawn = {0, 3}`, `exit = {11, 3}`, and a vertical wall across `x = 5` (`y = 1..<8`) leaving `(5, 0)` as the sole choke tile. Calls `build_flow_field(&grid, exit)` and `can_place_tower(&grid, spawn, exit, pos)` on both the choke `(5, 0)` and open tile `(2, 2)`, verifying exact 4-way shortest distance `path_len == 17`, choke rejection (`!choke_allowed`), open acceptance (`open_allowed`), and zero residual grid mutation (`grid[0][5] == .Empty && grid[2][2] == .Empty`).
- **Built-in Dares:** `Dare: Wall Off the Exit` (`path_blocked`), `Dare: Zero-Cost Diagonal Teleport` (`turbo_path`).

### M14 · Aseprite Sheets & Targeting AI (`m14-aseprite-towers`, `towers.odin`, 15 min)
- **Concepts taught:** Compile-time `#load` of Aseprite `.png` + `.json` sprite sheets (`tools/gen_aseprite_sheets.py`), parsing Aseprite `meta.frameTags` (`forward` and `pingpong` sequences with inclusive `tag.from ..= tag.to`), crisp pixel-art texture filtering via `rl.SetTextureFilter(tex, .POINT)`, enumerated lookup tables (`TOWER_SPECS := [Tower_Kind]Tower_Spec{ .Cannon = ..., .Tesla = ..., .Frost = ... }`), and exhaustive `switch mode` targeting AI (`.First`, `.Closest`, `.Strongest`) using squared-distance range checks (`d_sq <= spec.range * spec.range`).
- **Brass Diorama toy (`td_aseprite_towers`):** Renders real `web/assets/{clockwork_creep,brass_towers,fx_sparks}.png` frames driven by their Aseprite JSON `frameTags`, with brass range rings, pixel-filter badge, and live target reticles. Includes a **Source Dive (`D`)** showing `TextureFilter`, `LoadImageFromMemory`, `LoadTextureFromImage`, and `SetTextureFilter` in `vendor/raylib/raylib.odin`.
- **Mental-model bridge:** `[Tower_Kind]Tower_Spec` replaces runtime hash maps (`dict`/`Map`) with a compile-time-checked zero-overhead table indexed directly by enum variants; squared-distance comparisons avoid `sqrt` inside hot per-frame targeting loops, while `.POINT` filtering disables GPU bilinear blur on `32×32` pixel art.
- **Verification (Mode C + Mock `rl`):** Unmarshals a real Aseprite JSON sheet into `Aseprite_Sheet`, calls `configure_pixel_texture(tex)` (asserting `rl.mock_state.point_filtered == true`), tests `advance_aseprite_tag(sheet, "walk", 445)` against the `pingpong` sequence `[2, 3, 4, 5, 4, 3]` (asserting `frame_idx == 4` and `rect.x == 137, rect.w == 32`), and drives `select_target(tower_pos, .Cannon, mode, creeps[:])` across 4 creeps (3 in range, 1 out of range at `320px` with `999 HP`) to verify `.First -> idx 1`, `.Closest -> idx 0`, and `.Strongest -> idx 2`.
- **Built-in Dares:** `Dare: Set Frame Duration = 2ms` (`hyper_anim`), `Dare: Range = 9999px` (`sniper_globe`).

### M15 · Missiles, Splash AoE & Slot Churn (`m15-projectiles-handles`, `projectiles.odin`, 14 min)
- **Concepts taught:** Generational `{idx, gen}` handles (`Creep_Handle`) preventing ABA use-after-recycle bugs under heavy wave churn (`h.gen == 0 || !slot.alive || slot.gen != h.gen`), AoE splash radius scans (`dx*dx + dy*dy <= SPLASH_RADIUS * SPLASH_RADIUS`) across fixed arrays `[MAX_CREEPS]Creep`, and cache-friendly `#soa[MAX_SPARKS]Hit_Spark` impact bursts.
- **Brass Diorama toy (`td_projectiles`):** Brass cannon & Tesla volleys arcing across the grid, a live slot-generation strip highlighting recycled slot `0` (`gen=1 -> gen=2`) on ABA hijacks, expanding splash rings, and `#soa` spark trails.
- **Mental-model bridge:** Raw pointers (`^Creep`) go dangling when a wave enemy dies, and bare integer indices (`idx = 0`) silently target the next newborn enemy that reuses slot 0 (the ABA problem); pairing `idx` with a monotonically bumped `gen` gives O(1) memory-safe lookups without GC or reference counting (`Rc`/`shared_ptr`).
- **Verification (Mode C):** Populates `TD_World` with slot 0 recycled from `gen = 1` to `gen = 2` at `{100, 100}`, a neighbor creep at `{128, 105}` (inside `SPLASH_RADIUS :: 48.0`), and a distant creep at `{260, 100}` (outside). Fires a stale missile (`{idx = 0, gen = 1}`) via `detonate_missile(&w, &stale_m)` expecting `fizzled == true` and zero damage (`!aba_hijacked`), then fires a live missile (`{idx = 0, gen = 2}`) expecting `splash_hits == 2`, untouched distant creep (`hp == 100`), and `w.spark_count >= 1`.
- **Built-in Dares:** `Dare: Drop gen Check — ABA Hijack` (`aba_missile_hijack`), `Dare: Splash Radius = 280px` (`nuke_bench`).

### M16 · Economy, Upgrades & Launch TD (`m16-economy-upgrades`, `economy.odin`, 14 min)
- **Concepts taught:** Screen-to-tile coordinate snapping (`rl.GetScreenToWorld2D(mouse_screen, cam)` divided by `TILE_SIZE`), mutation-boundary economy invariants (`if cost <= 0 || gold^ < cost { return false }`), exhaustive `union #no_nil` tower upgrade state machine (`Tier_Base` → `Tier_Mk2` → `Tier_Overclock`), dual delta-time & speed-multiplier clamping (`min(raw_dt, 0.05) * clamp(speed_mult, 0.5, 4.0)`), and 1-click **Launch Tower Defense** (`POST /api/launch-tower-defense`) syncing validated numeric constants (`START_GOLD`, `WAVE_SPEED`, `TOWER_RANGE`).
- **Brass Diorama toy (`td_economy`):** Brass coin purse ledger, ghost placement tile, upgrade anvil stepping through Mk1 → Mk2 → Overclock, fast-forward steam lever, and live desktop TD launch preview.
- **Mental-model bridge:** Unlike stringly-typed `"mk2"` upgrade tags or nullable inheritance hierarchies in JS/Java, `Tower_Upgrade :: union #no_nil` forces the compiler to verify every tier transition in `upgrade_tower`, and rejecting `cost <= 0` at the `buy_tower` boundary stops negative-cost infinite-gold exploits before they can touch state.
- **Verification (Mode C + Mock `rl`):** Verifies `snap_to_tile({150, 100}, cam) == {3, 2}`, tests `buy_tower` on primary `TOWER_COST`, negative `-500` (must reject), and unaffordable `9999` (must reject), steps `upgrade_tower` through `Tier_Base -> Tier_Mk2 -> Tier_Overclock` (and confirms a 3rd call returns `false`), and probes `step_wave_dt(1.0 / 60.0, 10.0)` to ensure `speed_mult` clamps within `[0.5, 4.0]`.
- **Built-in Dares:** `Dare: Negative Tower Cost (-500g)` (`infinite_gold_glitch`), `Dare: Set Wave Speed = 10×` (`ludicrous_speed`).

### M17 · Odin Game Testing & OOM Injection (`m17-game-testing`, `td_tests.odin`, 15 min)
- **Concepts taught:** Zero-framework table-driven tests (`Case :: struct { ... }` + `for tc in cases`), optional allocator parameters (`alloc := context.allocator`), pairing `make([]int, wave_size, alloc) or_return` with `defer delete(..., alloc)` so early OOM returns never leak earlier allocations, custom `Failing_Allocator` fault injection returning `.Out_Of_Memory`, `mem.Tracking_Allocator` zero-leak assertions, and AddressSanitizer (`odin test tower-defense-starter -debug -sanitize:address`).
- **Brass Diorama toy (`td_testing`):** Brass QA test bench with 4 green Nixie pass lamps, a red brass leak gauge showing exact leaked bytes, and an OOM fault-injection vacuum breaker switch. Includes a **Source Dive (`D`)** showing `Failing_Allocator` in `tower-defense-starter/game_test.odin`.
- **Mental-model bridge:** In Go/JS/Python, testing out-of-memory cleanup paths is nearly impossible because allocations go through an implicit global runtime; in Odin, passing a 15-line `mem.Allocator` struct lets unit tests deterministically fail allocation #2 and prove `defer delete` cleans up allocation #1 with `0 B` leaked.
- **Verification (Mode C + `Tracking_Allocator` + `Failing_Allocator`):** Runs `run_bfs_table_tests()` (`>= 2`), calls `run_wave_reset(12, tracked)` under `mem.Tracking_Allocator` expecting `normal_err == nil && total_hp > 0`, injects `Failing_Allocator{fail_after = 1, backing = tracked}` expecting `oom_err == .Out_Of_Memory`, and passes only when all 4 Nixie checks succeed with `wave_leaks == 0` and `leaked_bytes == 0`.
- **Built-in Dares:** `Dare: Drop defer delete on Wave Reset` (`leak_alarm`), `Dare: Ignore Allocator_Error Under Fault Injection` (`oom_crash`).

---

## Act IV: Concurrency Mastery (`M18–M22`)

### M18 · Threads & Mutex Guards (`m18-threads-mutex`, `robot_arms.odin`, 14 min)
- **Concepts taught:** Real OS threads via `core:thread` (`thread.create_and_start_with_poly_data(&hopper, arm_worker)` — preserving full compile-time type safety without `rawptr` casts), mandatory `thread.join(t)` + `thread.destroy(t)` pairing, `sync.Mutex`, and scoped RAII-style locking via `if sync.guard(&s.mu) { ... }` (implemented with `@(deferred_in=mutex_unlock)`).
- **Brass Diorama toy (`conc_arms_mutex`):** Twin brass robot arms loading gears into a shared hopper behind an interlocking mutex gate, showing mid-air collisions and lost counts when unguarded. Includes a **Source Dive (`D`)** showing `mutex_guard` in `core/sync/primitives.odin`.
- **Mental-model bridge:** Unlike Go's goroutines or C's `pthread_create(void*)`, Odin spawns typed OS threads with `create_and_start_with_poly_data` and requires explicit `thread.join` + `thread.destroy` (forgetting `destroy` leaks the thread handle); `if sync.guard(&mu)` unlocks automatically on every early `return` or `break` like C++ `std::lock_guard` or Rust's `MutexGuard`.
- **Verification (Mode C + `Tracking_Allocator`):** Wraps `context.allocator` in `mem.Tracking_Allocator`, runs `run_dual_arms(ITERATIONS)` (`4000` per arm, `8000` expected), and passes only when `actual == expected`, `used_mutex == true`, and `leaks == 0` (catching forgotten `thread.destroy`).
- **Built-in Dares:** `Dare: Remove sync.guard(&s.mu)` (`data_race_corrupt`), `Dare: Read Before thread.join` (`forgotten_join`).

### M19 · Typed Channels & Pipelines (`m19-channels`, `pneumatic_tubes.odin`, 14 min)
- **Concepts taught:** Typed buffered channels in `core:sync/chan` (`chan.create(chan.Chan(Parcel), buf_cap, allocator)`), compile-time directional views (`chan.as_send(ch)` / `chan.as_recv(ch)`), iterator consumption (`for p in chan.recv(rx)`), and the critical Odin `dev-2026-12` rule: because `chan.Chan` embeds `using impl: ^Raw_Chan`, **always pass `ch` by value** to `chan.close(ch)` and `defer chan.destroy(ch)` — never `&ch`!
- **Brass Diorama toy (`conc_channels`):** Pressurized glass pneumatic tubes shuttling brass `Parcel` capsules from producer to consumer gauge, jamming until the 250ms watchdog pops if `chan.close` is omitted. Includes a **Source Dive (`D`)** showing `Chan` in `core/sync/chan/chan.odin`.
- **Mental-model bridge:** Directly analogous to Go's `chan<- T` / `<-chan T` and `for p := range ch`, except channel memory is explicitly allocator-owned (`chan.create` + `defer chan.destroy(ch)`) and narrowing requires explicit `chan.as_send` / `chan.as_recv` helpers.
- **Verification (Mode C + `Tracking_Allocator` + Watchdog):** Runs `pipe_parcels(PARCEL_COUNT, BUF_CAP)` inside a watched thread guarded by `sync.wait_group_wait_with_timeout(&wg, 250 * time.Millisecond)` (catching unclosed channel stalls cleanly as `tube_stall`), joins/destroys the thread, and passes when `sent == PARCEL_COUNT`, `received == PARCEL_COUNT`, `closed_ok == true`, and `leaks == 0`.
- **Built-in Dares:** `Dare: Forget chan.close(ch)` (`tube_stall`), `Dare: Cap = 1 With 32 Parcels` (`tiny_buffer_burst`).

### M20 · Worker Pool & Fan-Out / Fan-In (`m20-worker-pool`, `sorting_manifold.odin`, 15 min)
- **Concepts taught:** Reusable OS worker pools (`thread.Pool`, `thread.pool_init`, `thread.pool_start`, `thread.pool_add_task`, `thread.pool_finish`, `defer thread.pool_destroy`), `sync.Wait_Group` (`wait_group_add`/`done`/`wait`), lock-free per-worker `virtual.Arena` scratch allocation (`defer destroy_worker_arena`), and guarding `if worker_count <= 0 || job_count <= 0 { return 0, 0 }` because Odin's `thread.pool_init` silently clamps `max(thread_count, 1)`.
- **Brass Diorama toy (`conc_worker_pool`):** Multi-piston brass sorting manifold fanning 24 parcel jobs across isolated per-worker arena lamps into a fan-in collector belt, with 0-worker lockout and 64-piston overdrive animations.
- **Mental-model bridge:** In GC languages, threads formatting strings concurrently contend on a shared heap allocator; giving each `thread.Pool` task its own stack-rooted `virtual.Arena` + `defer destroy` gives zero allocator contention and deterministic O(1) teardown, while explicitly guarding `worker_count <= 0` prevents stdlib silent clamping from masking invalid configs.
- **Verification (Mode C + `Tracking_Allocator` + `Manifold_Tracker`):** Calls `run_sorting_manifold(WORKERS, JOBS, &tr)` (`4` workers, `24` jobs) AND probes `run_sorting_manifold(0, 4, &zero_tr)` (asserting `zero_done == 0`), passing only when `WORKERS > 0`, `jobs_done == JOBS`, `checksum > 0`, `zero_guarded == true`, `arena_leaks == 0`, and `leaks == 0`.
- **Built-in Dares:** `Dare: Set WORKERS = 0` (`pool_zero_stall`), `Dare: Set WORKERS = 64` (`pool_overdrive`).

### M21 · Atomics, CAS & SIGTERM Drain (`m21-atomics-shutdown`, `atomics_valve.odin`, 15 min)
- **Concepts taught:** Lock-free atomics in `core:sync` (`sync.atomic_load`, `sync.atomic_store`, `sync.atomic_add` — **key Odin gotcha: returns the PREVIOUS value before addition**, fetch-add semantics!), lock-free Compare-And-Swap retry loops via `_, swapped := sync.atomic_compare_exchange_strong(target, cur, candidate)`, and cooperative `SIGTERM` draining (`for !sync.atomic_load(w.stop_flag)` paired with `defer` arena cleanup).
- **Brass Diorama toy (`conc_atomics`):** Brass peak-pressure dial (clobbered downward under naive non-atomic writes), atomic tick counter, and a glowing red `SIGTERM` drain switch monitoring 3 worker arenas. Includes a **Source Dive (`D`)** showing `core/sync/primitives_atomic.odin`.
- **Mental-model bridge:** Unlike Go's `atomic.AddInt64` (which returns the *new* value), Odin's `sync.atomic_add` matches C11/Rust `fetch_add` by returning the *previous* value; CAS loops update shared max/histogram metrics without mutex overhead, while an atomic `stop_flag` lets workers exit cooperatively so every `defer` runs instead of leaking arenas on hard exit.
- **Verification (Mode C + `sync.Barrier` + `Tracking_Allocator`):** Runs 3 barrier-aligned contested peak races between candidate `500` and `9000` (proving `atomic_update_max` never clobbers `9000` down to `500`), then launches 3 `run_drain_worker` threads, flips `sync.atomic_store(&stop_flag, true)` after `8ms`, joins/destroys all threads, and passes when `final_peak == 9000`, `total_swaps >= 1`, `drained_all == true`, `arena_leaks == 0`, `total_ticks > 0`, and `leaks == 0`.
- **Built-in Dares:** `Dare: Naive Non-Atomic Max` (`cas_starvation_storm`), `Dare: Ignore SIGTERM Shutdown Flag` (`hard_kill_leak`).

### M22 · Deadlocks, Backpressure & ASan (`m22-deadlock-backpressure`, `deadlock_guard.odin`, 15 min)
- **Concepts taught:** Canonical lock ordering (sorting `first, second` by `vault.id` and rejecting `from == to` self-transfer so AB/BA circular wait is mathematically impossible), non-blocking `chan.try_send(tx, job_id)` for instant `503 Busy` load shedding on bounded queues, deterministic concurrency testing with `sync.Barrier` + `sync.wait_group_wait_with_timeout`, and AddressSanitizer verification (`odin test -debug -sanitize:address`).
- **Brass Diorama toy (`conc_deadlock_bp`):** Two interlocking brass gear vaults that freeze under frost lights on AB/BA lock inversion, paired with a 4-slot intake chute deflecting excess traffic tokens into a `503 BUSY` overflow tray.
- **Mental-model bridge:** Blocking indefinitely on an unbounded queue turns traffic spikes into OOM crashes; non-blocking `chan.try_send` mirrors Go's `select { case ch <- v: default: return 503 }`, while canonical lock-ID ordering eliminates AB/BA deadlocks without needing a global super-lock.
- **Verification (Mode C + `sync.Barrier` + Watchdog + `Tracking_Allocator`):** Aligns two threads (`v1 -> v2` and `v2 -> v1`, 25 transfers each) on a `sync.Barrier` with a `150ms` `wait_group_wait_with_timeout` deadlock watchdog, checks self-transfer rejection (`!transfer_gears(&v1, &v1, 5)`) and total gear conservation (`v1.gears + v2.gears == 200`), then floods `FLOOD_JOBS` (`12`) into a `QUEUE_CAP` (`4`) channel under a second `150ms` watchdog — passing when `deadlock_avoided`, `conserved`, `accepted == 4`, `rejected_503 == 8`, and `leaks == 0`.
- **Built-in Dares:** `Dare: Trigger AB/BA Deadlock` (`deadlock_freeze`), `Dare: Flood 32 Requests Into Cap-4 Queue` (`queue_backpressure`).

---

## Act V: Production REST API Server (`M23–M27`)

### M23 · Hardened HTTP/1.1 Framing (`m23-http-framing`, `http_framing.odin`, 14 min)
- **Concepts taught:** Bounded HTTP/1.1 wire-level framing (`MAX_HEADER_BYTES :: 16 * 1024` returning `431 Request Header Fields Too Large`, `MAX_BODY_BYTES :: 64 * 1024` returning `413 Payload Too Large` *before* allocating a body buffer), RFC 9112 HTTP request-smuggling defense rejecting any `Transfer-Encoding` header and duplicate/negative `Content-Length` headers with `400 Bad Request`, case-insensitive header parsing with `strings.to_lower(..., context.temp_allocator)`, and pairing framing caps with `net.set_option(sock, .Receive_Timeout, ...)` against slowloris stalls.
- **Brass Diorama toy (`rest_framing`):** Brass telegraph intake gate with header ruler (`16 KiB`), cargo body scale (`64 KiB` tipping red on `413`), and CL+TE smuggling alarm shutter. Includes a **Source Dive (`D`)** showing `rest-api-starter/http.odin`.
- **Mental-model bridge:** Node's `http`, Go's `net/http`, and Python's ASGI servers hide framing rules behind middleware; writing a 60-line bounded parser in Odin makes every attack class (`CL.TE`/`TE.CL` proxy desync, `431` header floods, `413` OOM bombs, slowloris) explicit and auditable.
- **Verification (Mode C):** Feeds 5 raw HTTP/1.1 byte frames into `inspect_request_framing(raw: []byte) -> (status_code, body_len)`: a valid `14`-byte JSON POST (`200, 14`), a `Transfer-Encoding: chunked` + `Content-Length` smuggling frame (`400`), a duplicate `Content-Length` frame (`400`), an oversized `MAX_BODY_BYTES + 1024` frame (`413`), and a `DEMO_BODY_BYTES` frame (`200`).
- **Built-in Dares:** `Dare: Send CL + TE Smuggled Request` (`smuggling_alert`), `Dare: Send 256 KiB Oversized Body` (`payload_overflow`).

### M24 · Router, Middleware & Request Arena (`m24-router-arena`, `router_middleware.odin`, 14 min)
- **Concepts taught:** Zero-allocation REST path parameter extraction (`strings.has_prefix(path, "/api/v1/scores/")`, slicing `path[len(prefix):]` while rejecting empty or nested `/` segments), correlation IDs (`X-Request-Id` via `fmt.tprintf("req-%04d", req_seq)`), structured `core:log` output (`log.debugf`), zero-dependency browser CSRF defense (`if method == "POST" && sec_fetch_site == "cross-site" { return 403, ... }`), and O(1) per-request `virtual.Arena` cleanup via `defer destroy_req_arena(&arena, tracker)`.
- **Brass Diorama toy (`rest_router`):** Brass pneumatic switchboard stamping `X-Request-Id` tags, a `403 FORBIDDEN` CSRF drawbridge, and an amber memory sight-glass that floods when `defer destroy_req_arena` is omitted across 100 requests.
- **Mental-model bridge:** Express/Gin/FastAPI rely on GC to reclaim per-request strings and objects; in Odin, attaching a stack-rooted `virtual.Arena` + `defer virtual.arena_destroy` to `handle_api_request` frees every parsed header, JSON string, and formatted log line in one O(1) syscall even on early `403`/`404` returns.
- **Verification (Mode C + `Tracking_Allocator` + `Arena_Tracker`):** Runs `REQUEST_RUNS` (`4`) `GET /api/v1/scores/brass_bastion` calls plus a `POST /api/v1/scores/catbot86` with `sec_fetch_site = "cross-site"`, verifying `last_status == 200`, `last_game == "brass_bastion"`, non-empty `req_id`, `csrf_status == 403`, `tr.open_arenas == 0`, `tr.destroyed_arenas >= 5`, and `leaks == 0`.
- **Built-in Dares:** `Dare: Drop defer arena_destroy (100 Reqs)` (`arena_leak_flood`), `Dare: Send Cross-Site POST` (`csrf_blocked`).

### M25 · Typed JSON Contracts & Envelopes (`m25-json-contracts`, `contracts.odin`, 14 min)
- **Concepts taught:** Typed JSON decoding via `core:encoding/json` (`json.unmarshal(body, &input, allocator = alloc) or_return`), combining `json.Unmarshal_Error` and custom `Validation_Error` into `Api_Error :: union #shared_nil`, distinguishing `400 invalid_json` (malformed syntax) from `422 validation_failed` (domain bounds: `len(player) in 2..=24`, `game in {"catbot86", "brass_bastion"}`, `score in 0..=1_000_000`), and freeing unmarshaled string fields on `422` rejection so rejected requests leak `0 B`.
- **Brass Diorama toy (`rest_json`):** Hollerith schema assay scales with brass calipers snapping shut on out-of-range cheat scores (`422`) and a heavy `400 INVALID_JSON` stamp for broken syntax.
- **Mental-model bridge:** Instead of try/catch exception trees (Java/JS) or runtime reflection tags like `validator:"min=2,max=24"` (Go), Odin composes decode and domain errors into one value-typed `union #shared_nil`, propagates via `or_return`, and switches exhaustively to map each error variant to its exact HTTP status envelope.
- **Verification (Mode C + `Tracking_Allocator`):** Feeds 4 payloads into `decode_and_validate_score(body, tracked)` under `mem.Tracking_Allocator`: valid `kenji` score (`200 ok`), broken `"{score: NaN"` (`400 invalid_json`), `999999999` cheat score (`422 validation_failed`), and invalid `player`/`game`/`-5` payload (`422 validation_failed`), passing only when all 4 envelopes match and `leaks == 0`.
- **Built-in Dares:** `Dare: Send Broken JSON {score: NaN` (`malformed_json_jam`), `Dare: Submit 999M Cheat Score` (`cheat_score_422`).

### M26 · HMAC Auth & Token-Bucket Limiter (`m26-auth-ratelimit`, `auth_ratelimit.odin`, 15 min)
- **Concepts taught:** Two verified Odin `dev-2026-12` cryptography gotchas — `hmac.sum(.SHA256, mac[:], msg, key)` takes **`msg` BEFORE `key`**, and `crypto.compare_constant_time(mac[:], provided)` returns **`int` (`1` for equal, `0` otherwise), NOT `bool`**! Also covers `hex.decode(..., context.temp_allocator)`, thread-safe per-client `Token_Bucket` rate limiting under `if sync.guard(&b.mu)` returning `429 Too Many Requests` + `Retry-After` (`ceil((1.0 - b.tokens) / refill_per_sec)`), and atomic temp-file + `os.rename` persistence (plus the SQLite C FFI seam in `rest-api-starter/store.odin`).
- **Brass Diorama toy (`rest_auth_rl`):** Brass cryptographic wax-seal tumbler, timing-side-channel oscilloscope, and a cap-5 token-bucket hopper stamping `429 RETRY-AFTER: 1s` on bursts. Includes a **Source Dive (`D`)** showing `rest-api-starter/auth.odin` & `store.odin`.
- **Mental-model bridge:** Unlike Python's `hmac.new(key, msg, sha256)` or Node's `createHmac('sha256', key).update(msg)`, Odin's `hmac.sum` puts `msg` before `key`; comparing raw decoded bytes via `compare_constant_time == 1` eliminates timing side-channel leaks that ordinary `==` exposes.
- **Verification (Mode C + `Tracking_Allocator`):** Signs a JSON score payload with `hmac.sum(.SHA256, expected_mac[:], msg, secret)`, verifies `verify_hmac_signature` accepts valid signatures (`valid_ok && ct_ok`) and rejects a zeroed forged signature (`!forged_ok`), then bursts `BURST_REQUESTS` (`7`) calls at `allow_request(&bucket, now_ns)` against a cap-5 bucket — passing when `allowed == 5`, `limited == 2`, `max_retry >= 1`, and `leaks == 0`.
- **Built-in Dares:** `Dare: Wrong HMAC Key / Forged Signature` (`timing_leak_warn`), `Dare: Burst 12 Requests Against Cap-5 Bucket` (`rate_limit_burst`).

### M27 · Prod Ops, Drain & Ephemeral `:0` Tests (`m27-prod-ops`, `prod_ops.odin`, 15 min)
- **Concepts taught:** Production Kubernetes/load-balancer probe semantics (`/healthz` liveness staying `200` vs `/readyz` readiness flipping `200 → 503` when `sync.atomic_load(&ops.draining)` is true), lock-free atomic Prometheus text exposition (`_ = sync.atomic_add(&ops.requests_total, 1)` + `text/plain; version=0.0.4` on `/metrics`), and real parallel-safe integration testing using ephemeral loopback sockets (`net.listen_tcp({net.IP4_Loopback, 0})` + `net.bound_endpoint(listen_sock)`).
- **Brass Diorama toy (`rest_prod_ops`):** Full brass operations dashboard with live `/healthz` and `/readyz` status lamps, Prometheus `/metrics` pressure needle, `502 BAD GATEWAY` drain alarm, and live ephemeral port readout. Includes a **Source Dive (`D`)** showing `rest-api-starter/api_test.odin`.
- **Mental-model bridge:** Hardcoding port `8080` in integration tests causes flaky CI failures; binding `127.0.0.1:0` lets the OS assign a guaranteed-free port (just like Go's `httptest.NewServer`), while separating `/healthz` from `/readyz` lets Caddy/Kubernetes drain in-flight connections cleanly without `502 Bad Gateway` errors.
- **Verification (Mode C + Real Ephemeral `:0` TCP Server + `Tracking_Allocator`):** Binds a real OS TCP listener on `127.0.0.1:0`, spawns a background HTTP server thread invoking your `route_ops_endpoint(path, &ops)`, dials 4 real TCP requests (`GET /healthz` → `200`, `GET /readyz` → `200`, flips `sync.atomic_store(&ops.draining, true)`, `GET /readyz` → `503`, `GET /metrics` → `200` containing `http_requests_total` with `metrics_val >= 4`), joins/destroys the server thread, closes the socket, and verifies `leaks == 0`.
- **Built-in Dares:** `Dare: Keep /readyz = 200 During Shutdown` (`drain_502_hazard`), `Dare: Skip Atomic Counter` (`metrics_flatline`).

---

## End-of-Act "Build It Yourself" Blueprints (15 Projects)

Served via `GET /api/missions` (`blueprints[]`, defined in `server/blueprints.odin`) and displayed in the **Mission Map (`M`)** drawer, completing each Act unlocks **3 curated standalone projects** (`Warmup`, `Builder`, `Boss`) with step-by-step checklists and copyable `odin` verification commands:

### Act I · Brass Fundamentals Blueprints *(Unlocked at `M6`)*

| Project | Difficulty | Est. | Starter Dir | What You Build | Verify Command |
|---|---|---|---|---|---|
| **Workshop CLI Inventory Tool** | Warmup | 20 min | `exercises/` | CLI gear tracker using `os.args`, `[dynamic]Part`, and `core:encoding/json` save/load with `when ODIN_DEBUG` `Tracking_Allocator` (`0` leaks). | `odin run exercises/inventory -debug -- add brass_gear 4` |
| **CSV Brass Parts Sorter** | Builder | 25 min | `exercises/` | Stream CSV lines with `strings.split_lines_iterator`, price items via an enumerated `[Part_Kind]int` table, and sort descending with `slice.sort_by`. | `odin test exercises/csv_sorter -debug -strict-style -vet` |
| **Zero-Leak Log Tail & Filter** | Boss | 30 min | `exercises/` | Scan log files using `context.temp_allocator`, `Scan_Error :: union #shared_nil`, `or_return` propagation, and `@(test)` zero-leak verification. | `odin test exercises/log_tail -debug -strict-style -vet` |

### Act II · Raylib Platformer Blueprints *(Unlocked at `M12`)*

| Project | Difficulty | Est. | Starter Dir | What You Build | Verify Command |
|---|---|---|---|---|---|
| **Coyote Time & Jump Buffering** | Warmup | 20 min | `starter-project/` | Add `coyote_t` (`0.10s` ledge grace) and `jump_buf_t` (`0.12s` pre-land press) to `Player` in `starter-project/game.odin` with a `@(test)` proof. | `odin test starter-project -debug -strict-style -vet` |
| **Moving Brass Platforms & One-Way Ledges** | Builder | 35 min | `starter-project/` | Introduce `Platform_Kind :: enum { Solid, One_Way, Moving }` with pass-through jump-up ledges and horizontal carry velocity (`plat.vx * dt`). | `odin run starter-project -debug` |
| **Save/Load Custom Level Editor Slots** | Boss | 45 min | `starter-project/` | Bind `F5`/`F9` JSON level slots for F2-placed platforms and emit 8 `#soa` brass landing dust sparks via `queue_spark_burst` with `0` leaks. | `odin test starter-project -debug -strict-style -vet` |

### Act III · Brass Bastion Tower Defense Blueprints *(Unlocked at `M17`)*

| Project | Difficulty | Est. | Starter Dir | What You Build | Verify Command |
|---|---|---|---|---|---|
| **Frost Slow & Chain-Lightning Tesla Arcs** | Warmup | 25 min | `tower-defense-starter/` | Add `chain_jumps` to `Tower_Spec` so `.Tesla` impacts arc 60% damage to up to 2 nearby live creeps within `72px` without hitting recycled handles. | `odin test tower-defense-starter -debug -strict-style -vet` |
| **Multi-Spawn Dual-Lane Flow Field** | Builder | 35 min | `tower-defense-starter/` | Seed reverse BFS from `exits: []Coord` simultaneously, validate both spawns remain reachable in `can_place_tower`, and add an `F3` flow-arrow debug overlay. | `odin run tower-defense-starter -debug` |
| **Custom Aseprite Boss Creep + OOM Fuzz Test** | Boss | 45 min | `tower-defense-starter/` | Add a 2-frame `boss_walk` tag in `tools/gen_aseprite_sheets.py`, spawn a crowned wave-5 boss, and fuzz `Failing_Allocator` (`fail_after = 0..4`) under ASan. | `odin test tower-defense-starter -debug -sanitize:address` |

### Act IV · Concurrency Mastery Blueprints *(Unlocked at `M22`)*

| Project | Difficulty | Est. | Starter Dir | What You Build | Verify Command |
|---|---|---|---|---|---|
| **Parallel Directory Line & Token Counter** | Warmup | 20 min | `exercises/` | Fan out `.odin` files across `thread.Pool` (with `worker_count <= 0` guard), give each worker a local `virtual.Arena`, and fan results into `chan.Chan(File_Stats)`. | `odin test exercises/par_wc -debug -sanitize:address` |
| **Lock-Free Ring Telemetry Bus** | Builder | 35 min | `exercises/` | Fixed-size power-of-two SPSC ring buffer (`[256]Event`) using atomic `head`/`tail` indices, stress-tested across 100,000 events with `sync.Barrier` + ASan. | `odin test exercises/ring_bus -debug -sanitize:address` |
| **Bounded Priority Job Scheduler with 503 Shedding** | Boss | 45 min | `exercises/` | Combine bounded `high_q`/`low_q` channels (`chan.try_send` returning `503`), priority-first `try_recv`, atomic `draining` flag, and `wait_group_wait_with_timeout`. | `odin test exercises/priority_sched -debug -strict-style -vet` |

### Act V · Production REST API Blueprints *(Unlocked at `M27`)*

| Project | Difficulty | Est. | Starter Dir | What You Build | Verify Command |
|---|---|---|---|---|---|
| **Wire Catbot '86 / Brass Bastion Live Score Submit** | Warmup | 25 min | `rest-api-starter/` | Sign game-over payloads via `hmac.sum(.SHA256, mac[:], body, secret)` and `POST /api/v1/scores` on a background thread using `core:net`. | `odin test rest-api-starter -debug -strict-style -vet` |
| **Sliding-Window Per-Route Rate Limiter & `/metrics` Histograms** | Builder | 35 min | `rest-api-starter/` | Key token buckets by `client_ip:route` in `auth.odin` and export atomic microsecond latency histogram buckets (`<1ms`, `<5ms`, `<25ms`, `+Inf`) on `/metrics`. | `odin test rest-api-starter -debug -sanitize:address` |
| **Swap JSON Store to SQLite via Odin C FFI** | Boss | 45 min | `rest-api-starter/` | Bind `foreign import sqlite "system:sqlite3"` behind `store.odin` (`store_add_score` / `store_list_scores`) and keep all `:0` HTTP tests green with `0` leaks. | `odin test rest-api-starter -debug -strict-style -vet` |

---

## Extreme-Value & Creative Reaction Tags (`Workshop Quirks`)

Evaluated in `evaluate_mission_outcome` (`server/telemetry.odin` for `M1–M12`) and `evaluate_act3_5_outcome` (`server/telemetry_act3_5.odin` for `M13–M27`), animated in `web/stage.js`, `web/stage_act3.js`, and `web/stage_act4_5.js` with procedural foley in `web/audio.js`:

### Acts I–II Quirks (`M1–M12`)

| Reaction ID | Mission | Trigger Condition | Stage Animation & Audio |
|---|---|---|---|
| `shy_whisper` | M1 | Empty `stdout` | Tiny `"..."` whisper bubble from Catbot |
| `megaphone_blast` | M1 | `stdout` > 60 chars or > 2 lines | Megaphone blast rattling the overhead desk lamp |
| `cubby_frost` | M2 | `fuel < 0` or `coins < 0` | Frost crystals coat the wooden RAM cubbies |
| `cubby_overflow` | M2 | `fuel > 9999` or `coins > 9999` | Brass cubby latch bursts open, spilling gears |
| `steam_governor` | M3 / Any | Execution hits `2.5s` timeout or `steps > 50_000` | Brass Steam Governor hisses (`steam_overdrive`) and reaps process group cleanly |
| `quiet_belt` | M3 | `steps == 0` | Dust motes drift over a motionless belt |
| `reverse_conveyor` | M3 | `speed < 0` (`steps < 0`) | Conveyor rolls crates backward up the chute |
| `off_by_one` | M3 | Incomplete sort (`!sorted_ok`) | Belt stutters with a stray unsorted gear |
| `photocopy_trap` | M4 | Value-copy `heal(cat)` leaves real `cat.hp < max_hp` | Photocopier heals a paper Catbot and tosses it into the wastebasket |
| `brass_wire_heal` | M4 | `c: ^Cat` pointer wire heals `cat.hp >= max_hp` | Coiled brass wire glows and fills 3/3 hearts |
| `creative_return_copy` | M4 | Heals `cat` without a pointer parameter | Passes while celebrating return-by-value and hinting at `^Cat` |
| `supercharged_cat` | M4 | `cat.hp >= 10` (e.g. `c.hp = 99`) | Golden sparks and orbiting brass halo hearts |
| `dizzy_snooze` | M4 | `cat.hp <= 0` | Catbot folds brass ears into standby snooze |
| `ghost_coins` | M5 | `collected == 0` in caller's slice | Ghost overlays shimmer while real coins stay untouched |
| `massive_hoard` | M5 | `collected >= 10` | Overflowing brass coin shower |
| `trapdoor_early` | M6 | Lexical inner `{ defer tag = "inner_first" }` fires before outer scope | Trapdoor clicks shut early, proving lexical `defer` |
| `leak_tubes` | M6, M11, M20 | `leaks > 0`, `leaked_bytes > 0`, `temp_leaked_bytes > 0`, or `arena_leaks > 0` | Vacuum tubes pulse ruby with exact leaked heap/temp/arena counts |
| `bad_free_spark` | M6, M11 | `bad_frees > 0` | Brass fuse cap pops with a warning spark |
| `clean_or_return` | M6 | Missing-file test returned non-nil `Crate_Error` cleanly | `or_return` latch snaps shut cleanly |
| `missing_close_window` | M7 | `window_opened && !window_closed` | Unlatched viewport warning |
| `zero_frames` / `hyper_frames` | M7 | `frames == 0` / `frames >= 10` | Frozen shutter vs. high-speed brass shutter |
| `lamp_bonk` | M8 | `JUMP_VEL < -700.0` | **CLANG!** Catbot rockets into the overhead desk lamp with swinging physics & sparks |
| `desk_squash` | M8 | `JUMP_VEL > 0.0` | **SPLAT!** Positive Y velocity squashes Catbot flat into the walnut desk |
| `zero_g` | M8 | `GRAVITY <= 0.0` | Catbot floats upside-down among the workshop rafters |
| `lead_brick` | M8 | `GRAVITY > 2200.0` | **THUD!** Heavy impact rattles the desk and vacuum tubes |
| `unflipped_sprite` | M9 | `!mirrored` (`srcrec.width >= 0` when facing left) | Moonwalking Catbot |
| `inverted_dest` | M9 | `dstrec.width <= 0` or `dstrec.height <= 0` | Inside-out blueprint tape |
| `giant_sprite` | M9 | `dstrec.width > 256` | Kaiju Catbot towering under the lamp shade |
| `forward_skip_bug` | M10 | Forward loop skips swapped brick (`removed == 1, remaining == 2`) | Overlapping brick left behind on the blueprint mat |
| `zoom_microscope` / `zoom_telescope` | M10 | `camera.zoom > 3.0` / `< 0.35` | Extreme microscope wood-grain vs. tiny telescope zoom |
| `zero_leak_tubes` | M11 | `built_tiles >= 24` with `0 B` heap & `0 B` temp leaks | Calm amber vacuum-tube glow |
| `aba_hijack` | M12 | Stale `{idx = 0, gen = 1}` handle accepted on `gen = 3` slot | Zap! Stale handle hijacks the recycled brass drone |
| `firework_finale` | M12 | `spark_count >= 32` | Grand brass firework fountain across the workshop |

### Acts III–V Quirks (`M13–M27`)

| Reaction ID | Mission | Trigger Condition | Stage Animation & Audio |
|---|---|---|---|
| `path_blocked` | M13 | Choke tile allowed (`path_blocked \|\| !placed_rejected`) | Clockwork creeps bonk into the sealed brass wall with cartoon `?` bubbles |
| `turbo_path` | M13 | Diagonal neighbors shorten path below `17` cardinal steps | Creeps zip diagonally across tiles in electric lightning trails |
| `hyper_anim` | M14 | `FRAME_MS <= 5` (`frame_ms > 0`) | Brass turret spins into a comic golden afterimage blur |
| `sniper_globe` | M14 | `tower_range >= 900.0` | Comical brass telescope extends across the entire workshop bench |
| `aba_missile_hijack` | M15 | Stale `{idx = 0, gen = 1}` missile damages recycled `gen = 2` slot | Alarm bell rings as a mid-air missile swerves into a newborn creep |
| `nuke_bench` | M15 | `SPLASH_RADIUS > 200.0` | **KABOOM!** Mega blast shakes the workbench and hanging desk lamp |
| `infinite_gold_glitch` | M16 | Negative tower cost inflates `gold_left > 200` | Coin purse overflows in a spinning brass coin cascade |
| `ludicrous_speed` | M16 | Unclamped `speed_mult > 4.0` | Clockwork creeps streak into horizontal brass speedlines |
| `leak_alarm` | M17 | `wave_leaks > 0 \|\| leaked_bytes > 0` | Red brass leak gauge flashes exact leaked byte counts from `Tracking_Allocator` |
| `oom_crash` | M17 | `!oom_handled` under `Failing_Allocator` injection | Vacuum tubes dim when `.Out_Of_Memory` is silently swallowed |
| `data_race_corrupt` | M18 | Missing `sync.guard(&s.mu)` (`!lock_used \|\| race_detected`) | Twin brass robot arms clank mid-air and drop gears short of `8,000` |
| `forgotten_join` | M18 | Reading `hopper.count` before `thread.join` (`actual < expected`) | Arms keep swinging while the gauge displays a stale early count |
| `tube_stall` | M19 | Producer omits `chan.close(ch)` (`!chan_closed`, 250ms watchdog) | Capsules jam inside the pressurized glass tube until the relief valve hisses |
| `tiny_buffer_burst` | M19 | Clean pass with `sent_count >= 32` through tight buffer (`BUF_CAP :: 1`) | 32 brass capsules pulse back-to-back through a 1-slot pneumatic tube |
| `pool_zero_stall` | M20 | `WORKERS <= 0` guarded cleanly | Manifold levers lock shut with a "0 Workers Seated" warning lamp |
| `pool_overdrive` | M20 | Clean pass with `WORKERS >= 32` (`64` pistons) | 64 miniature brass pistons blur in steam-cloud overdrive with `0` leaks |
| `cas_starvation_storm` | M21 | Naive non-atomic write clobbers peak (`actual_count < 9000`) | Sparks fly as the pressure needle snaps backward from `9,000` down to `500` |
| `hard_kill_leak` | M21 | Worker ignores `stop_flag` (`!drained_cleanly \|\| arena_leaks > 0`) | Red `SIGTERM` lamp flashes while orphaned worker arenas stay lit |
| `deadlock_freeze` | M22 | AB/BA lock-order inversion caught by 150ms watchdog | Both brass vault gears lock teeth under frost lights until watchdog snaps |
| `queue_backpressure` | M22 | Clean pass with `rejected_503 >= 20` (32-job flood into cap-4 queue) | Excess brass tokens deflect cleanly into the `503 BUSY` overflow tray |
| `smuggling_alert` | M23 | `Transfer-Encoding` or duplicate `Content-Length` not rejected (`400`) | Telegraph intake gate sounds the red CL+TE HTTP smuggling alarm |
| `payload_overflow` | M23 | `DEMO_BODY_BYTES` triggers `413 Payload Too Large` (256 KiB dare) | Cargo scale tips immediately with `413` before allocating body bytes |
| `arena_leak_flood` | M24 | Missing `defer destroy_req_arena` (`arena_leaks > 0`) | Amber request-arena sight-glass floods across 100 rapid requests |
| `csrf_blocked` | M24 | `Sec-Fetch-Site: cross-site` `POST` returns `403` | Brass drawbridge lifts with `403 FORBIDDEN` |
| `malformed_json_jam` | M25 | Broken syntax (`{score: NaN`) triggers `400 invalid_json` | Brass stamp thumps `400 INVALID_JSON` with `0` leaked bytes |
| `cheat_score_422` | M25 | Out-of-bounds score (`999M`) hits `422 validation_failed` (or slips through) | Validation calipers snap shut on out-of-range cheat scores |
| `timing_leak_warn` | M26 | Wrong HMAC key (`401`) or non-constant-time / swapped `(key, msg)` check | `401 UNAUTHORIZED` padlock clicks shut or timing-scope alarm trips |
| `rate_limit_burst` | M26 | Clean pass with `rate_limited >= 7` (12-request burst against cap-5) | Token hopper empties and stamps `429 RETRY-AFTER: 1s` on excess bursts |
| `drain_502_hazard` | M27 | `/readyz` keeps returning `200` while `ops.draining` is true | Load-balancer dial flashes `502 BAD GATEWAY` as traffic hits a draining socket |
| `metrics_flatline` | M27 | `/metrics` stays at `0` (`metrics_requests == 0`) | Prometheus gauge needle stays flatlined at `0` despite live traffic |

---

## Standalone Graduation Projects

Four complete Odin packages ship directly inside this repository so learners can step seamlessly from the browser sandbox into native desktop binaries, tests, and production deployments:

### 1. Catbot '86 Platformer — [`starter-project/`](../starter-project/README.md) (`package game`)
A zero-asset, runnable 60 Hz Odin + `vendor:raylib` desktop platformer consolidating **Act I–II (`M1–M12`)**:
- `main.odin` — `when ODIN_DEBUG` `mem.Tracking_Allocator` (using Odin's rule that `when` does **not** open a lexical scope), procedural sprite & audio synthesis, 60 Hz loop, `free_all(context.temp_allocator)` per frame.
- `workshop_tuning.odin` — `JUMP_VEL` and `GRAVITY` constants (automatically swapped in an isolated temp copy when clicking **Launch Raylib**).
- `game.odin` — Pure headless simulation (zero `vendor:raylib` imports): `[Anim_Kind]Anim`, `for &coin`, `#reverse for` + `unordered_remove`, `union #no_nil`, `distinct u32` IDs, `bit_set`, `#soa[MAX_SPARKS]Spark`, `[dynamic; 16]Spark`, and generational `Entity_Handle`.
- `level.odin` — Persistent `virtual.Arena` storage + modern `core:os` & JSON save/load with `union #shared_nil` and `or_return`.
- `game_test.odin` — Headless `@(test)` suite verifying physics, serialization, `#soa`, generational handles, and **0 leaks / 0 bad frees**.

```bash
odin check starter-project -strict-style -vet
odin test starter-project -debug -strict-style -vet
odin run starter-project -debug
```

### 2. Brass Bastion Tower Defense — [`tower-defense-starter/`](../tower-defense-starter/README.md) (`package td_game`)
A playable Aseprite-powered 60 Hz Odin + `vendor:raylib` Tower Defense consolidating **Act III (`M13–M17`)**:
- `aseprite.odin` + `assets/*.{png,json}` — Compile-time `#load` embedded pixel-art sheets (`clockwork_creep`, `brass_towers`, `fx_sparks`), `rl.LoadImageFromMemory`, `rl.SetTextureFilter(tex, .POINT)`, and `forward`/`pingpong` `frameTags` playback.
- `grid.odin` — Fixed-capacity stack reverse BFS flow field with speculative `defer` choke-point validation.
- `game.odin` & `workshop_tuning.odin` — `[Tower_Kind]Tower_Spec`, `.First`/`.Closest`/`.Strongest` targeting AI, `{idx, gen}` creep handles, `#soa[MAX_SPARKS]Hit_Spark`, `union #no_nil` upgrades, and numeric tuning synced from **Launch Tower Defense**.
- `game_test.odin` — Table-driven BFS tests, Aseprite animation tests, ABA fizzle tests, `Tracking_Allocator` zero-leak checks, and custom `Failing_Allocator` OOM fault injection (AddressSanitizer clean).

```bash
make assets
odin test tower-defense-starter -debug -strict-style -vet
odin test tower-defense-starter -debug -sanitize:address
odin run tower-defense-starter -debug
```

### 3. Brass Arcade Leaderboard REST API — [`rest-api-starter/`](../rest-api-starter/README.md) (`package leaderboard_api`)
A deployable, zero-dependency pure-Odin HTTP/1.1 service consolidating **Act IV–V (`M18–M27`)** and pairing with both desktop games:
- `http.odin` & `router.odin` — Hardened HTTP/1.1 framing (`431`/`413`/`400` smuggling defense, slowloris deadlines), `:game` routing, `X-Request-Id`, `Sec-Fetch-Site: cross-site` `403`, per-request `virtual.Arena`, and `400`/`422` JSON validation via `union #shared_nil` + `or_return`.
- `auth.odin` & `store.odin` — Constant-time HMAC-SHA256 (`hmac.sum(.SHA256, dst, msg, key)` + `compare_constant_time == 1`), mutex Token-Bucket `429 Retry-After`, `sync.RW_Mutex` leaderboard with atomic temp-file + `os.rename` persistence, and a documented `foreign import sqlite "system:sqlite3"` C FFI seam.
- `main.odin`, `api_test.odin`, `Caddyfile`, & `Dockerfile` — `/healthz`, `/readyz` (`200 → 503` on `SIGTERM`/`SIGINT`), atomic Prometheus `/metrics`, ephemeral `:0` loopback integration tests (ASan clean), automatic-TLS reverse proxy config, and non-root multi-stage container build.

```bash
odin test rest-api-starter -debug -strict-style -vet
odin test rest-api-starter -debug -sanitize:address
odin run rest-api-starter -debug -- --port 8080 --hmac-secret "my-arcade-secret" --data-file /tmp/scores.json
```

### 4. Capstone Breakout — [`exercises/capstone-breakout/`](../exercises/capstone-breakout/SPEC.md) (`package breakout`)
Your blank-file 60 Hz Breakout capstone:
1. Implement `init_game`, `destroy_game`, `step_paddle`, `step_ball`, and `prune_dead_bricks` in pure headless `logic.odin`.
2. Turn the failing starter `@(test)` suite green with `odin test exercises/capstone-breakout -debug -strict-style -vet` (`0` leaks).
3. Complete the `vendor:raylib` drawing calls in `main.odin` (`DrawRectangleRec`, `DrawCircleV`, `#soa` spark loop) and play your own 60 Hz Breakout game with `odin run exercises/capstone-breakout -debug`.
