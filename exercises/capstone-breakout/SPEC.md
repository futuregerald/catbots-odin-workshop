# Blank-File Capstone — BREAKOUT '86 (Odin + Raylib)

Build a complete 60 Hz Breakout game from scratch using everything you learned across Chapters 1–12 and `starter-project/`.

## Starter Files & Expected Symbols (`package breakout`)
All `.odin` files in this folder belong to `package breakout`. The shipped starter shell (`main.odin`) already opens a 60 Hz window, reads `A`/`D`/`Left`/`Right` input, calls your logic procedures, and draws the score HUD **only** (paddle, ball, bricks, and sparks drawing is left for Step 3 below).

`main.odin` and `logic_test.odin` expect these exact declarations in `logic.odin` (already stubbed out so `odin check . -strict-style -vet` passes from minute one):

| Symbol | Exact Type / Signature | Role |
|---|---|---|
| `SCREEN_W`, `SCREEN_H` | `f32(640.0)`, `f32(360.0)` | Playfield dimensions (`i32(SCREEN_W)` passed to `rl.InitWindow`) |
| `MAX_SPARKS` | `64` | Compile-time constant capacity for `#soa[MAX_SPARKS]Spark` |
| `Vec2` | `[2]f32` | 2D position / velocity vector |
| `Rect` | `struct { x, y, w, h: f32 }` | Axis-aligned rectangle for paddle and bricks |
| `Brick` | `struct { rect: Rect, alive: bool, pts: int }` | Breakable brick entry stored in `Game.bricks` |
| `Spark` | `struct { pos: Vec2, vel: Vec2, life: f32, active: bool }` | Particle element stored in `#soa[MAX_SPARKS]Spark` |
| `Game` | `struct { paddle: Rect, ball_pos, ball_vel: Vec2, ball_radius: f32, bricks: [dynamic]Brick, sparks: #soa[MAX_SPARKS]Spark, spark_count: int, score: int }` | Full game state |
| `init_game` | `proc(g: ^Game)` | Zero-init `g^`, place paddle & ball, populate 40 alive bricks (5×8) |
| `destroy_game` | `proc(g: ^Game)` | `delete(g.bricks)` (called via `defer destroy_game(&game)`) |
| `step_paddle` | `proc(g: ^Game, move_x: f32, raw_dt: f32)` | Clamp `dt <= 0.05`, move `g.paddle.x`, clamp to `[0, SCREEN_W - g.paddle.w]` |
| `step_ball` | `proc(g: ^Game, raw_dt: f32)` | Integrate ball, bounce walls/paddle/alive bricks (`for &brick in g.bricks`), add `brick.pts` to `g.score`, spawn `#soa` sparks, call `prune_dead_bricks(&g.bricks)` |
| `prune_dead_bricks` | `proc(bricks: ^[dynamic]Brick) -> int` | Remove `!brick.alive` entries with `#reverse for` + `unordered_remove`, returning removed count |

## Step-by-Step Build Order
1. **Implement Pure Logic (`logic.odin`):**
   - Implement `init_game`, `step_paddle`, `step_ball`, and `prune_dead_bricks`.
   - Keep `logic.odin` 100% free of `vendor:raylib` imports so headless tests run fast without opening a window.
2. **Pass Headless Tests & Leak Checks (`logic_test.odin`):**
   ```bash
   odin check . -strict-style -vet
   odin test . -strict-style -vet
   ```
   The starter tests fail on the TODO stubs and turn green once your logic passes!
3. **Complete the Raylib Renderer (`main.odin`):**
   - Right now `main.odin` only clears the background and draws the `SCORE` HUD.
   - Add `rl.DrawRectangleRec` calls for `game.paddle` and each `brick` in `game.bricks`, `rl.DrawCircleV` for `game.ball_pos`, and a loop over `0 ..< game.spark_count` for active `#soa` sparks.
   - Run `odin run . -debug` and play your Breakout cartridge at 60 Hz!
