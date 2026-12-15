# Architecture & Developer Guide

Catbot's Odin Workshop is a self-contained local web application with **zero external runtime dependencies**: a modular 12-file pure-Odin (`dev-2026-12`) HTTP/1.1 server & POSIX sandbox runner serving a zero-build vanilla HTML/CSS/ES-module Brass Diorama frontend, paired with a deterministic Aseprite asset pipeline and three runnable native graduation projects.

---

## System Overview

```mermaid
flowchart LR
    Assets["Aseprite Pipeline<br/>(tools/gen_aseprite_sheets.py · make assets)"]
    Browser["Browser · Brass Diorama UI<br/>(web/: HTML, CSS, Canvas 60 FPS, Web Audio)"]
    HTTP["Pure-Odin HTTP/1.1 Server<br/>(server/main.odin + http.odin)<br/>8 Workers · Per-Request virtual.Arena"]
    Runner["2-Phase POSIX Sandbox Runner<br/>(server/runner.odin + missions*.odin)<br/>Temp Dir · Nonced Telemetry · pgid Reaper"]
    OdinBin["Local Odin Compiler<br/>(odin build -debug / odin check)"]
    Platformer["Catbot '86 Platformer<br/>(starter-project/ + vendor:raylib)"]
    TD["Brass Bastion TD<br/>(tower-defense-starter/ + #load Aseprite)"]
    RestAPI["Standalone Leaderboard API<br/>(rest-api-starter/ + Caddyfile + Dockerfile)"]

    Assets -->|"32x32 PNG + JSON"| Browser
    Assets -->|"32x32 PNG + JSON"| TD
    Browser <-->|"GET /api/missions, /api/server-source<br/>POST /_ga-runner/odin"| HTTP
    Browser -->|"POST /api/launch-raylib<br/>POST /api/launch-tower-defense"| HTTP
    HTTP --> Runner
    Runner -->|"Phase 1: Compile (12s)<br/>Phase 2: Exec (2.5s)"| OdinBin
    Runner -->|"Numeric workshop_tuning.odin<br/>Max 1 live PID + reaper"| Platformer
    Runner -->|"Numeric workshop_tuning.odin<br/>Max 1 live PID + reaper"| TD
    Platformer -.->|"Optional HMAC-SHA256<br/>POST /api/v1/scores"| RestAPI
    TD -.->|"Optional HMAC-SHA256<br/>POST /api/v1/scores"| RestAPI
```

---

## Pure-Odin Backend (`server/`, `package workshop_server`)

Every `.odin` file in `server/` compiles cleanly under `odin check server -strict-style -vet` and `odin check server -debug -strict-style -vet`, and passes `odin test server -debug -strict-style -vet` with **0 leaks and 0 bad frees**.

### Modular File-by-File Map (12 Whitelisted Files in `SERVER_SOURCE_WHITELIST`)

