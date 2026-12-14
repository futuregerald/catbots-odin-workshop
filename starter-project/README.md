# Catbot's Brass Workshop — Odin + Raylib Starter Cartridge

Zero-asset runnable Odin `dev-2026-12` + `vendor:raylib` starter cartridge paired with **Catbot's Odin Workshop** (`odin-lab`).

## 1. Check Your Odin Install
```bash
odin version
# Expected: odin version dev-2026-12 (or newer)
```
`vendor:raylib` ships bundled with Odin — zero external dependencies or asset downloads needed.

## 2. Tour of `package game` & `main :: proc()`
In Odin, **every `.odin` file in the same directory belongs to one package** (`package game`). Files share types and procedures automatically — there are no header files and no sibling imports.

- [`main.odin`](main.odin) — Entry point `main :: proc()`. Sets up `when ODIN_DEBUG` `mem.Tracking_Allocator` (note: `when` does **not** open a new lexical scope, so its `defer` runs when `main` exits), opens the 60 Hz Raylib window in the Brass Diorama palette, generates procedural sprite & audio buffers, runs the input/editor/render loop, and flushes `free_all(context.temp_allocator)` at frame end.
- [`workshop_tuning.odin`](workshop_tuning.odin) — Unified `JUMP_VEL` and `GRAVITY` constants matching Mission 8. Launching native Raylib from the web workshop copies this folder to a temp directory and swaps only this file with your validated `f32` tuning constants.
- [`game.odin`](game.odin) — Pure headless game logic (zero `vendor:raylib` imports): zero-init structs, `[Anim_Kind]Anim`, `update_anim(^Anim, f32)`, `for &coin in coins`, `#reverse for` + `unordered_remove`, `union #no_nil`, `distinct u32` IDs, `bit_set[Status_Flag; u8]`, `#soa[MAX_SPARKS]Spark`, `[dynamic; 16]Spark`, and generational `Entity_Handle{idx, gen}`.
- [`level.odin`](level.odin) — Persistent `core:mem/virtual` Arena level storage, lexical `defer`, and modern `core:os` + `core:encoding/json` save/load with `union #shared_nil` + `or_return`.
- [`game_test.odin`](game_test.odin) — Headless `@(test)` suite proving physics, pointer iteration, reverse swap-removal, JSON save/load, `#soa`, generational handles, and **0 leaks / 0 bad frees**.

## 3. Build, Test & Run
```bash
odin check . -strict-style -vet
odin test . -strict-style -vet
odin run . -debug
```

## 4. Next Step: Blank-File Capstone
Build a brand-new 60 Hz Breakout game from scratch in **[`../exercises/capstone-breakout/`](../exercises/capstone-breakout/SPEC.md)**!
