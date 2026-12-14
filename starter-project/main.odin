package game

import "core:c"
import "core:fmt"
import "core:math"
import rl "vendor:raylib"

@(private = "file")
build_catbot_sheet :: proc() -> rl.Texture2D {
	img := rl.GenImageColor(128, 96, rl.BLANK)
	defer rl.UnloadImage(img)

	// Brass Diorama Catbot sprite sheet (zero external assets needed).
	palette := [3]rl.Color{
		rl.Color{236, 192, 120, 255},
		rl.Color{255, 210, 117, 255},
		rl.Color{245, 236, 217, 255},
	}
	for row in 0 ..< 3 {
		for col in 0 ..< 4 {
			ox := c.int(col * 32)
			oy := c.int(row * 32)
			bob := c.int((col % 2) * 2)
			rl.ImageDrawRectangle(&img, ox + 6, oy + 8 + bob, 20, 18, palette[row])
			rl.ImageDrawRectangle(&img, ox + 8, oy + 4 + bob, 4, 4, palette[row])
			rl.ImageDrawRectangle(&img, ox + 20, oy + 4 + bob, 4, 4, palette[row])
			rl.ImageDrawRectangle(&img, ox + 11, oy + 12 + bob, 3, 3, rl.Color{23, 18, 26, 255})
			rl.ImageDrawRectangle(&img, ox + 19, oy + 12 + bob, 3, 3, rl.Color{23, 18, 26, 255})
		}
	}
	return rl.LoadTextureFromImage(img)
}

@(private = "file")
build_jump_sound :: proc() -> rl.Sound {
	SAMPLE_RATE :: 22050
	FRAME_COUNT :: 2205
	samples := make([]i16, FRAME_COUNT, context.temp_allocator)
	for i in 0 ..< FRAME_COUNT {
		t := f32(i) / f32(SAMPLE_RATE)
		freq := f32(340.0 + t * 520.0)
		env := 1.0 - f32(i) / f32(FRAME_COUNT)
		samples[i] = i16(math.sin(2.0 * math.PI * freq * t) * env * 9000.0)
	}
	wave := rl.Wave{
		frameCount = FRAME_COUNT,
		sampleRate = SAMPLE_RATE,
		sampleSize = 16,
		channels   = 1,
		data       = raw_data(samples),
	}
	return rl.LoadSoundFromWave(wave)
}

