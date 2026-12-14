package breakout

import "core:fmt"
import rl "vendor:raylib"

main :: proc() {
	rl.InitWindow(i32(SCREEN_W), i32(SCREEN_H), "BREAKOUT '86 — Blank-File Capstone")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	game: Game
	init_game(&game)
	defer destroy_game(&game)

	for !rl.WindowShouldClose() {
		dt := min(rl.GetFrameTime(), 0.05)
		move_x: f32 = 0
		if rl.IsKeyDown(.LEFT) || rl.IsKeyDown(.A) { move_x -= 1 }
		if rl.IsKeyDown(.RIGHT) || rl.IsKeyDown(.D) { move_x += 1 }
		step_paddle(&game, move_x, dt)
		step_ball(&game, dt)

		rl.BeginDrawing()
		rl.ClearBackground(rl.Color{14, 20, 18, 255})
		hud := fmt.ctprintf("BREAKOUT '86 | SCORE: %d", game.score)
		rl.DrawText(hud, 16, 12, 18, rl.RAYWHITE)
		rl.EndDrawing()
		free_all(context.temp_allocator)
	}
}
