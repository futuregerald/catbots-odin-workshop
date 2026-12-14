# Curriculum Deep Dive — Catbot's Odin Workshop

Catbot's Odin Workshop teaches idiomatic modern **Odin (`dev-2026-12`)** from line 0 to a zero-leak, 60 FPS **`vendor:raylib`** desktop game across **12 bite-sized missions** (`8–15 min` each) plus two standalone graduation projects.

---

## Pedagogical Principles

1. **Zero-forward-reference ordering & guided line-by-line walkthrough (Line 0 upward):** Every concept builds strictly on what the learner has already touched. Mission 1 explains every token of a 4-line Odin file (`package main`, `import "core:fmt"`, `main :: proc()`, `fmt.println(...)`) before introducing variables, loops, or pointers. Every mission (`M1–M12`) auto-starts on **Line 1/N** of Kenji's guided walkthrough (`← Prev · Line 1/N · Next → · Goal`), pairing each line with its bench toy and plain-English explanation.
2. **Always-on Beginner Reference (48-Term Field Manual + Clickable Term Explainers):** Learners never have to guess what `f32`, `proc`, `->`, `::`, `:=`, `^T`, `defer`, or `#soa` mean:
   - **Key Terms row:** Every mission surfaces 5–7 curated brass term pills (`MISSION_TERMS` in `web/glossary.js`) right inside Kenji's strip.
   - **Clickable inline Odin chips (`.term-inline`):** Code terms inside Kenji's prose and compiler tips resolve automatically via `resolveInlineTermId` and open the anchored **Brass Term Explainer** overlay — showing plain-English meaning, valid values & inputs, a copyable real Odin snippet, a common gotcha, mission cross-links, and an official `odin-lang.org` docs link.
   - **Searchable Odin Beginner's Field Manual (`G`):** Houses **48 beginner-zero entries** across **7 topic categories** (`Basics`, `Types`, `Procedures`, `Loops`, `Memory`, `Data`, `Raylib`, plus `All`), searchable by keyword, Odin symbol, or mission number (`M1`–`M12`).
3. **Physical toys unlock only when taught:** The Brass Diorama stage never dumps abstract syntax tables or future concepts onto the screen. RAM cubbies appear when learning `::` vs `:=`, a photocopier vs. brass pointer wire appears in Mission 4, glowing vacuum tubes appear when learning heap/temp allocators in Missions 6 and 11, and Raylib hardware appears only in Act II.
4. **Real Odin compiler diagnostics with Kenji translations:** User code is compiled with the real local `odin` binary (`odin build -debug`). Temporary directory prefixes (including macOS `/private/var/...` aliases) are stripped cleanly, error locations pin straight to the editor gutter, and `friendly_compiler_tip` in `server/telemetry.odin` translates common Go/JS/C habits (`func main()`, read-only `for` loop values, immutable parameters, implicit `int`↔`f32` mixing, `distinct` mismatches, non-exhaustive `switch`) into clear Odin guidance.
5. **Open-ended behavioral verification (never string matching):** Every mission runs your compiled binary inside a behavioral Odin harness (`Mode A`, `Mode B`, or `Mode C`). You can name local variables anything you like, structure helper expressions freely, or solve a problem in an unexpected way — the bench checks **observed runtime behavior**, not source-code regexes.
6. **Failure as comedy:** Extreme or buggy inputs are rewarded with custom stage animations, synthesized Web Audio foley, Kenji commentary, and persistent **Workshop Quirk** discoveries (auto-saved in browser `localStorage` under `odin_lab_state_v1`) rather than sterile red `FAIL` banners.

---

## Behavioral Harness Modes

The sandbox builder (`build_mission_sandbox_files` in `server/missions.odin`) pairs your `user.odin` with a mission harness and a cryptographic 16-hex-char per-run nonce (`@@CATBOT_EVENT_<nonce> <json>`):

