# Architecture & Developer Guide

Catbot's Odin Workshop is a self-contained local web application with **zero external runtime dependencies**: a pure-Odin (`dev-2026-12`) HTTP/1.1 server & POSIX sandbox runner serving a zero-build vanilla HTML/CSS/ES-module Brass Diorama frontend.

---

## System Overview

```mermaid
flowchart LR
    Browser["Browser · Brass Diorama UI<br/>(web/: HTML, CSS, Canvas 60 FPS, Web Audio)"]
    HTTP["Pure-Odin HTTP/1.1 Server<br/>(server/main.odin + http.odin)<br/>8 Workers · Per-Request virtual.Arena"]
    Runner["2-Phase POSIX Sandbox Runner<br/>(server/runner.odin + missions.odin)<br/>Temp Dir · Nonced Telemetry · pgid Reaper"]
    OdinBin["Local Odin Compiler<br/>(odin build -debug / odin check)"]
    RaylibApp["Native Desktop Cartridge<br/>(starter-project/ + vendor:raylib)"]

    Browser <-->|"GET /api/missions, /api/server-source<br/>POST /_ga-runner/odin"| HTTP
    Browser -->|"POST /api/launch-raylib<br/>(validated jumpVel, gravity)"| HTTP
    HTTP --> Runner
    Runner -->|"Phase 1: Compile (12s)<br/>Phase 2: Exec (2.5s)"| OdinBin
    Runner -->|"Temp copy + workshop_tuning.odin<br/>Max 1 live PID + reaper thread"| RaylibApp
```

---

## Pure-Odin Backend (`server/`, `package workshop_server`)

Every `.odin` file in `server/` compiles cleanly under `odin check server -strict-style -vet` and passes `odin test server -debug -strict-style -vet` with **0 leaks and 0 bad frees**.

### File-by-File Map

| File | Responsibility | Key Odin Idioms Used |
|---|---|---|
| [`server/main.odin`](../server/main.odin) | CLI flags (`--port`, `--odin`, `--root`), env resolution (`ODIN_LAB_PORT`, `ODIN_BIN`, `PATH`), loopback TCP listener (`127.0.0.1`), bounded 8-thread worker pool (`WORKER_POOL_SIZE :: 8`, `JOB_QUEUE_CAP :: 64`), graceful `SIGINT`/`SIGTERM` shutdown. | `core:net`, `core:thread`, `sync.Mutex`/`sync.Cond`, per-request `virtual.Arena`, `when ODIN_DEBUG` `mem.Tracking_Allocator`. |
| [`server/http.odin`](../server/http.odin) | Bounded HTTP/1.1 parser, loopback CSRF/Origin/Host guards, route dispatch, symlink-hardened static file serving from `web/`, and whitelisted `/api/server-source` reader. | `virtual.Arena`, `posix.lstat`, `posix.realpath`, `posix.open` with `{.CLOEXEC, .NOFOLLOW}`, `posix.fstat`. |
| [`server/runner.odin`](../server/runner.odin) | Two-phase compile + execute sandbox, non-blocking dual-pipe `posix.poll` drainer, POSIX process-group isolation, cryptographic run nonce, and single-instance native Raylib launcher with background reaper thread. | `core:crypto`, `posix.fork`/`setpgid`/`execve`/`kill(-pgid, .SIGKILL)`/`waitpid`, `spawn_mutex`, `FD_CLOEXEC`. |
| [`server/missions.odin`](../server/missions.odin) | Static `@(rodata)` catalog of all 12 `Mission_Spec` definitions, starter/solution/dare code, `Level_Beat` metadata, pure-Odin headless `mock_rl` package, and `bench_state`/`bench_main`/`bench_fini` harnesses. | `@(rodata)`, `@(fini)`, `type_info_of(type_of(...))`, dual `mem.Tracking_Allocator`. |
| [`server/telemetry.odin`](../server/telemetry.odin) | Temp-dir prefix stripping (including macOS `/private/var/` aliases), Odin stderr diagnostic parser, Kenji `friendly_compiler_tip` translator, nonced `@@CATBOT_EVENT_<nonce>` extractor, and all 12 mission evaluators + extreme-value reaction triggers. | `core:encoding/json`, `strings.split_lines_iterator`. |
| [`server/server_test.odin`](../server/server_test.odin) | End-to-end `@(test)` suite covering diagnostics, anti-spoofing, HTTP framing/CSRF/symlink defenses, 2.5s infinite-loop reaping, `>64 KiB` output drain, all 12 mission solutions + quirks, Raylib dry-run build, and zero-leak verification. | `@(test)`, live loopback TCP sockets, `virtual.Arena`. |