main :: proc() {
	when ODIN_DEBUG {
		// Note: `when` does NOT open a new lexical scope in Odin, so this `defer`
		// executes when `main` exits (after all window, texture, sound, and level defers).
		track: Tracking_Allocator_State
		context.allocator = init_tracking_allocator(&track.inner, context.allocator)
		defer {
			leaks, bad_frees := report_and_destroy_tracking(&track.inner)
			if leaks > 0 {
				fmt.eprintfln("LEAKS: %d allocations", leaks)
			}
			if bad_frees > 0 {
				fmt.eprintfln("BAD FREES: %d", bad_frees)
			}
		}
	}

	rl.SetConfigFlags({.WINDOW_RESIZABLE, .VSYNC_HINT})
	rl.InitWindow(SCREEN_WIDTH, SCREEN_HEIGHT, "Catbot's Brass Workshop — Odin + Raylib Cartridge")
	defer rl.CloseWindow()

	rl.InitAudioDevice()
	defer rl.CloseAudioDevice()
	rl.SetTargetFPS(60)

	sheet := build_catbot_sheet()
	defer rl.UnloadTexture(sheet)

	jump_sfx := build_jump_sound()
	defer rl.UnloadSound(jump_sfx)

	world: World
	init_world(&world)
	world.screen = Screen_Playing{}

	level: Level_Runtime
	if err := level_init_default(&level); err != nil {
		fmt.eprintln("Failed to init level arena:", err)
		return
	}
	defer level_destroy(&level)

	_, _ = spawn_drone(&world, Drone_Id(101), {440, 240})

	camera := rl.Camera2D{
		offset = {SCREEN_WIDTH * 0.5, SCREEN_HEIGHT * 0.5},
		target = {SCREEN_WIDTH * 0.5, SCREEN_HEIGHT * 0.5},
		zoom   = 1.0,
	}

	score := 0
	for !rl.WindowShouldClose() {
		dt := min(rl.GetFrameTime(), 0.05)

		if rl.IsKeyPressed(.F2) {
			if .Editor_Mode in world.player.flags {
				world.player.flags -= {.Editor_Mode}
				world.screen = Screen_Playing{score = score}
			} else {
				world.player.flags += {.Editor_Mode}
				world.screen = Screen_Editor{}
			}
		}

		if .Editor_Mode in world.player.flags {
			mouse_world := rl.GetScreenToWorld2D(rl.GetMousePosition(), camera)
			if rl.IsMouseButtonPressed(.LEFT) {
				append(&level.platforms, Rect{x = mouse_world.x - 50, y = mouse_world.y - 8, w = 100, h = 16})
			}
			if rl.IsMouseButtonPressed(.RIGHT) {
				remove_platforms_at(&level.platforms, {mouse_world.x, mouse_world.y})
			}
		} else {
			move_x: f32 = 0
			if rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT) {
				move_x -= 1
			}
			if rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT) {
				move_x += 1
			}
			jumped := rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP)
			if jumped && .Grounded in world.player.flags {
				rl.PlaySound(jump_sfx)
			}
			step_player(&world, Input_State{move_x = move_x, jump_pressed = jumped}, level.platforms[:], dt)
			score += collect_coins(&world.player, level.coins[:])
		}

		step_sparks(&world, dt)
		_ = build_frame_commands(level.platforms[:], context.temp_allocator)

		rl.BeginDrawing()
		// Twilight walnut Brass Diorama workshop backdrop
		rl.ClearBackground(rl.Color{23, 18, 26, 255})

		rl.BeginMode2D(camera)
		rl.DrawRectangle(0, i32(FLOOR_Y), SCREEN_WIDTH, 120, rl.Color{42, 31, 27, 255})
		rl.DrawRectangle(0, i32(FLOOR_Y), SCREEN_WIDTH, 4, rl.Color{200, 141, 61, 255})
		for plat in level.platforms {
			rl.DrawRectangleRec(rl.Rectangle{plat.x, plat.y, plat.w, plat.h}, rl.Color{200, 141, 61, 255})
		}
		for coin in level.coins {
			if !coin.collected {
				rl.DrawCircleV({coin.pos.x, coin.pos.y}, 8, rl.Color{255, 210, 117, 255})
			}
		}

		anim := world.player.anims[world.player.active_anim]
		flip: f32 = (.Facing_Left in world.player.flags) ? -1 : 1
		src := rl.Rectangle{f32(anim.frame * 32), f32(anim.row * 32), 32 * flip, 32}
		dst := rl.Rectangle{world.player.pos.x, world.player.pos.y, 48, 48}
		rl.DrawTexturePro(sheet, src, dst, {24, 48}, 0, rl.WHITE)

		for i in 0 ..< world.spark_count {
			if world.sparks[i].active {
				rl.DrawRectangleV({world.sparks[i].pos.x, world.sparks[i].pos.y}, {4, 4}, rl.Color{255, 210, 117, 255})
			}
		}
		rl.EndMode2D()

		hud := fmt.ctprintf(
			"CATBOT WORKSHOP | %s | SCORE: %d | JUMP_VEL: %.0f | GRAVITY: %.0f | F2: EDITOR",
			screen_label(world.screen),
			score,
			world.jump_impulse,
			world.gravity,
		)
		rl.DrawText(hud, 16, 16, 18, rl.Color{245, 236, 217, 255})
		rl.EndDrawing()

		free_all(context.temp_allocator)
	}
}