| Mode | Enum Value | Missions | How It Works |
|---|---|---|---|
| **Mode A** | `Standalone_Main` | `M1` | You write `main :: proc()`. `bench_fini.odin` attaches an `@(fini)` procedure that emits the nonced telemetry event after `main` exits, and the evaluator inspects your clean `stdout`. |
| **Mode B** | `Bench_State_Fini` | `M4`, `M7` | You write `main :: proc()` against shared package-level state (`bench_state.odin` declares `Cat` and `cat` in `M4`; `./mock_rl` provides headless Raylib state in `M7`). `bench_fini.odin` runs at `@(fini)` — using Odin's runtime `type_info_of(type_of(heal))` reflection in `M4` to distinguish `^Cat` pointer wiring from return-by-value solutions. |
| **Mode C** | `Tracking_Harness` | `M2`, `M3`, `M5`, `M6`, `M8–M12` | You implement specific Odin procedures without defining `main`. `bench_main.odin` drives your procedures with test cases, dual `mem.Tracking_Allocator` wrappers (`M6`, `M11`), or mock Raylib probes (`M8–M10`) and emits nonced JSON telemetry. |

> **Mock `vendor:raylib` in `M7–M10`:** When `mission.uses_mock_rl` is `true`, the sandbox stages a pure-Odin headless `mock_rl/raylib.odin` package and rewrites `import rl "vendor:raylib"` to `import rl "./mock_rl"` inside the temporary build directory. Learners write 100% authentic `vendor:raylib` code that compiles and executes in `<200ms` with zero Cocoa/OpenGL window hang. Clicking **Launch Raylib** always builds and runs the real bundled `vendor:raylib` in `starter-project/`.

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
- **Mental-model bridge:** Unlike C/C++, uninitialized variables never hold garbage; unlike JS/C, Odin refuses silent `int` → `f32` coercions.
- **Verification (Mode C):** Calls `compute_charge()`, verifies zero-init (`zero_probe: int == 0`), rejects negative `fuel`/`coins` with `cubby_frost`, and passes when `charge >= 100.0`.
- **Built-in Dares:** `Try Missing f32() Cast`, `Try Negative Fuel (-10)` (`cubby_frost`), `Try Huge Fuel (25000)` (`cubby_overflow`).

### M3 · The Brass Gear Conveyor (`m3-conveyor`, `conveyor.odin`, 10 min)
- **Concepts taught:** Single loop keyword `for`, half-open range `0 ..< len(speeds)`, inclusive range `40 ..= 140`, automatic-break `switch` with range cases.
- **Brass Diorama toy (`gear_conveyor`):** Motorized brass conveyor belt dropping gears through a sorting gate into Slow, Cruise, and Turbo bins, guarded by a 2.5s Brass Steam Governor.
- **Mental-model bridge:** `switch` breaks automatically after every `case` (no accidental C fallthrough) and accepts numeric ranges natively.
- **Verification (Mode C):** Feeds `[5]int{15, 40, 95, 140, 210}` into `sort_conveyor`, checks boundary calls on `speed_tier(0, 39, 40, 140, 141)`, and verifies all 5 steps sort cleanly (`slow=1, cruise=3, turbo=1`).
- **Built-in Dares:** `Try Infinite Loop (for {})` (trips the 2.5s `steam_governor`), `Try 0 Belt Steps` (`quiet_belt`).