| File | Responsibility | Key Odin Idioms Used |
|---|---|---|
| [`server/main.odin`](../server/main.odin) | CLI flags (`--port`, `--odin`, `--root`), env resolution (`ODIN_LAB_PORT`, `ODIN_BIN`, `PATH`), loopback TCP listener (`127.0.0.1`), bounded 8-thread worker pool (`WORKER_POOL_SIZE :: 8`, `JOB_QUEUE_CAP :: 64`), graceful `SIGINT`/`SIGTERM` shutdown. | `core:net`, `core:thread`, `sync.Mutex`/`sync.Cond`, per-request `virtual.Arena`, `when ODIN_DEBUG` `mem.Tracking_Allocator`. |
| [`server/http.odin`](../server/http.odin) | Bounded HTTP/1.1 parser, loopback CSRF/Origin/Host guards, route dispatch, symlink-hardened static file serving from `web/` (including `web/assets/*.{png,json}`), and whitelisted `/api/server-source` reader. | `virtual.Arena`, `posix.lstat`, `posix.realpath`, `posix.open` with `{.CLOEXEC, .NOFOLLOW}`, `posix.fstat`. |
| [`server/runner.odin`](../server/runner.odin) | Two-phase compile + execute sandbox, non-blocking dual-pipe `posix.poll` drainer, POSIX process-group isolation, cryptographic run nonce, and single-instance native launchers for `starter-project/` and `tower-defense-starter/` with background reaper thread. | `core:crypto`, `posix.fork`/`setpgid`/`execve`/`kill(-pgid, .SIGKILL)`/`waitpid`, `spawn_mutex`, `FD_CLOEXEC`. |
| [`server/missions.odin`](../server/missions.odin) | Core mission structs, `@(init)` unified 27-mission registry (`g_all_missions`), `Missions_Payload` builder (missions + beats + blueprints), pure-Odin headless `mock_rl` package, and sandbox file dispatcher. | `@(init)`, `strings.split_lines_iterator`, sandbox dispatch. |
| [`server/missions_act1_2.odin`](../server/missions_act1_2.odin) | Static `@(rodata)` catalog and behavioral harnesses for **Act I (`M1–M6`)** & **Act II (`M7–M12`)**. | `@(rodata)`, `@(fini)`, `type_info_of(type_of(...))`, dual `mem.Tracking_Allocator`. |
| [`server/missions_act3_td.odin`](../server/missions_act3_td.odin) | Static `@(rodata)` catalog and behavioral harnesses for **Act III (`M13–M17`)** Brass Bastion Tower Defense. | Fixed-cap BFS, Aseprite JSON `frameTags`, `{idx, gen}` handles, `Failing_Allocator` OOM injection. |
| [`server/missions_act4_concurrency.odin`](../server/missions_act4_concurrency.odin) | Static `@(rodata)` catalog and behavioral harnesses for **Act IV (`M18–M22`)** Concurrency Mastery. | `core:thread`, `sync.guard`, `core:sync/chan`, `thread.Pool`, atomics/CAS, `sync.Barrier`. |
| [`server/missions_act5_rest.odin`](../server/missions_act5_rest.odin) | Static `@(rodata)` catalog and behavioral harnesses for **Act V (`M23–M27`)** Production REST API Server. | HTTP framing guards, per-request `virtual.Arena`, `core:encoding/json`, `core:crypto/hmac`, loopback `:0` sockets. |
| [`server/blueprints.odin`](../server/blueprints.odin) | Static `@(rodata)` catalog of all **5 End-of-Act Blueprint tracks (15 standalone project briefs)** returned inside `GET /api/missions`. | `@(rodata)`, structured JSON contract. |
| [`server/telemetry.odin`](../server/telemetry.odin) | Temp-dir prefix stripping (including macOS `/private/var/` aliases), Odin stderr diagnostic parser, Kenji `friendly_compiler_tip` translator, nonced `@@CATBOT_EVENT_<nonce>` extractor, and Act I–II evaluators. | `core:encoding/json`, `strings.split_lines_iterator`. |
| [`server/telemetry_act3_5.odin`](../server/telemetry_act3_5.odin) | Mission evaluators and extreme-value / common-mistake quirk triggers for **Acts III–V (`M13–M27`)**. | Behavioral telemetry grading + `push_reaction`. |
| [`server/server_test.odin`](../server/server_test.odin) | Full `@(test)` suite covering diagnostics, anti-spoofing, HTTP framing/CSRF/symlink defenses, 2.5s infinite-loop reaping, `>64 KiB` output drain, all **27 mission solutions** + quirks, blueprints, both Raylib & TD dry-run builds, and zero-leak verification. | `@(test)`, live loopback TCP sockets, `virtual.Arena`. |

### Concurrency & Memory Model
- **Fixed worker pool:** `accept_loop_proc` polls the listening socket (`100ms` ticks for responsive shutdown), marks every accepted client socket `FD_CLOEXEC`, and enqueues it onto a ring buffer (`JOB_QUEUE_CAP :: 64`, returning `503 Service Unavailable` if saturated) drained by `8` worker threads.
- **Per-request arena:** `handle_connection` initializes a growing `virtual.Arena` on the stack, passes `virtual.arena_allocator(&arena)` to request parsing, routing, and execution, and tears down all request allocations in one `defer virtual.arena_destroy(&arena)` + `defer free_all(context.temp_allocator)`.
- **Long-lived state separation:** Server fields and background desktop-app reaper state explicitly allocate on `state.heap_alloc`, never a request arena, so `when ODIN_DEBUG` `mem.Tracking_Allocator` proves **0 leaks / 0 bad frees** on exit.

### HTTP/1.1 Framing & Security Model
Because this server executes local code, it enforces strict loopback-only defenses in `server/http.odin`:

- **Loopback bind only:** Listens exclusively on `net.IP4_Loopback` (`127.0.0.1`).
- **Framing limits:** Rejects headers `> 16 KiB` (`431`), bodies `> 128 KiB` (`413`), slow reads past `5s`, any `Transfer-Encoding` header (`400`), duplicate `Host` or `Content-Length` headers (`400`), and non-`GET`/`HEAD`/`POST` methods (`405`).
- **DNS-rebinding & CSRF protection:**
  - Every request must send a `Host` header matching `127.0.0.1:<port>` or `localhost:<port>` (`400` otherwise).
  - Every `POST` rejects `Sec-Fetch-Site: cross-site` (`403`), non-loopback `Origin` (`403`), and non-`application/json` `Content-Type` (`415`).
