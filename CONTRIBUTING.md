# Contributing to Catbot's Odin Workshop

Thanks for helping make learning modern Odin (`dev-2026-12`) and Raylib more playful, accurate, and tactile!

---

## Development Setup

1. Install **Odin `dev-2026-12` or newer** ([odin-lang.org/docs/install](https://odin-lang.org/docs/install/)).
2. Clone the repository and verify the baseline:
   ```bash
   make check
   make test
   ```
3. Run the local server in debug mode (reports any server-side leaks or bad frees on `Ctrl+C`):
   ```bash
   make dev
   ```
4. *(Optional)* For automated browser QA (`make qa`), install Playwright (`npm install playwright`) or pass `PLAYWRIGHT_PATH=/path/to/playwright make qa`.

### Branch & Pull Request Workflow
- Branch from `main` using a descriptive name (e.g. `feat/m13-shaders`, `fix/m8-lamp-hitbox`, `docs/curriculum-typo`).
- Keep PRs focused, include a concise summary and verification output (`make check && make test`), and ensure no local paths, binaries, or scratch files are committed.

---

## Coding Standards

### Odin (`server/`, `starter-project/`, `exercises/capstone-breakout/`)
- **Strict compilation:** Every package must pass `odin check <pkg> -strict-style -vet` and `odin check <pkg> -debug -strict-style -vet`.
- **Zero leaks / zero bad frees:** `odin test server -debug -strict-style -vet` and `odin test starter-project -debug -strict-style -vet` must pass with **0 leaks** and **0 bad frees**.
- **Modern `dev-2026-12` idioms:**
  - Use `core:os` `(data, err)` APIs (not deprecated `core:os/os2` or old `os.read_entire_file_from_filename`).
  - Prefer `virtual.Arena` for per-request/per-level lifetimes, `context.temp_allocator` + `free_all` for per-frame scratch, `union #shared_nil` + `or_return` for error propagation, and `union #no_nil` for exhaustive state machines.
  - Maintain strict loopback-only security invariants in `server/http.odin` and `server/runner.odin` (bounded reads, `O_NOFOLLOW`, `FD_CLOEXEC`, `spawn_mutex`, nonced telemetry, and `kill(-pgid, .SIGKILL)` reaping).

### Frontend (`web/`)
- **Zero external CDNs or build tools:** Keep `web/` pure vanilla HTML/CSS/ES modules so the workshop runs 100% offline under the strict `Content-Security-Policy`.
- **Visual craft & `CLS = 0`:**
  - Maintain the Brass Diorama palette and warm Hollerith card aesthetic (no emoji UI icons, no thick one-sided left accent borders on rounded cards).
  - Never cause layout shifts (`CLS === 0`) when switching tabs, opening compiler output, resizing the splitter, or toggling drawers (`position: fixed` / fixed-slot controls).
  - Keep all interactive buttons at least `36px` tall with crisp `:focus-visible` outlines and `prefers-reduced-motion` support.

---

## Recipe: How to Add a New Mission (`M13+`)

Adding a new mission touches six well-defined places:

1. **Define the mission & behavioral harness (`server/missions.odin`):**
   - Add `M13_STARTER`, `M13_SOLUTION`, any playful `M13_DARE_*` snippets, and the `HARNESS_M13_*` files (`bench_state.odin` / `bench_main.odin` / `bench_fini.odin`) emitting `@@CATBOT_EVENT___NONCE__ <json>`.
   - Append the new `Mission_Spec` entry to `MISSION_LIST` (update the fixed array length `[12]` → `[13]`), specifying `id`, `number`, `act`, `harness_mode`, `toy_kind`, `uses_mock_rl`, `can_launch_rl`, `lines`, `dares`, optional `source_dive`, and `beat`.
   - Wire `case "m13-...":` in `build_mission_sandbox_files`.
2. **Add telemetry fields & reaction logic (`server/telemetry.odin`):**
   - If the new harness emits fields not already on `Telemetry_Data`, add them with matching `json:"..."` tags.
   - Add `case "m13-...":` in `evaluate_mission_outcome`, emitting both `clean_pass` and at least one playful extreme-value / common-mistake quirk reaction (`push_reaction`).
3. **Render the Brass Diorama toy (`web/stage.js`):**
   - Add mission state in `BrassDioramaStage`'s constructor (`this.m13 = { ... }`), handle telemetry + reaction animations in `applyRunResult`, register clickable toy hitboxes matching `Mission_Line.toy_id`, and add the scene draw routine in `_drawScene`.
4. **Add Key Terms & Field Manual entries (`web/glossary.js`):**
   - Add a `MISSION_TERMS['m13-...']` array of `5–7` key term IDs so Kenji's strip displays clickable brass pills for the mission.
   - If the mission introduces new Odin keywords, types, or Raylib procs, add beginner-zero entries to `GLOSSARY_TERMS` (with `meaning`, `validInputs`, `example`, `gotcha`, `missions`, `docsUrl`, `aliases`) and update `resolveInlineTermId` if needed.
5. **Add sound cues if needed (`web/audio.js`):**
   - Map any new reaction animation tag inside `playForReaction` to an existing or newly synthesized procedural Web Audio cue.
6. **Add automated tests (`server/server_test.odin` & `scripts/qa_verify.mjs`):**
   - Add `M13` solution + quirk tests in `server/server_test.odin` verifying real compilation, execution, pass/fail transitions, and zero leaks.
   - Update mission counts or E2E flows in `scripts/qa_verify.mjs` if applicable.

---

## Pre-PR Verification Checklist

- [ ] `make check` passes with zero warnings or errors.
- [ ] `make test` passes with **0 leaks** and **0 bad frees**.
- [ ] `make qa` passes (`CLS = 0`, zero console/page/HTTP errors, zero emoji/fingernail/small-target violations) if you modified `web/` or HTTP routes.
- [ ] No hardcoded personal filesystem paths, binaries, or scratch files are staged (`git status`).
- [ ] Docs (`README.md`, `docs/CURRICULUM.md`, `docs/ARCHITECTURE.md`) updated if endpoints, shortcuts, or missions changed.