### M4 · Photocopy vs. Brass Wire (`m4-wire`, `wire.odin`, 12 min)
- **Concepts taught:** Value semantics (immutable procedure parameters), pointer types `^T`, address-of `&cat`, automatic struct pointer dereferencing (`c.hp` instead of C's `c->hp`).
- **Brass Diorama toy (`photocopy_wire`):** Office photocopier spitting a healed paper Catbot into a wastebasket vs. a glowing coiled brass pointer wire plugged straight into Catbot's heart meter.
- **Mental-model bridge:** Odin uses `^T` for pointer types (instead of C/Go `*T`) and auto-dereferences struct pointers on `.field` access.
- **Verification (Mode B + Runtime Reflection):** Runs `main()` against `cat := Cat{hp = 1, max_hp = 3}`. At `@(fini)`, `bench_m4_fini` inspects `cat.hp` AND uses `type_info_of(type_of(heal))` to check whether `heal`'s first parameter is a pointer (`^runtime.Type_Info_Pointer`). Wiring `c: ^Cat` + `heal(&cat)` triggers `brass_wire_heal`; healing via return-by-value also passes with `creative_return_copy`; setting `hp = 99` triggers `supercharged_cat`!
- **Built-in Dares:** `Run Photocopy Trap` (`photocopy_trap`), `Try Supercharged (hp = 99)` (`supercharged_cat`), `Try Power Down (hp = 0)` (`dizzy_snooze`).

### M5 · Coin Tray & Pointer Loops (`m5-slices`, `coins.odin`, 12 min)
- **Concepts taught:** `struct`, `enum`, enumerated arrays `[Coin_Kind]int`, slices `[]Coin` (`{ptr, len}`), mutating slice elements in place with `for &coin in coins`, and zero-malloc C-string formatting via `fmt.ctprintf` on `context.temp_allocator`.
- **Brass Diorama toy (`coin_tray`):** Brass coin tray showing ghosted overlays when iterating by copy (`for coin in coins`) vs. real coins snapping into the tray and stamping the HUD label.
- **Mental-model bridge:** Odin prevents accidental mutation of `for item in slice` copies at compile time; `[Enum]T` guarantees every enum variant maps to a slot with zero bounds bugs.
- **Verification (Mode C):** Passes a 4-coin slice (3 in range, 1 out of range) to `collect_coins(40.0, coins[:])`, counts how many coins actually mutated `collected == true` in the caller's array (`>= 3`), checks `score >= 16`, and verifies a non-empty `cstring` HUD label.
- **Built-in Dare:** `Run Ghost Coins Bug` (`ghost_coins`).

### M6 · Vacuum Tubes & Zero Leaks (`m6-tubes`, `tubes.odin`, 15 min)
- **Concepts taught:** Growable `[dynamic]T` and `map[K]V` with explicit `mem.Allocator`, `or_else` map lookup defaults, **lexical** `defer` (fires at end of `{ }` block, unlike Go's function-end `defer`), modern `core:os` (`os.write_entire_file` / `os.read_entire_file` returning `(data, err)`), `core:encoding/json`, `union #shared_nil` error unions (`Crate_Error`), `or_return`, and `defer free_all(context.temp_allocator)`.
- **Brass Diorama toy (`vacuum_tubes`):** Three glass vacuum tubes (Heap, Temp, and Trapdoor/JSON) that glow ruby with exact leaked byte counts and calm into tungsten amber at `0 B` leaked.
- **Mental-model bridge:** Explicit allocators + `defer delete` eliminate garbage-collection frame spikes; `or_return` composes `os.Error` and `json.Marshal_Error` seamlessly through `union #shared_nil`.
- **Verification (Mode C + Dual `Tracking_Allocator`):** Wraps **both** `context.allocator` and `context.temp_allocator` in separate `mem.Tracking_Allocator` instances, runs `archive_crates` on a valid path and on a nonexistent directory (testing `or_return` error propagation), restores original allocators before marshaling telemetry, and passes only when `crate_count >= 3`, `total_weight > 0`, `leaks == 0`, `bad_frees == 0`, and `temp_leaked_bytes == 0`.
- **Built-in Dare:** `Run Leaking Starter` (`leak_tubes`).

---

## Act II: Plugging In `vendor:raylib` (`M7–M12`)

### M7 · Raylib 60 FPS Cartridge Window (`m7-window`, `window.odin`, 10 min)
- **Concepts taught:** `import rl "vendor:raylib"`, `rl.InitWindow`, `defer rl.CloseWindow()`, `for !rl.WindowShouldClose()`, `rl.BeginDrawing()`, `rl.ClearBackground`, `rl.EndDrawing()`.
- **Brass Diorama toy (`raylib_window`):** Brass cartridge viewport slot with mechanical frame shutter and window-latch indicator.
- **Verification (Mode B + Mock `rl`):** Runs user `main()` against `mock_rl` (which closes cleanly after `max_frames = 3`). At `@(fini)`, verifies `window_opened`, `window_closed`, and `frames >= 1`.
- **Built-in Dare:** `Run Missing CloseWindow` (`missing_close_window`).

### M8 · Jump Arcs & The Desk Lamp (`m8-physics`, `physics.odin`, 12 min)
- **Concepts taught:** Screen-space Y-down physics (`JUMP_VEL < 0`, `GRAVITY > 0`), delta-time clamping (`dt := min(raw_dt, 0.05)`), leading-dot enum inference (`rl.IsKeyPressed(.SPACE)`), and pointer output parameters (`y, vy: ^f32`).
- **Brass Diorama toy (`raylib_physics`):** Interactive mini-platformer right on the stage (`A`/`D` or Arrows + `Space` / on-stage buttons) with collectible coins, shelves, and a physics-driven swinging overhead brass desk lamp!
- **Verification (Mode C + Mock `rl`):** Simulates 120 frames at `1/60s` plus a `0.5s` frame-spike probe to verify `dt` clamping. Reads `JUMP_VEL` and `GRAVITY` directly from the compiled Odin binary (so expressions like `f32(-360 * 4)` evaluate accurately!), fires extreme-value comedy reactions outside safe ranges, and passes when `jumped`, `clamped_dt`, and `apex_height >= 55.0`. Also syncs your tuned `JUMP_VEL` / `GRAVITY` to the topbar **Launch Raylib** button.
- **Built-in Dares:** `JUMP_VEL :: -1500` (`lamp_bonk`), `JUMP_VEL :: 300` (`desk_squash`), `GRAVITY :: 0` (`zero_g`), `GRAVITY :: 3000` (`lead_brick`).

### M9 · Zoetrope Sprite Slicing (`m9-sprites`, `sprites.odin`, 12 min)
- **Concepts taught:** `rl.DrawTexturePro(sheet, srcrec, dstrec, origin, rotation, tint)`, sprite-sheet cell slicing, bottom-center foot pivot `origin`, and horizontal mirroring via negative `srcrec.width` (while keeping `dstrec` positive).
- **Brass Diorama toy (`zoetrope_sprites`):** Spinning brass zoetrope drum and Catbot running left/right on the bench — moonwalking backward until `srcrec.width` is negated! Includes a curated **Source Dive (`D`)** showing the real `vendor/raylib/raylib.odin` signature.
- **Verification (Mode C + Mock `rl`):** Calls `draw_catbot_sprite` twice (`facing_left = false` and `true`) and verifies `draw_calls >= 2`, positive `dstrec` dimensions, and `mirrored == true`.
- **Built-in Dares:** `Run Moonwalk Bug` (`unflipped_sprite`), `Dare: Kaiju Catbot (320×320)` (`giant_sprite`).

### M10 · Camera2D & Reverse Erase (`m10-camera`, `camera.odin`, 12 min)
- **Concepts taught:** `rl.Camera2D{offset, target, zoom}`, `rl.GetScreenToWorld2D(mouse_screen, cam)`, O(1) swap-removal with `unordered_remove`, and why `#reverse for p, i in plats` prevents skipping adjacent matching items.
- **Brass Diorama toy (`camera_editor`):** Interactive blueprint mat (click to place/remove bricks!) with a brass magnifying lens and sweeper arm showing the forward-loop skip bug live.
- **Verification (Mode C + Mock `rl`):** Places two overlapping bricks at indices `0` and `1` plus a distant brick at index `2`, maps the target world point through your `make_workshop_camera()`, calls `erase_platforms_at`, flags `forward_skip_bug` if only 1 brick was removed, and passes when `removed >= 2` and `remaining == 1`.
- **Built-in Dares:** `Run Forward-Skip Bug` (`forward_skip_bug`), `Dare: Microscope Zoom (4.5×)` (`zoom_microscope`).

### M11 · Arenas & The Implicit Context (`m11-arena`, `arena.odin`, 15 min)
- **Concepts taught:** Odin's implicit `context`, `core:mem/virtual` growing `Arena` (`virtual.arena_init_growing`, `virtual.arena_allocator`, `defer virtual.arena_destroy`), and per-frame `defer free_all(context.temp_allocator)`.
- **Brass Diorama toy (`arena_tubes`):** Dual vacuum tubes showing exact leaked heap bytes (`192 B` for 24 `int` tiles) and temp bytes (`128 B` scratch buffer) until moved into a destroyed arena and flushed temp allocator.
- **Verification (Mode C + Dual `Tracking_Allocator`):** Wraps both `context.allocator` and `context.temp_allocator`, calls `build_workshop_frame(24)`, and passes when `built_tiles >= 24`, `leaks == 0`, `bad_frees == 0`, and `temp_leaked_bytes == 0`.
- **Built-in Dare:** `Run Dual-Leak Starter` (`leak_tubes`).

### M12 · Grand Brass Cartridge Finale (`m12-finale`, `finale.odin`, 15 min)
- **Concepts taught:** Exhaustive `union #no_nil` (`Game_Screen`) + `switch _ in s` (and `#partial switch`), `distinct u32` IDs (`Player_Id` vs `Drone_Id`), `bit_set[Status_Flag; u8]` (`in` / `not_in`), `#soa[MAX_SPARKS]Spark` Structure-of-Arrays, fixed-capacity `[dynamic; 16]Spark`, `when ODIN_DEBUG`, and generational `{idx, gen}` slot handles preventing ABA bugs.
- **Brass Diorama toy (`grand_finale`):** Full workshop switchboard, drone-slot shield (zapping the recycled drone on ABA hijack!), and `#soa` firework spark emitter.
- **Verification (Mode C):** Spawns drone slot 0 at `gen = 1`, recycles slot 0 at `gen = 3`, tests both stale handle `h1` (must reject) and live handle `h2` (must resolve), verifies `screen_name`, `bit_set`, `distinct` ID, and `#soa` `emit_sparks` (`36` sparks triggers `firework_finale`).
- **Built-in Dare:** `Run ABA Stale-Handle Bug` (`aba_hijack`).

---

## Extreme-Value & Creative Reaction Tags (`Workshop Quirks`)

Every reaction below is evaluated in `evaluate_mission_outcome` (`server/telemetry.odin`) and animated in `web/stage.js` + `web/audio.js`:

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
| `leak_tubes` | M6, M11 | `leaks > 0`, `leaked_bytes > 0`, or `temp_leaked_bytes > 0` | Vacuum tubes pulse ruby with exact leaked heap/temp byte counts |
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

---

## Post-Mission 12 Graduation Guide

### 1. Tour [`starter-project/`](../starter-project/README.md) (`package game`)
A zero-asset, runnable 60 Hz Odin + `vendor:raylib` desktop platformer that puts every concept from `M1–M12` into one cohesive package:
- `main.odin` — `when ODIN_DEBUG` `mem.Tracking_Allocator` (taking advantage of Odin's rule that `when` does **not** open a lexical scope), procedural sprite & audio synthesis, 60 Hz loop, `free_all(context.temp_allocator)` per frame.
- `workshop_tuning.odin` — `JUMP_VEL` and `GRAVITY` constants (automatically swapped in an isolated temp copy when launching from the web workshop).
- `game.odin` — Pure headless simulation (zero `vendor:raylib` imports): `[Anim_Kind]Anim`, `for &coin`, `#reverse for` + `unordered_remove`, `union #no_nil`, `distinct u32` IDs, `bit_set`, `#soa[MAX_SPARKS]Spark`, `[dynamic; 16]Spark`, and generational `Entity_Handle`.
- `level.odin` — Persistent `virtual.Arena` storage + modern `core:os` & JSON save/load with `union #shared_nil` and `or_return`.
- `game_test.odin` — Headless `@(test)` suite verifying physics, serialization, `#soa`, generational handles, and **0 leaks / 0 bad frees**.

### 2. Build [`exercises/capstone-breakout/`](../exercises/capstone-breakout/SPEC.md) (`package breakout`)
Your blank-file capstone:
1. Implement `init_game`, `destroy_game`, `step_paddle`, `step_ball`, and `prune_dead_bricks` in pure headless `logic.odin`.
2. Turn the failing starter `@(test)` suite green with `odin test . -debug -strict-style -vet` (0 leaks).
3. Complete the `vendor:raylib` drawing calls in `main.odin` (`DrawRectangleRec`, `DrawCircleV`, `#soa` spark loop) and play your own 60 Hz Breakout game with `odin run . -debug`.