- **Response hardening:** Every response includes `Cache-Control: no-store`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, and a strict `Content-Security-Policy` (`default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'`).
- **Symlink-safe static serving:** `read_static_web_file` percent-decodes the path (rejecting NUL bytes, backslashes, `.`, `..`), calls `posix.lstat` on **every** path segment to reject symlinks, checks `posix.realpath` stays strictly under `web_root/`, opens with `{.CLOEXEC, .NOFOLLOW}`, and verifies `posix.fstat` is a regular file (`<= 16 MiB`).
- **Strict source whitelist:** `/api/server-source` only reads filenames present in the compile-time `SERVER_SOURCE_WHITELIST` array (`12` files in `server/`).

### Two-Phase Sandbox Runner & Native Desktop Launchers (`server/runner.odin`)
1. **Stage:** Creates a fresh `catbot-run-*` temp directory (`defer os.remove_all`), generates a 64-bit cryptographic hex nonce (`core:crypto`), stages `user.odin` (rewriting `"vendor:raylib"` → `"./mock_rl"` when `uses_mock_rl` is true), and writes the mission harness files with the nonce injected.
2. **Phase 1 — Compile (`12s` timeout):** Runs `odin build <tmp_dir> -out:<bin> -debug` (or `odin check <tmp_dir> -debug` when `mode == "check"`) in a dedicated process group (`setpgid(0, 0)`). `spawn_mutex` serializes pipe creation (`FD_CLOEXEC`) + `fork` + parent write-end close so concurrent workers never leak descriptors across unrelated children.
3. **Phase 2 — Execute (`2.5s` timeout):** Executes the compiled binary with a minimal sanitized environment (`PATH=/usr/bin:/bin`, `TMPDIR=<tmp_dir>`, `HOME=<tmp_dir>`), non-blocking `stdout`/`stderr` pipes drained via `posix.poll` past the `64 KiB` capture cap, and guaranteed `kill(-pid, .SIGKILL)` + `waitpid` reaping on timeout (**0 zombie or orphan processes**).
4. **Anti-spoof telemetry:** `extract_nonced_events` only parses `@@CATBOT_EVENT_<nonce> <json>` lines matching the per-run cryptographic nonce and strips them from user-visible `stdout`.
5. **Safe Native Raylib Launcher (`POST /api/launch-raylib`):** Rejects `NaN`/`Inf`, clamps `jumpVel` (`[-2400, 800]`) and `gravity` (`[-400, 5000]`), copies `starter-project/{main,game,level}.odin` to a temp dir, writes a generated **numeric-only** `workshop_tuning.odin` (zero raw code injection), builds (`20s` timeout), and enforces **max 1 live desktop PID** via `stop_active_raylib` + background reaper thread.
6. **Safe Native Tower Defense Launcher (`POST /api/launch-tower-defense`):** Rejects `NaN`/`Inf`, clamps `startGold` (`[40, 2000]`), `waveSpeed` (`[0.5, 4.0]`), and `towerRange` (`[60, 400]`), copies `tower-defense-starter/{main,grid,aseprite,game}.odin` and all 6 Aseprite files under `assets/` to a temp dir, generates a **numeric-only** `workshop_tuning.odin` (`START_GOLD`, `WAVE_SPEED`, `TOWER_RANGE`), builds with `odin build -debug`, and shares the single-process `Active_Raylib` reaper so at most one native game window runs at a time.

---

## Deterministic Aseprite Asset Pipeline (`tools/gen_aseprite_sheets.py`)

Running `make assets` (`python3 tools/gen_aseprite_sheets.py`) deterministically generates three paired sprite sheets (`clockwork_creep`, `brass_towers`, `fx_sparks`) as `.png` + Aseprite-compatible `.json` (`frames` + `meta.frameTags` with `forward` and `pingpong` animations) into both:
- `tower-defense-starter/assets/` — embedded into the native binary at compile time via `#load(...)`, decoded with `rl.LoadImageFromMemory`, and configured with `rl.SetTextureFilter(tex, .POINT)` for razor-sharp pixel art.
- `web/assets/` — loaded in the browser by `web/assets_loader.js` with `ctx.imageSmoothingEnabled = false` so the Act III Canvas stage renders the exact same sprites as the desktop game.

