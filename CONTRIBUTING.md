# Contributing to Catbot's Odin Workshop

Thanks for helping make learning modern Odin (`dev-2026-12`), Raylib, Aseprite game pipelines, concurrency, and pure-Odin backend services more playful, accurate, and tactile!

---

## Development Setup

1. Install **Odin `dev-2026-12` or newer** ([odin-lang.org/docs/install](https://odin-lang.org/docs/install/)).
2. Clone the repository and verify the baseline:
   ```bash
   make check
   make test-all
   make test-asan
   ```
3. Run the local server in debug mode (reports any server-side leaks or bad frees on `Ctrl+C`):
   ```bash
   make dev
   ```
4. *(Optional)* If you edit `tools/gen_aseprite_sheets.py`, regenerate the deterministic pixel-art sprite sheets with Python 3 + Pillow:
   ```bash
   make assets
   ```
5. *(Optional)* For automated browser QA (`make qa`), install Playwright (`npm install playwright`) or pass `PLAYWRIGHT_PATH=/path/to/playwright make qa`.

### Branch & Pull Request Workflow
- Branch from `main` using a descriptive name (e.g. `feat/m28-shaders`, `fix/m14-aseprite-tag`, `docs/curriculum-typo`).
- Keep PRs focused, include a concise summary and verification output (`make check && make test-all && make test-asan`), and ensure no local paths, binaries, or scratch files are committed.

---

## Coding Standards

### Odin (`server/`, `starter-project/`, `tower-defense-starter/`, `rest-api-starter/`, `exercises/capstone-breakout/`)
- **Strict compilation:** Every package must pass `odin check <pkg> -strict-style -vet` and `odin check <pkg> -debug -strict-style -vet`.
- **Zero leaks / zero bad frees & ASan clean:** `make test-all` and `make test-asan` must pass with **0 leaks**, **0 bad frees**, and **0 AddressSanitizer findings**.
- **Modern `dev-2026-12` idioms:**
  - Use `core:os` `(data, err)` APIs (not deprecated `core:os/os2` or old `os.read_entire_file_from_filename`).
  - Prefer `virtual.Arena` for per-request/per-level/per-worker lifetimes, `context.temp_allocator` + `free_all` for per-frame scratch, `union #shared_nil` + `or_return` for error propagation, `union #no_nil` for exhaustive state machines, `sync.guard(&mu)` for scoped locks, and `crypto.compare_constant_time(...) == 1` for HMAC comparisons.
  - Maintain strict loopback-only security invariants in `server/http.odin` and `server/runner.odin` (bounded reads, `O_NOFOLLOW`, `FD_CLOEXEC`, `spawn_mutex`, nonced telemetry, numeric-only `workshop_tuning.odin` generation, and `kill(-pgid, .SIGKILL)` reaping).

### Frontend (`web/`)
- **Zero external CDNs or build tools:** Keep `web/` pure vanilla HTML/CSS/ES modules so the workshop runs 100% offline under the strict `Content-Security-Policy`.
- **Visual craft & `CLS = 0`:**
  - Maintain the Brass Diorama palette and warm Hollerith card aesthetic (no emoji UI icons, no thick one-sided left accent borders on rounded cards).
  - Never cause layout shifts (`CLS === 0`) when switching acts/missions, opening compiler output, resizing the splitter, or toggling drawers (`position: fixed` / fixed-slot controls).
  - Keep all interactive buttons at least `36px` tall with crisp `:focus-visible` outlines and `prefers-reduced-motion` support.

---

## Recipe: How to Add a New Mission (`M28+`)

Adding a new mission touches six well-defined places:

1. **Define the mission & behavioral harness (`server/missions_act*.odin` + `server/missions.odin`):**
   - Add `M28_STARTER`, `M28_SOLUTION`, playful `M28_DARE_*` snippets, and `HARNESS_M28_*` emitting `@@CATBOT_EVENT___NONCE__ <json>` inside the appropriate Act catalog file (or a new `server/missions_act6_*.odin` file registered in `init_all_missions` and `SERVER_SOURCE_WHITELIST` in `server/http.odin`).
   - Wire `case "m28-...":` in the corresponding `build_act*_sandbox_files` dispatcher.
2. **Add telemetry fields & reaction logic (`server/telemetry.odin` & `server/telemetry_act3_5.odin`):**
   - Add any new `Telemetry_Data` JSON fields in `server/telemetry.odin`.
   - Add `case "m28-...":` in the evaluator, emitting both `clean_pass` and at least one playful extreme-value / common-mistake quirk reaction (`push_reaction`).
3. **Render the Brass Diorama toy (`web/stage.js`, `web/stage_act3.js`, or `web/stage_act4_5.js`):**
   - Add mission animation state, apply telemetry + reaction visuals in `applyRunResult`, register clickable toy hitboxes matching `Mission_Line.toy_id`, and implement the scene draw routine.
4. **Add Key Terms & Field Manual entries (`web/glossary.js`):**
   - Add a `MISSION_TERMS['m28-...']` array of `5–7` key term IDs so Kenji's strip displays clickable brass pills for the mission.
   - Add any new beginner-zero entries to `GLOSSARY_TERMS` (with `meaning`, `validInputs`, `example`, `gotcha`, `missions`, `docsUrl`, `aliases`) and update `resolveInlineTermId` if needed.
5. **Add sound cues if needed (`web/audio.js`):**
   - Map any new reaction animation tag inside `playForReaction` to an existing or newly synthesized procedural Web Audio cue.
6. **Add automated tests (`server/server_test.odin` & `scripts/qa_verify.mjs`):**
   - Add `M28` solution + quirk tests in `server/server_test.odin` verifying real compilation, execution, pass/fail transitions, and zero leaks.
   - Update mission counts or E2E flows in `scripts/qa_verify.mjs` if applicable.

---

## Pre-PR Verification Checklist

- [ ] `make assets` produces zero unintended asset diff (if sprite sheets were untouched or cleanly regenerated).
- [ ] `make check` passes with zero warnings or errors across all Odin packages.
- [ ] `make test-all` passes with **0 leaks** and **0 bad frees**.
- [ ] `make test-asan` passes with **0 leaks** and **0 AddressSanitizer errors**.
- [ ] `make qa` passes (`CLS = 0`, zero console/page/HTTP errors, zero emoji/fingernail/small-target violations) if you modified `web/` or HTTP routes.
- [ ] No hardcoded personal filesystem paths, real personal info, binaries, or scratch files are staged (`git status`).
- [ ] Docs (`README.md`, `docs/CURRICULUM.md`, `docs/ARCHITECTURE.md`) updated if endpoints, shortcuts, blueprints, or missions changed.
