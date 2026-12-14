# Catbot's Odin Workshop

A whimsical, tactile **Brass Diorama** interactive game for learning modern **[Odin](https://odin-lang.org/)** (`dev-2026-12`) from line 0 through **`vendor:raylib`** 2D game development — backed by an idiomatic pure-Odin HTTP server and a real local Odin compiler.

Instead of multiple-choice quizzes or toy string-matching tutorials, every pull of the brass **RUN** lever compiles and executes your real Odin code in an isolated sandbox, streams structured telemetry back to the 60 FPS diorama stage, and lets **Catbot** and **Kenji** react physically to whatever you wrote — including creative workarounds, compiler errors, and outrageous physics experiments.

---

## Why a Brass Diorama Workshop?

- **Zero prior Odin assumed (Built-in Field Manual & Guided Walkthrough):** Every mission auto-starts on **Line 1/N** of a guided walkthrough (`← Prev · Line 1/N · Next → · Goal`) with clickable **Key Terms** brass pills, clickable inline Odin chips inside Kenji's explanations, an anchored **Brass Term Explainer** (meaning, valid inputs, copyable real example, gotcha, and official Odin docs link), and a searchable **48-term Odin Beginner's Field Manual (`G`)**.
- **Real Odin compiler, every run:** Your edits compile with `odin build -debug` and run locally in milliseconds. Real Odin diagnostics pin directly to the Hollerith editor gutter alongside plain-English tips from Kenji.
- **Playable in 15-minute bites or 1-hour sessions:** 12 focused missions (`8–15 min` each) split into **Act I (Pure Odin on the Brass Bench)** and **Act II (Plugging In `vendor:raylib`)**, auto-saved locally in `localStorage`.
- **Behavioral harnesses, never brittle text checks:** Any valid Odin solution that satisfies the mission behavior passes. In Mission 4, even returning a healed copy by value is celebrated before nudging you toward an in-place `^Cat` pointer wire.
- **Failure as comedy:** Push values past sensible limits (`JUMP_VEL :: -1500`, `GRAVITY :: 0`, `hp = 99`, `for {}`, unfreed allocations) to trigger bespoke canvas animations, procedural Web Audio foley, and collectible **Workshop Quirks**.
- **Read the real Odin backend live:** Press `S` at any time to inspect the actual pure-Odin server (`server/*.odin`) powering the workshop — complete with `core:net`, `virtual.Arena`, POSIX process-group sandboxing, and `mem.Tracking_Allocator`.
- **Graduate to native desktop Raylib:** From Act II onward, click **Launch Raylib** to compile and open the bundled native `starter-project/` cartridge with your tuned physics constants — then build a 60 Hz Breakout game from scratch in `exercises/capstone-breakout/`.

---

## Prerequisites

| Tool | Requirement | Notes |
|---|---|---|
| **Odin** | `dev-2026-12` or newer | Install from [odin-lang.org](https://odin-lang.org/docs/install/) (macOS Homebrew: `brew install odin`). `vendor:raylib` ships bundled with Odin. |
| **OS** | macOS or Linux (POSIX) | Uses `core:sys/posix` for process-group timeout reaping and `O_NOFOLLOW` static serving. |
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
# or directly without make:
odin run server
```

Open **`http://127.0.0.1:8686`** in your browser.

> **Custom port or compiler path:** Pass `--port <N>`, `--odin /path/to/odin`, or set `ODIN_LAB_PORT` / `ODIN_BIN` environment variables. By default the server discovers `odin` on your `PATH` (falling back to `/opt/homebrew/bin/odin`).

---

## How to Play

1. **Step 1 — Discover (Auto-Started Guided Walkthrough):** Every mission opens on **Line 1/N** so you never stare at unfamiliar syntax alone. Step through the file with `← Prev` / `Next →` / `Goal`, click any highlighted line or physical bench toy, tap any **Key Terms** brass pill or inline Odin chip (`f32`, `proc`, `->`, `::`, `:=`, `^T`, `defer`) to pop the anchored **Brass Term Explainer**, press `G` to search the **48-term Odin Field Manual**, or toggle **Compare JS/Go** for a quick mental-model bridge.
2. **Step 2 — Edit & Run:** Switch to **Edit & Run** (or double-click any line), edit real Odin code with tab indentation and live syntax highlighting, then pull **RUN** (`⌘↵` / `Ctrl+Enter`) — or click **Check** to run `odin check` without executing.
3. **Break things on purpose:** Click any **Dare** pill beneath Kenji — or invent your own extreme inputs — to collect **Workshop Quirks**:
   - **M1:** Try `func main()` (Go habit) to see Odin's real compiler diagnostic, or print 3 big lines for a **Brass Megaphone Blast**.
   - **M2:** Try negative fuel (`fuel = -10`) to freeze the wooden RAM cubbies in frost, or `fuel = 25000` to pop the brass latch.
   - **M3:** Write `for {}` to trip the 2.5-second **Brass Steam Governor** safely with zero hung processes.
   - **M4:** Run `heal(cat)` to watch the **Photocopy Trap** toss a healed paper copy into the wastebasket, switch to `heal(&cat)` to wire the real Catbot, then try `c.hp = 99` for **Supercharged Catbot** halo hearts.
   - **M6 & M11:** Run the leaky starter code first to watch the dual `mem.Tracking_Allocator` light up the vacuum tubes with exact leaked heap and temp bytes, then bring both to `0 B`.
   - **M8:** Try `JUMP_VEL :: -1500` to **CLANG!** Catbot straight into the swinging overhead brass desk lamp, `JUMP_VEL :: 300` to squash Catbot flat into the walnut desk, `GRAVITY :: 0` for upside-down **Zero-G** floating, or `GRAVITY :: 3000` for a **Lead-Brick** thud.

### Keyboard Shortcuts

| Shortcut | Action |
|---|---|
| `⌘↵` / `Ctrl+Enter` | Compile & Run active mission (`POST /_ga-runner/odin`) |
| `⌘E` / `Ctrl+E` | Toggle **Expand Code** (`46%` ↔ `58%` editor width) |
| `M` | Open / close **Mission Map** drawer (jump to any mission `M1`–`M12`) |
| `G` | Open / close searchable **Odin Beginner's Field Manual** drawer (48 terms across 7 categories) |
| `S` | Open / close **Server Odin Code** drawer (`server/*.odin`) |
| `D` | Open / close **Raylib Vendor Source Dive** drawer |
| `Esc` | Close active drawer, Brass Term Explainer overlay, or compiler output overlay |
| `A` / `D`, `←` / `→`, `W` / `↑` / `Space` | Move & jump Catbot live on the stage during **M8** |
| Drag brass splitter (or focus + `←`/`→`) | Resize code card & stage smoothly (`38%`–`60%`, `CLS = 0`) |

All mission edits, completion stamps, discovered quirks, split width, and mute preference persist automatically in browser `localStorage` (`odin_lab_state_v1`).

---

## The 12-Mission Curriculum

### Act I · Pure Odin on the Brass Bench (`M1–M6`)

| # | Mission | File | Core Odin (`dev-2026-12`) Concepts | Est. |
|---|---|---|---|---|
| **M1** | Wake Up, Catbot! | `main.odin` | `package main`, `import "core:fmt"`, `main :: proc()`, `fmt.println` | 8 min |
| **M2** | Wooden RAM Cubbies | `cubbies.odin` | `::` constants vs `:=` variables, guaranteed zero-init, explicit `f32(...)` casts | 10 min |
| **M3** | The Brass Gear Conveyor | `conveyor.odin` | Half-open `0 ..< len(s)` loops, `..=` inclusive range `switch`, automatic break | 10 min |
| **M4** | Photocopy vs. Brass Wire | `wire.odin` | Value copies vs pointers `^T`, address-of `&x`, struct auto-deref `c.hp` | 12 min |
| **M5** | Coin Tray & Pointer Loops | `coins.odin` | `struct`, `enum`, enumerated arrays `[Enum]T`, slices `[]T`, `for &item`, `fmt.ctprintf` | 12 min |
| **M6** | Vacuum Tubes & Zero Leaks | `tubes.odin` | `[dynamic]T`, `map`, `or_else`, lexical `defer`, `core:os` + JSON, `union #shared_nil`, `or_return`, dual `Tracking_Allocator` | 15 min |

### Act II · Plugging In `vendor:raylib` (`M7–M12`)

| # | Mission | File | Core Odin & Raylib Concepts | Est. |
|---|---|---|---|---|
| **M7** | Raylib 60 FPS Cartridge Window | `window.odin` | `import rl "vendor:raylib"`, `InitWindow`, `defer rl.CloseWindow()`, `BeginDrawing`/`EndDrawing` | 10 min |
| **M8** | Jump Arcs & The Desk Lamp | `physics.odin` | `JUMP_VEL`, `GRAVITY`, clamped `dt := min(raw_dt, 0.05)`, enum dot-inference `.SPACE`, live desktop launch | 12 min |
| **M9** | Zoetrope Sprite Slicing | `sprites.odin` | `rl.DrawTexturePro`, `srcrec`/`dstrec`/`origin`, negative `srcrec.width` horizontal mirror | 12 min |
| **M10** | Camera2D & Reverse Erase | `camera.odin` | `rl.Camera2D`, `rl.GetScreenToWorld2D`, `#reverse for` + O(1) `unordered_remove` | 12 min |
| **M11** | Arenas & The Implicit Context | `arena.odin` | `core:mem/virtual` growing `Arena`, `defer virtual.arena_destroy`, `context.temp_allocator`, `free_all` | 15 min |
| **M12** | Grand Brass Cartridge Finale | `finale.odin` | Exhaustive `union #no_nil`, `distinct` IDs, `bit_set`, `#soa[N]T`, generational `{idx, gen}` handles | 15 min |

---

## Graduation Path: Native Raylib & Capstone Breakout

Once you reach Act II — or right after clearing **M12** — step out of the browser sandbox into full native Odin + Raylib projects included right in this repo:

1. **Launch from the browser:** Click **Launch Raylib** in the topbar during `M7–M12` to compile and open the real desktop Raylib cartridge with your validated `JUMP_VEL` and `GRAVITY` values.
2. **Explore & modify [`starter-project/`](starter-project/README.md):**
   ```bash
   cd starter-project
   odin check . -strict-style -vet
   odin test . -debug -strict-style -vet
   odin run . -debug
   ```
3. **Build Breakout from stubbed files in [`exercises/capstone-breakout/`](exercises/capstone-breakout/SPEC.md):**
   Implement pure headless game logic in `logic.odin`, pass `odin test . -strict-style -vet`, and wire up the Raylib renderer in `main.odin`.

---

## Documentation

- **[`docs/CURRICULUM.md`](docs/CURRICULUM.md)** — Deep dive into all 12 missions, pedagogy, Odin `dev-2026-12` concepts, behavioral harnesses, and the full Workshop Quirks catalog.
- **[`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)** — System architecture, pure-Odin HTTP/1.1 server & security model, 2-phase POSIX sandbox runner, REST API contract, `game-anything` integration, and Brass Diorama frontend internals.
- **[`CONTRIBUTING.md`](CONTRIBUTING.md)** — Local dev commands, coding standards, recipe for adding new missions (`M13+`), and PR checklist.
- **[`LICENSE`](LICENSE)** — MIT License.