Each sprite tile is `32×32` inside a `34×34` cell (`1px` transparent gutter padding) to prevent texture bleed under any transform or scale.

---

## Standalone Production REST API (`rest-api-starter/`, `package leaderboard_api`)

A deployable zero-dependency Odin HTTP/1.1 service pairing with the desktop games:
- [`rest-api-starter/http.odin`](../rest-api-starter/http.odin) — Bounded HTTP/1.1 parser (`16 KiB` headers `431`, `64 KiB` body `413`, smuggling rejection `400`, slowloris timeouts).
- [`rest-api-starter/router.odin`](../rest-api-starter/router.odin) — Path parameter routing (`/api/v1/scores/:game`), `X-Request-Id`, `Sec-Fetch-Site: cross-site` CSRF defense (`403`), per-request `virtual.Arena`, and typed JSON `400`/`422` validation via `union #shared_nil` + `or_return`.
- [`rest-api-starter/auth.odin`](../rest-api-starter/auth.odin) — Constant-time HMAC-SHA256 (`hmac.sum(.SHA256, ...)` + `crypto.compare_constant_time == 1`) and `sync.Mutex` per-client Token Bucket (`429 Too Many Requests` + `Retry-After`).
- [`rest-api-starter/store.odin`](../rest-api-starter/store.odin) — `sync.RW_Mutex` leaderboard with atomic temp-file + `os.rename` persistence and a documented `foreign import sqlite "system:sqlite3"` C FFI swap seam.
- [`rest-api-starter/main.odin`](../rest-api-starter/main.odin) — `GET /healthz`, `GET /readyz` (`200 → 503` on `SIGTERM`/`SIGINT` drain), lock-free atomic Prometheus `GET /metrics`.
- [`rest-api-starter/api_test.odin`](../rest-api-starter/api_test.odin) — Ephemeral `:0` loopback HTTP integration test suite passing `odin test -debug -strict-style -vet` and `odin test -debug -sanitize:address` with **0 leaks**.
- [`rest-api-starter/Caddyfile`](../rest-api-starter/Caddyfile) & [`rest-api-starter/Dockerfile`](../rest-api-starter/Dockerfile) — Automatic-TLS reverse proxy config and multi-stage non-root container build with `/healthz` healthcheck.

---

## REST API Contract (`server/`)

| Endpoint | Method | Request / Query | Response Shape |
|---|---|---|---|
| `/api/health` | `GET` | — | `{ "ok": true, "odinVersion": "odin version dev-2026-12...", "port": 8686 }` |
| `/api/missions` | `GET` | — | `{ "version": 1, "sessionMinutes": 15, "missions": [Mission_Spec...], "beats": [Level_Beat...], "blueprints": [Act_Blueprint...] }` |
| `/_ga-runner/odin` *(alias `/api/run`)* | `POST` | `{ "missionId": "m13-pathfinding", "code": "...", "mode": "run" \| "check" }` | `{ "ok": true, "phase": "compile"\|"run"\|"timeout"\|"error", "passed": bool, "exitCode": int, "timedOut": bool, "truncated": bool, "compileMs": int, "runMs": int, "stdout": string, "stderr": string, "diagnostics": [Diagnostic], "telemetry": Telemetry_Data, "reactions": [Reaction], "discoveredReactionIds": [string], "kenjiSummary": string }` |
| `/api/launch-raylib` | `POST` | Query `?dryRun=1` optional; Body `{ "missionId": "m8-physics", "jumpVel": -420, "gravity": 980 }` | `{ "ok": true, "pid": int, "dryRun": bool, "jumpVel": f32, "gravity": f32, "compileMs": int, "message": string }` |
| `/api/launch-tower-defense` | `POST` | Query `?dryRun=1` optional; Body `{ "missionId": "m16-economy-upgrades", "startGold": 120, "waveSpeed": 1.0, "towerRange": 140 }` | `{ "ok": true, "pid": int, "dryRun": bool, "startGold": int, "waveSpeed": f32, "towerRange": f32, "compileMs": int, "message": string }` |
| `/api/server-source` | `GET` | Optional `?file=runner.odin` | Without `file`: `{ "files": [{ "name", "title", "conceptTag", "lineCount" }] }`; with `file`: `{ "name", "title", "conceptTag", "content", "lineCount" }` |

### `game-anything` `deep-skill` Integration
- **`POST /_ga-runner/odin`:** Implements the exact loopback JSON runner contract that a `game-anything` host proxies to registered local language runners.
- **`window.__GA__` & `beats[]`:** `web/app.js` exposes `window.__GA__ = { version: 1, phase: () => state.missionId }`, and `GET /api/missions` returns `beats[]` alongside all 27 missions and 5 Act blueprints.