### Concurrency & Memory Model
- **Fixed worker pool:** `accept_loop_proc` polls the listening socket (`100ms` ticks for responsive shutdown), marks every accepted client socket `FD_CLOEXEC`, and enqueues it onto a ring buffer (`JOB_QUEUE_CAP :: 64`, returning `503 Service Unavailable` if saturated) drained by `8` worker threads.
- **Per-request arena:** `handle_connection` initializes a growing `virtual.Arena` on the stack, passes `virtual.arena_allocator(&arena)` to request parsing, routing, and execution, and tears down all request allocations in one `defer virtual.arena_destroy(&arena)` + `defer free_all(context.temp_allocator)`.
- **Long-lived state separation:** Server fields and background Raylib reaper state explicitly allocate on `state.heap_alloc`, never a request arena, so `when ODIN_DEBUG` `mem.Tracking_Allocator` proves **0 leaks / 0 bad frees** on exit.

### HTTP/1.1 Framing & Security Model
Because this server executes local code, it enforces strict loopback-only defenses in `server/http.odin`:

- **Loopback bind only:** Listens exclusively on `net.IP4_Loopback` (`127.0.0.1`).
- **Framing limits:** Rejects headers `> 16 KiB` (`431`), bodies `> 128 KiB` (`413`), slow reads past `5s`, any `Transfer-Encoding` header (`400`), duplicate `Host` or `Content-Length` headers (`400`), and non-`GET`/`HEAD`/`POST` methods (`405`).
- **DNS-rebinding & CSRF protection:**
  - Every request must send a `Host` header matching `127.0.0.1:<port>` or `localhost:<port>` (`400` otherwise).
  - Every `POST` rejects `Sec-Fetch-Site: cross-site` (`403`), non-loopback `Origin` (`403`), and non-`application/json` `Content-Type` (`415`).
- **Response hardening:** Every response includes `Cache-Control: no-store`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, and a strict `Content-Security-Policy` (`default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'`).
- **Symlink-safe static serving:** `read_static_web_file` percent-decodes the path (rejecting NUL bytes, backslashes, `.`, `..`), calls `posix.lstat` on **every** path segment to reject symlinks, checks `posix.realpath` stays strictly under `web_root/`, opens with `{.CLOEXEC, .NOFOLLOW}`, and verifies `posix.fstat` is a regular file (`<= 16 MiB`).
- **Strict source whitelist:** `/api/server-source` only reads filenames present in the compile-time `SERVER_SOURCE_WHITELIST` array (`6` files in `server/`).

### Two-Phase Sandbox Runner (`server/runner.odin`)
1. **Stage:** Creates a fresh `catbot-run-*` temp directory (`defer os.remove_all`), generates a 64-bit cryptographic hex nonce (`core:crypto`), stages `user.odin` (rewriting `"vendor:raylib"` → `"./mock_rl"` when `uses_mock_rl` is true), and writes the mission harness files with the nonce injected.
2. **Phase 1 — Compile (`12s` timeout):** Runs `odin build <tmp_dir> -out:<bin> -debug` (or `odin check <tmp_dir> -debug` when `mode == "check"`) in a dedicated process group (`setpgid(0, 0)`). `spawn_mutex` serializes pipe creation (`FD_CLOEXEC`) + `fork` + parent write-end close so concurrent workers never leak pipe descriptors across unrelated children.
3. **Phase 2 — Execute (`2.5s` timeout):** Executes the compiled binary directly with a minimal sanitized environment (`PATH=/usr/bin:/bin`, `TMPDIR=<tmp_dir>`, `HOME=<tmp_dir>`), non-blocking `stdout`/`stderr` pipes drained via `posix.poll` past the `64 KiB` capture cap (so chatty loops never pipe-deadlock), and guaranteed `kill(-pid, .SIGKILL)` + `waitpid` reaping on timeout (**0 zombie or orphan processes**).
4. **Anti-spoof telemetry:** `extract_nonced_events` only parses `@@CATBOT_EVENT_<nonce> <json>` lines matching the per-run cryptographic nonce and strips them from the user-visible `stdout`.
5. **Safe Native Raylib Launcher (`POST /api/launch-raylib`):** Rejects `NaN`/`Inf`, clamps `jumpVel` (`[-2400, 800]`) and `gravity` (`[-400, 5000]`), copies `starter-project/{main,game,level}.odin` to a temp dir, writes a generated `workshop_tuning.odin` containing **only** those two formatted `f32` constants (zero raw code injection), builds with a `20s` timeout, caps active desktop processes to `1` (`stop_active_raylib` kills/reaps any prior instance), and spawns a background reaper thread that cleans up the temp directory when the desktop window closes.

---

## REST API Contract

