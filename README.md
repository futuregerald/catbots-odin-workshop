# Catbot's Odin Workshop

A whimsical, tactile **Brass Diorama** interactive game for learning modern **[Odin](https://odin-lang.org/)** (`dev-2026-12`) from line 0 through **`vendor:raylib`** 2D games, **Aseprite** pixel-art pipelines, **multi-threaded concurrency**, and a **production pure-Odin REST API server** — backed by an idiomatic pure-Odin HTTP server and your real local Odin compiler.

Instead of multiple-choice quizzes or toy string-matching tutorials, every pull of the brass **RUN** lever compiles and executes your real Odin code in an isolated sandbox, streams structured telemetry back to the 60 FPS diorama stage, and lets **Catbot** and **Kenji** react physically to whatever you wrote — including creative workarounds, compiler errors, data races, smuggling attempts, and outrageous physics experiments.

---

## Why a Brass Diorama Workshop?

- **Zero prior Odin assumed (Built-in Field Manual & Guided Walkthrough):** Every mission auto-starts on **Line 1/N** of a guided walkthrough (`← Prev · Line 1/N · Next → · Goal`) with an always-visible **GOAL** strip, clickable **Key Terms** brass pills, clickable inline Odin chips inside Kenji's explanations, an anchored **Brass Term Explainer** (meaning, valid inputs, copyable real example, gotcha, and official Odin docs link), and a searchable **66-term Odin Beginner's Field Manual (`G`)** across 9 categories.
- **Real Odin compiler, every run:** Your edits compile with `odin build -debug` and run locally in milliseconds. Real Odin diagnostics pin directly to the Hollerith editor gutter alongside plain-English tips from Kenji.
- **27 focused missions across 5 Acts (`8–15 min` each):** Progress from `package main` through a Raylib platformer (**Act II**), an Aseprite-powered **Brass Bastion Tower Defense** (**Act III**), threads/channels/atomics/backpressure (**Act IV**), and a hardened, deployable **REST API server** (**Act V**), auto-saved locally in `localStorage`.
- **Behavioral harnesses, never brittle text checks:** Any valid Odin solution that satisfies the mission behavior passes. In Mission 4, even returning a healed copy by value is celebrated before nudging you toward an in-place `^Cat` pointer wire.
- **Failure as comedy:** Push values past sensible limits (`JUMP_VEL :: -1500`, `GRAVITY :: 0`, `hp = 99`, `for {}`, unfreed allocations, blocked TD maze paths, unguarded data races, HTTP request smuggling) to trigger bespoke canvas animations, procedural Web Audio foley, and collectible **Workshop Quirks**.
- **Deterministic Aseprite pixel-art pipeline:** `tools/gen_aseprite_sheets.py` (`make assets`) emits pixel-exact `32×32` sprite sheets with `1px` transparent gutter padding and Aseprite JSON `frameTags` into both `tower-defense-starter/assets/` (embedded at compile time via `#load` and rendered crisp with `.POINT` filtering) and `web/assets/`.
- **End-of-Act "Build It Yourself" Blueprints:** Completing each Act unlocks 3 curated standalone project blueprints (**15 total across Acts I–V**) with concrete steps and copyable `odin` verification commands.
- **Read the real Odin backend live:** Press `S` at any time to inspect the actual 12-file pure-Odin server (`server/*.odin`) powering the workshop — complete with `core:net`, `virtual.Arena`, POSIX process-group sandboxing, and `mem.Tracking_Allocator`.
- **Graduate to 3 runnable native projects + a capstone:** Launch **`starter-project/`** (Catbot '86 Platformer) or **`tower-defense-starter/`** (Brass Bastion Tower Defense) right from the browser topbar, deploy **`rest-api-starter/`** with Caddy/Docker, and build 60 Hz Breakout from scratch in **`exercises/capstone-breakout/`**.

---

## Prerequisites

| Tool | Requirement | Notes |
|---|---|---|
| **Odin** | `dev-2026-12` or newer | Install from [odin-lang.org](https://odin-lang.org/docs/install/) (macOS Homebrew: `brew install odin`). `vendor:raylib` ships bundled with Odin. |
| **OS** | macOS or Linux (POSIX) | Uses `core:sys/posix` for process-group timeout reaping and `O_NOFOLLOW` static serving. |
| **Python 3 + Pillow** *(optional)* | Python 3.10+ | Only needed to regenerate Aseprite sprite sheets via `make assets` (`tools/gen_aseprite_sheets.py`). Pre-generated sheets are committed. |
| **Node.js + Playwright** *(optional)* | Node 20+ | Only needed to run the automated headless browser QA script (`make qa`). |

Verify your Odin install:

```bash
odin version
# Expected: odin version dev-2026-12 (or newer)
```

---

## Quick Start

```bash
make run
# or build and run the standalone binary:
make build
./bin/odin-lab-server --port 8686 --root .
```

Open **`http://127.0.0.1:8686`** in your browser.

> **Custom port or compiler path:** Pass `--port <N>`, `--odin /path/to/odin`, or set `ODIN_LAB_PORT` / `ODIN_BIN` environment variables. By default the server discovers `odin` on your `PATH` (falling back to `/opt/homebrew/bin/odin`).

---

## How to Play

1. **Step 1 — Discover (Auto-Started Guided Walkthrough):** Every mission opens on **Line 1/N** with an always-visible **GOAL** strip so you never stare at unfamiliar syntax alone. Step through the file with `← Prev` / `Next →` / `Goal`, click any highlighted line or physical bench toy, tap any **Key Terms** brass pill or inline Odin chip (`f32`, `proc`, `^T`, `defer`, `chan`, `sync.guard`, `hmac`) to pop the anchored **Brass Term Explainer**, press `G` to search the **66-term Odin Field Manual**, or toggle **Compare JS/Go** for a quick mental-model bridge.
2. **Step 2 — Edit & Run:** Switch to **Edit & Run** (or double-click any line), edit real Odin code with tab indentation and live syntax highlighting, then pull **RUN** (`⌘↵` / `Ctrl+Enter`) — or click **Check** to run `odin check` without executing.
3. **Break things on purpose:** Click any **Dare** pill beneath Kenji — or invent your own extreme inputs — to collect **Workshop Quirks** across all 5 Acts:
   - **Act I (`M1–M6`):** Try `func main()`, negative fuel (`fuel = -10`), infinite loops (`for {}` tripping the 2.5s **Brass Steam Governor**), `heal(cat)` (**Photocopy Trap**), `c.hp = 99` (**Supercharged Catbot**), or leaky allocators lighting up the dual `mem.Tracking_Allocator` vacuum tubes.
   - **Act II (`M7–M12`):** Try `JUMP_VEL :: -1500` (**CLANG!** into the swinging brass desk lamp), `GRAVITY :: 0` (**Zero-G**), moonwalking sprites, forward-loop erase skips, and ABA stale drone handles.
   - **Act III (`M13–M17`):** Wall off the creep exit to trigger a choke-point rollback (`path_blocked`), test stale `{idx, gen}` homing missile hijacks (`aba_missile_hijack`), nuke the bench with huge splash radius, or inject OOM faults via `Failing_Allocator`.
   - **Act IV (`M18–M22`):** Omit `sync.guard(&mu)` to watch data-race corruption, forget `chan.close` (`tube_stall`), starve CAS retries, or trigger bounded queue `503` backpressure shedding.
   - **Act V (`M23–M27`):** Send duplicate `Content-Length` / `Transfer-Encoding` smuggling headers (`smuggling_alert`), spoof `Sec-Fetch-Site: cross-site` (`csrf_blocked`), trip the token-bucket `429 Retry-After` limiter, or simulate `SIGTERM` readiness draining (`200 → 503`).

### Keyboard Shortcuts

| Shortcut | Action |
|---|---|
| `⌘↵` / `Ctrl+Enter` | Compile & Run active mission (`POST /_ga-runner/odin`) |
| `⌘E` / `Ctrl+E` | Toggle **Expand Code** (`46%` ↔ `58%` editor width) |
| `M` | Open / close **5-Act Mission Map & Blueprints** drawer (jump to `M1`–`M27` or view End-of-Act Blueprints) |
| `G` | Open / close searchable **Odin Beginner's Field Manual** drawer (66 terms across 9 categories) |
| `S` | Open / close **Server Odin Code** drawer (`server/*.odin`, 12 whitelisted files) |
| `D` | Open / close **Source Dive** drawer (`vendor:raylib` & stdlib signatures) |
| `Esc` | Close active drawer, Brass Term Explainer overlay, or compiler output overlay |
| `A` / `D`, `←` / `→`, `W` / `↑` / `Space` | Move & jump Catbot live on the stage during **M8** |
| Drag brass splitter (or focus + `←`/`→`) | Resize code card & stage smoothly (`38%`–`60%`, `CLS = 0`) |

All mission edits, completion stamps, discovered quirks, split width, and mute preference persist automatically in browser `localStorage` (`odin_lab_state_v1`).

---

## The 27-Mission Curriculum (5 Acts)

Progress through **27 focused missions** (~6 hours total across 5 Acts) from zero Odin syntax to native Raylib + Aseprite games, multi-threaded pipelines, and a deployable pure-Odin REST API server. See [`docs/CURRICULUM.md`](docs/CURRICULUM.md) for the full mission-by-mission deep dive, mental-model bridges, harness verification checks, and all 15 End-of-Act Blueprints.

### Act I · Pure Odin on the Brass Bench (`M1–M6`, 67 min)

Build your Odin mental model from line 0 with zero graphics boilerplate: wire up a waking console greeting, a typed RAM charge calculator, a range-switched gear conveyor, a pointer-driven healer, an in-place coin collector, and a zero-leak JSON crate archiver verified by dual `mem.Tracking_Allocator` vacuum tubes. These six missions cement Odin's explicit conversions, value-vs-pointer semantics, lexical `defer`, and `union #shared_nil` + `or_return` error handling before touching any libraries.

| # | Mission | File | Core Odin (`dev-2026-12`) Concepts | Est. |
|---|---|---|---|---|
| **M1** | Wake Up, Catbot! | `main.odin` | `package main`, `import "core:fmt"`, `main :: proc()`, `fmt.println` | 8 min |
| **M2** | Wooden RAM Cubbies | `cubbies.odin` | `::` constants vs `:=` variables, guaranteed zero-init, explicit `f32(...)` casts | 10 min |
| **M3** | The Brass Gear Conveyor | `conveyor.odin` | Half-open `0 ..< len(s)` loops, `..=` inclusive range `switch`, automatic break | 10 min |
| **M4** | Photocopy vs. Brass Wire | `wire.odin` | Value copies vs pointers `^T`, address-of `&x`, struct auto-deref `c.hp` | 12 min |
| **M5** | Coin Tray & Pointer Loops | `coins.odin` | `struct`, `enum`, enumerated arrays `[Enum]T`, slices `[]T`, `for &item`, `fmt.ctprintf` | 12 min |
| **M6** | Vacuum Tubes & Zero Leaks | `tubes.odin` | `[dynamic]T`, `map`, `or_else`, lexical `defer`, `core:os` + JSON, `union #shared_nil`, `or_return`, dual `Tracking_Allocator` | 15 min |

### Act II · Plugging In `vendor:raylib` (`M7–M12`, 76 min)

Bring Catbot '86 to life as a 60 FPS desktop platformer using Odin's bundled `vendor:raylib`: open a cartridge window, tune Y-down jump physics (and bonk the swinging overhead lamp), mirror sprite sheets with `DrawTexturePro`, map mouse clicks through `Camera2D` with `#reverse for` swap-erase, eliminate frame leaks with `virtual.Arena` + `context.temp_allocator`, and assemble a data-oriented entity loop with `union #no_nil`, `#soa`, and generational handles. Unlocks 1-click **Launch Raylib** (`starter-project/`).

| # | Mission | File | Core Odin & Raylib Concepts | Est. |
|---|---|---|---|---|
| **M7** | Raylib 60 FPS Cartridge Window | `window.odin` | `import rl "vendor:raylib"`, `InitWindow`, `defer rl.CloseWindow()`, `BeginDrawing`/`EndDrawing` | 10 min |
| **M8** | Jump Arcs & The Desk Lamp | `physics.odin` | `JUMP_VEL`, `GRAVITY`, clamped `dt := min(raw_dt, 0.05)`, enum dot-inference `.SPACE`, live desktop launch | 12 min |
| **M9** | Zoetrope Sprite Slicing | `sprites.odin` | `rl.DrawTexturePro`, `srcrec`/`dstrec`/`origin`, negative `srcrec.width` horizontal mirror | 12 min |
| **M10** | Camera2D & Reverse Erase | `camera.odin` | `rl.Camera2D`, `rl.GetScreenToWorld2D`, `#reverse for` + O(1) `unordered_remove` | 12 min |
| **M11** | Arenas & The Implicit Context | `arena.odin` | `core:mem/virtual` growing `Arena`, `defer virtual.arena_destroy`, `context.temp_allocator`, `free_all` | 15 min |
| **M12** | Grand Brass Cartridge Finale | `finale.odin` | Exhaustive `union #no_nil`, `distinct` IDs, `bit_set`, `#soa[N]T`, generational `{idx, gen}` handles | 15 min |

### Act III · Brass Bastion Tower Defense (`M13–M17`, 72 min)

Step up to a complete multi-system game architecture powering **Brass Bastion Tower Defense**: compute stack-allocated reverse-BFS flow fields with speculative choke-point rejection, parse real Aseprite JSON `frameTags` (`forward` and `pingpong`) with crisp `.POINT` filtering, stop ABA homing-missile hijacks under wave churn, guard tower upgrades and economy invariants, and harden everything with table-driven tests, custom `Failing_Allocator` OOM fault injection, and `-sanitize:address`. Unlocks 1-click **Launch Tower Defense** (`tower-defense-starter/`).

| # | Mission | File | Core Odin, Aseprite & TD Concepts | Est. |
|---|---|---|---|---|
| **M13** | Flow-Field Pathfinding AI | `pathfinding.odin` | 2D `[ROWS][COLS]Tile` grid, fixed-capacity reverse BFS queue, speculative choke-point rejection | 14 min |
| **M14** | Aseprite Sheets & Targeting AI | `towers.odin` | `#load` embedded Aseprite JSON `frameTags` (`forward`/`pingpong`), `.POINT` filter, `[Tower_Kind]Tower_Spec`, `.First`/`.Closest`/`.Strongest` | 15 min |
| **M15** | Missiles, Splash AoE & Slot Churn | `projectiles.odin` | Generational `{idx, gen}` homing targets under wave churn, splash AoE radius, `#soa` spark bursts | 14 min |
| **M16** | Economy, Upgrades & Launch TD | `economy.odin` | `GetScreenToWorld2D` tile snap, `union #no_nil` upgrades (`Tier_Base` → `Tier_Mk2` → `Tier_Overclock`), gold guard, 1-click desktop TD launch | 14 min |
| **M17** | Odin Game Testing & OOM Injection | `td_tests.odin` | Table-driven `@(test)`, `Tracking_Allocator` 0-leak wave reset, custom `Failing_Allocator` OOM fault injection, `-sanitize:address` | 15 min |

### Act IV · Concurrency Mastery (`M18–M22`, 73 min)

Move from single-threaded simulations to safe multi-core Odin systems without a garbage collector: tame data races with `core:thread` + scoped `sync.guard(&mu)`, wire directional typed channels (`core:sync/chan`) closed cleanly by value, scale fan-out/fan-in pipelines on `thread.Pool` with lock-free per-worker `virtual.Arena`s, build lock-free CAS peak trackers and cooperative `SIGTERM` drains, and eliminate AB/BA deadlocks while shedding traffic spikes via `chan.try_send` (`503`).

| # | Mission | File | Core Odin Concurrency Concepts | Est. |
|---|---|---|---|---|
| **M18** | Threads & Mutex Guards | `robot_arms.odin` | `core:thread` workers, `thread.join`/`destroy`, `sync.Mutex`, scoped `sync.guard(&mu)` | 14 min |
| **M19** | Typed Channels & Pipelines | `pneumatic_tubes.odin` | `core:sync/chan`, `chan.as_send`/`as_recv`, `for p in chan.recv(rx)`, `chan.close` & `chan.destroy` | 14 min |
| **M20** | Worker Pool & Fan-Out / Fan-In | `sorting_manifold.odin` | `thread.Pool`, `sync.Wait_Group`, per-worker `virtual.Arena`, `worker_count <= 0` guard | 15 min |
| **M21** | Atomics, CAS & SIGTERM Drain | `atomics_valve.odin` | `sync.atomic_load`/`store`/`add` (returns previous value!), `atomic_compare_exchange_strong`, cooperative drain | 15 min |
| **M22** | Deadlocks, Backpressure & ASan | `deadlock_guard.odin` | Canonical lock ordering, `chan.try_send` 503 load shedding, `sync.Barrier`, `wait_group_wait_with_timeout` | 15 min |

### Act V · Production REST API Server (`M23–M27`, 72 min)

Assemble every systems skill into a real, zero-dependency pure-Odin backend that pairs directly with both desktop games: harden HTTP/1.1 framing against `431`/`413` overflows and CL+TE request smuggling, route `:game` paths inside O(1)-destroyed per-request `virtual.Arena`s with CSRF protection, separate `400` JSON syntax errors from `422` domain validation via `union #shared_nil`, sign requests with constant-time HMAC-SHA256 + mutex Token-Bucket `429` throttling, and prove `/healthz`, `/readyz` (`200 → 503` drain), and Prometheus `/metrics` over live ephemeral `:0` loopback TCP sockets (`rest-api-starter/`).

| # | Mission | File | Core Odin Backend & Production Ops Concepts | Est. |
|---|---|---|---|---|
| **M23** | Hardened HTTP/1.1 Framing | `http_framing.odin` | 16 KiB header cap (`431`), 64 KiB body cap (`413`), request-smuggling rejection (`400`), slowloris deadlines | 14 min |
| **M24** | Router, Middleware & Request Arena | `router_middleware.odin` | `/api/v1/scores/:game` param extraction, `X-Request-Id`, `core:log`, CSRF `403`, per-request `virtual.Arena` | 14 min |
| **M25** | Typed JSON Contracts & Envelopes | `contracts.odin` | `core:encoding/json`, `union #shared_nil` + `or_return`, `400 invalid_json` & `422 validation_failed` | 14 min |
| **M26** | HMAC Auth & Token-Bucket Limiter | `auth_ratelimit.odin` | `hmac.sum(.SHA256, ...)`, `crypto.compare_constant_time == 1`, `sync.Mutex` token-bucket `429 Retry-After`, atomic persistence | 15 min |
| **M27** | Prod Ops, Drain & Ephemeral `:0` Tests | `prod_ops.odin` | `/healthz`, `/readyz` (`200 → 503` drain), lock-free atomic Prometheus `/metrics`, ephemeral `:0` loopback TCP integration tests | 15 min |

---

## Graduation Projects & End-of-Act Blueprints

Beyond the 27 interactive missions (plus **15 End-of-Act "Build It Yourself" Blueprints** inside the Mission Map `M`), four standalone Odin projects ship right inside this repository:

1. **Catbot '86 Platformer — [`starter-project/`](starter-project/README.md):**
   Click **Launch Raylib** during Act II (`M7–M12`), or run locally:
   ```bash
   odin test starter-project -debug -strict-style -vet
   odin run starter-project -debug
   ```
2. **Brass Bastion Tower Defense — [`tower-defense-starter/`](tower-defense-starter/README.md):**
   Click **Launch Tower Defense** during Act III (`M13–M17`) (`POST /api/launch-tower-defense` with numeric-only `workshop_tuning.odin`), or run locally:
   ```bash
   make assets
   odin test tower-defense-starter -debug -sanitize:address
   odin run tower-defense-starter -debug
   ```
3. **Brass Arcade Leaderboard REST API — [`rest-api-starter/`](rest-api-starter/README.md):**
   Production pure-Odin HTTP/1.1 API with `Caddyfile`, multi-stage non-root `Dockerfile`, constant-time HMAC-SHA256, token-bucket `429`, atomic JSON persistence + documented SQLite C FFI seam, `/healthz`/`/readyz`/`/metrics`, and ephemeral `:0` integration tests:
   ```bash
   odin test rest-api-starter -debug -sanitize:address
   odin run rest-api-starter -debug -- --port 8080 --hmac-secret "my-arcade-secret" --data-file /tmp/scores.json
   ```
4. **Capstone Breakout — [`exercises/capstone-breakout/`](exercises/capstone-breakout/SPEC.md):**
   Implement pure headless game logic in `logic.odin`, pass `odin test exercises/capstone-breakout -debug -strict-style -vet`, and complete the Raylib renderer in `main.odin`.

### Common Verification Commands

```bash
make assets      # Regenerate deterministic Aseprite PNG + JSON sprite sheets
make check       # Strict style + vet checks (release + debug) across all packages
make test-all    # Full Odin test suite across all 4 runnable packages (0 leaks)
make test-asan   # AddressSanitizer (-sanitize:address) across starter & API packages
make build       # Build bin/odin-lab-server
make qa          # Headless Playwright E2E + CLS=0 + visual QA verification
```

---

## Documentation

- **[`docs/CURRICULUM.md`](docs/CURRICULUM.md)** — Deep dive into all 27 missions across 5 Acts, 66-term Field Manual, 15 End-of-Act Blueprints, behavioral harnesses, and the complete Workshop Quirks catalog.
- **[`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)** — System architecture, modular 12-file pure-Odin HTTP/1.1 server & security model, Aseprite pipeline, dual native Raylib/TD launchers, `rest-api-starter/` internals, REST API contract, and Brass Diorama frontend modules.
- **[`CONTRIBUTING.md`](CONTRIBUTING.md)** — Local dev commands, coding standards, AddressSanitizer checks, recipe for adding new missions (`M28+`), and PR checklist.
- **[`LICENSE`](LICENSE)** — MIT License.