---

## Frontend Brass Diorama Architecture (`web/`)

Zero bundler, zero framework, zero external CDN fonts or scripts — every asset loads directly from `web/`:

- [`web/index.html`](../web/index.html) — Semantic landmark shell (topbar with dynamic Raylib / Tower Defense launcher CTA, Hollerith code card, accessible vertical splitter, stage canvas + M8 play pad, always-visible `GOAL` strip, anchored Brass Term Explainer overlay `#term-overlay`, Kenji strip with guided walkthrough stepper `← Prev · Line 1/N · Next → · Goal` and Key Terms brass pills, and 4 `position: fixed` slide-over drawers for 5-Act Mission Map + Blueprints `M`, Odin Field Manual `G`, Server Odin `S`, and Source Dive `D`).
- [`web/boot-layout.js`](../web/boot-layout.js) — Synchronous `<head>` script that restores `--split` from `localStorage` (`odin_lab_state_v1`) before first paint, preventing layout shift on reload.
- [`web/style.css`](../web/style.css) — Brass Diorama visual tokens (twilight walnut `#1D1824`–`#4F3324`, warm brass `#D8A657`, ivory Hollerith card), fixed-slot topbar/card geometry (`CLS = 0`), GPU-translated step & Field Manual category indicators (`translate3d`), `>= 36px` interactive targets, and `@media (prefers-reduced-motion: reduce)` support.
- [`web/glossary.js`](../web/glossary.js) — Beginner-zero Odin Field Manual & glossary database: **66 curated entries** across **9 categories** (`Basics`, `Types`, `Procedures`, `Loops`, `Memory`, `Data`, `Raylib`, `Concurrency`, `REST API`, plus `All`), per-mission `MISSION_TERMS` mappings (`M1–M27`), and `resolveInlineTermId`.
- [`web/app.js`](../web/app.js) — State & `localStorage` persistence (`odin_lab_state_v1`), dual-layer syntax-highlighted Hollerith editor, auto-started guided line walkthrough, 5-Act Mission Map + End-of-Act Blueprint cards, clickable `.term-inline` + `#term-overlay`, Field Manual (`G`) search & filtering, `output-overlay` drawer, splitter drag/keyboard handler, and `/_ga-runner/odin`, `/api/launch-raylib`, `/api/launch-tower-defense` orchestration.
- [`web/assets_loader.js`](../web/assets_loader.js) — Fetches `web/assets/{clockwork_creep,brass_towers,fx_sparks}.{png,json}`, parses Aseprite `frameTags` (`forward`/`pingpong`), and draws crisp pixel-art frames (`imageSmoothingEnabled = false`) on the HTML5 Canvas.
- [`web/stage.js`](../web/stage.js) — 60 FPS DPR-capped (`<= 2`) HTML5 Canvas engine rendering Acts I–II (`M1–M12`), bench hitboxes, swinging desk lamp physics, particle sparks, live M8 platformer controls, and dispatching Act III–V scenes to `stage_act3.js` and `stage_act4_5.js`.
- [`web/stage_act3.js`](../web/stage_act3.js) — Dedicated Canvas renderers and animations for all 5 **Act III Tower Defense** toys (`M13–M17`), including live BFS flow-field heatmaps, Aseprite sprites, homing missiles, upgrades, and OOM test bench.
- [`web/stage_act4_5.js`](../web/stage_act4_5.js) — Dedicated Canvas renderers and animations for all 10 **Act IV Concurrency (`M18–M22`)** and **Act V REST API (`M23–M27`)** toys.
- [`web/audio.js`](../web/audio.js) — Procedural Web Audio API foley synthesizer with zero audio asset files.

---

## Local Developer Commands

```bash
# Regenerate deterministic Aseprite PNG + JSON sprite sheets
make assets

# Type-check & vet all packages (release + debug)
make check

# Run full Odin unit + integration + leak tests across all packages (0 leaks / 0 bad frees)
make test-all

# Run AddressSanitizer (-sanitize:address) verification across starter & REST API packages
make test-asan

# Build standalone binary bin/odin-lab-server
make build

# Run server in debug mode (enables server-side mem.Tracking_Allocator on shutdown)
make dev

# Run server normally on http://127.0.0.1:8686
make run

# Run headless Playwright E2E + CLS=0 + visual QA verification
# (requires `playwright` installed or PLAYWRIGHT_PATH=/path/to/playwright)
make qa
```