| Endpoint | Method | Request / Query | Response Shape |
|---|---|---|---|
| `/api/health` | `GET` | — | `{ "ok": true, "odinVersion": "odin version dev-2026-12...", "port": 8686 }` |
| `/api/missions` | `GET` | — | `{ "version": 1, "sessionMinutes": 15, "missions": [Mission_Spec...], "beats": [Level_Beat...] }` |
| `/_ga-runner/odin` *(alias `/api/run`)* | `POST` | `{ "missionId": "m4-wire", "code": "...", "mode": "run" \| "check" }` | `{ "ok": true, "phase": "compile"\|"run"\|"timeout"\|"error", "passed": bool, "exitCode": int, "timedOut": bool, "truncated": bool, "compileMs": int, "runMs": int, "stdout": string, "stderr": string, "diagnostics": [Diagnostic], "telemetry": Telemetry_Data, "reactions": [Reaction], "discoveredReactionIds": [string], "kenjiSummary": string }` |
| `/api/launch-raylib` | `POST` | Query `?dryRun=1` optional; Body `{ "missionId": "m8-physics", "jumpVel": -420, "gravity": 980 }` | `{ "ok": true, "pid": int, "dryRun": bool, "jumpVel": f32, "gravity": f32, "compileMs": int, "message": string }` |
| `/api/server-source` | `GET` | Optional `?file=runner.odin` | Without `file`: `{ "files": [{ "name", "title", "conceptTag", "lineCount" }] }`; with `file`: `{ "name", "title", "conceptTag", "content", "lineCount" }` |

### `game-anything` `deep-skill` Integration
Two intentional compatibility surfaces make this workshop plug cleanly into `game-anything`'s `deep-skill` mode:
- **`POST /_ga-runner/odin`:** Implements the exact loopback JSON runner contract that a `game-anything` host proxies to registered local language runners.
- **`window.__GA__` & `beats[]`:** `web/app.js` exposes `window.__GA__ = { version: 1, phase: () => state.missionId }`, and `GET /api/missions` returns a standard `beats[]` array (`id`, `kind`, `intendedDifficulty`, `rules`, `newConcepts`, `goal`, `minutes`).

---

## Frontend Brass Diorama Architecture (`web/`)

Zero bundler, zero framework, zero external CDN fonts or scripts — every asset loads directly from `web/`:

- [`web/index.html`](../web/index.html) — Semantic landmark shell (topbar, Hollerith code card, accessible vertical splitter, stage canvas + M8 play pad, anchored Brass Term Explainer overlay `#term-overlay`, Kenji strip with guided walkthrough stepper `← Prev · Line 1/N · Next → · Goal` and Key Terms brass pills, and 4 `position: fixed` slide-over drawers for Mission Map `M`, Odin Field Manual `G`, Server Odin `S`, and Raylib Source Dive `D`).
- [`web/boot-layout.js`](../web/boot-layout.js) — Synchronous `<head>` script that restores `--split` from `localStorage` (`odin_lab_state_v1`) before first paint, preventing layout shift on reload.
- [`web/style.css`](../web/style.css) — Brass Diorama visual tokens (twilight walnut `#1D1824`–`#4F3324`, warm brass `#D8A657`, ivory Hollerith card), fixed-slot topbar/card geometry (`CLS = 0`), GPU-translated step & Field Manual category indicators (`translate3d`), `>= 36px` interactive targets, and `@media (prefers-reduced-motion: reduce)` support.
- [`web/glossary.js`](../web/glossary.js) — Beginner-zero Odin Field Manual & glossary database: **48 curated Odin & Raylib terms** across **7 topic categories** (`Basics`, `Types`, `Procedures`, `Loops`, `Memory`, `Data`, `Raylib`, plus `All`), per-mission `MISSION_TERMS` mappings (`5–7` brass pills per mission), and `resolveInlineTermId` pattern matching that turns backticked Odin fragments in Kenji's text into clickable `.term-inline` chips.
- [`web/app.js`](../web/app.js) — State & `localStorage` persistence (`odin_lab_state_v1`: active `missionId`, per-mission `codes`, `completed` stamps, discovered `quirks`, `splitPct`, and `muted`), dual-layer syntax-highlighted Hollerith editor (`<textarea>` aligned over `<pre>` + synchronized scroll gutter with clickable error dots), auto-started guided line walkthrough (`walkthroughIndex`), clickable `.term-inline` + `#term-overlay` Brass Term Explainer, searchable Field Manual (`G`) scoring & filtering, `output-overlay` drawer (never shrinks the `>=520px` code slot), splitter drag/keyboard handler, and `POST /_ga-runner/odin` + `/api/launch-raylib` orchestration.
- [`web/stage.js`](../web/stage.js) — 60 FPS DPR-capped (`<= 2`) HTML5 Canvas engine rendering all 12 interactive Brass Diorama scenes, hit-testing clickable bench toys, swinging desk lamp physics, particle sparks, and live M8 platformer movement.
- [`web/audio.js`](../web/audio.js) — Procedural Web Audio API foley synthesizer (`click`, `lever`, `chirp`, `coin`, `jump`, `clang`, `thud`, `steam`, `whir`, etc.) with zero audio asset files.

---

## Local Developer Commands

```bash
# Type-check & vet all packages (release + debug)
make check

# Run full Odin unit + integration + leak tests (0 leaks / 0 bad frees)
make test

# Run server in debug mode (enables server-side mem.Tracking_Allocator on shutdown)
make dev

# Build standalone binary ./odin-lab-server
make build

# Run server normally on http://127.0.0.1:8686
make run

# Run headless Playwright E2E + CLS=0 + visual QA verification
# (requires `playwright` installed or PLAYWRIGHT_PATH=/path/to/playwright)
make qa
```
