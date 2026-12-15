package td_game

import "core:fmt"
import rl "vendor:raylib"

SCREEN_WIDTH  :: 960
SCREEN_HEIGHT :: 600

@(private = "file")
target_mode_label :: proc(m: Target_Mode) -> string {
	switch m {
	case .First:
		return "FIRST"
	case .Closest:
		return "CLOSEST"
	case .Strongest:
		return "STRONGEST"
	}
	return "FIRST"
}

@(private = "file")
next_target_mode :: proc(m: Target_Mode) -> Target_Mode {
	switch m {
	case .First:
		return .Closest
	case .Closest:
		return .Strongest
	case .Strongest:
		return .First
	}
	return .First
}

main :: proc() {
	when ODIN_DEBUG {
		track: Tracking_State
		context.allocator = init_tracking_state(&track, context.allocator)
		defer {
			leaks, bad_frees := finish_tracking_state(&track)
			if leaks > 0 {
				fmt.eprintfln("[td_game] LEAKS: %d allocations", leaks)
			}
			if bad_frees > 0 {
				fmt.eprintfln("[td_game] BAD FREES: %d", bad_frees)
			}
		}
	}

	rl.SetConfigFlags({.WINDOW_RESIZABLE, .VSYNC_HINT})
	rl.InitWindow(SCREEN_WIDTH, SCREEN_HEIGHT, "Brass Bastion — Catbot's Odin Tower Defense")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	creep_tex := load_pixel_texture(CREEP_PNG)
	defer rl.UnloadTexture(creep_tex)
	tower_tex := load_pixel_texture(TOWER_PNG)
	defer rl.UnloadTexture(tower_tex)
	fx_tex := load_pixel_texture(FX_PNG)
	defer rl.UnloadTexture(fx_tex)

	creep_sheet, err_c := parse_aseprite_sheet(CREEP_JSON)
	if err_c != nil {
		fmt.eprintln("Failed to parse clockwork_creep.json:", err_c)
		return
	}
	defer destroy_aseprite_sheet(&creep_sheet)

	tower_sheet, err_t := parse_aseprite_sheet(TOWER_JSON)
	if err_t != nil {
		fmt.eprintln("Failed to parse brass_towers.json:", err_t)
		return
	}
	defer destroy_aseprite_sheet(&tower_sheet)

	fx_sheet, err_fx := parse_aseprite_sheet(FX_JSON)
	if err_fx != nil {
		fmt.eprintln("Failed to parse fx_sparks.json:", err_fx)
		return
	}
	defer destroy_aseprite_sheet(&fx_sheet)

	world: TD_World
	init_td_world(&world)

	camera := rl.Camera2D{
		offset = {SCREEN_WIDTH * 0.5, SCREEN_HEIGHT * 0.5},
		target = {SCREEN_WIDTH * 0.5, SCREEN_HEIGHT * 0.5},
		zoom   = 1.0,
	}

	for !rl.WindowShouldClose() {
		if rl.IsKeyPressed(.ONE) {
			world.selected_kind = .Cannon
		}
		if rl.IsKeyPressed(.TWO) {
			world.selected_kind = .Tesla
		}
		if rl.IsKeyPressed(.THREE) {
			world.selected_kind = .Frost
		}
		if rl.IsKeyPressed(.SPACE) {
			world.speed_mult = 2.0 if world.speed_mult < 1.5 else 1.0
		}
		if rl.IsKeyPressed(.R) {
			init_td_world(&world)
		}
		if rl.IsKeyPressed(.U) && world.selected_tower >= 0 {
			_ = upgrade_tower(&world, world.selected_tower)
		}
		if rl.IsKeyPressed(.T) && world.selected_tower >= 0 && world.towers[world.selected_tower].active {
			world.towers[world.selected_tower].mode = next_target_mode(world.towers[world.selected_tower].mode)
		}

		camera.offset = {f32(rl.GetScreenWidth()) * 0.5, f32(rl.GetScreenHeight()) * 0.5}
		mouse_world := rl.GetScreenToWorld2D(rl.GetMousePosition(), camera)
		hover_tile, hover_ok := world_to_tile({mouse_world.x, mouse_world.y})

		if rl.IsMouseButtonPressed(.LEFT) && hover_ok {
			existing := find_tower_at(&world, hover_tile)
			if existing >= 0 {
				world.selected_tower = existing
			} else {
				_, _ = place_tower(&world, world.selected_kind, hover_tile)
			}
		}

		step_td_world(&world, rl.GetFrameTime())

		rl.BeginDrawing()
		rl.ClearBackground(rl.Color{24, 18, 15, 255})

		rl.BeginMode2D(camera)
		// Draw Brass Bastion grid & flow hints
		for y in 0 ..< GRID_ROWS {
			for x in 0 ..< GRID_COLS {
				rx := GRID_ORIGIN_X + f32(x) * TILE_SIZE
				ry := GRID_ORIGIN_Y + f32(y) * TILE_SIZE
				rec := rl.Rectangle{rx + 1, ry + 1, TILE_SIZE - 2, TILE_SIZE - 2}
				tile := world.grid[y][x]
				col := rl.Color{41, 31, 27, 255}
				switch tile {
				case .Empty:
					col = rl.Color{41, 31, 27, 255} if (x + y) % 2 == 0 else rl.Color{35, 27, 23, 255}
				case .Wall:
					col = rl.Color{72, 85, 102, 255}
				case .Spawn:
					col = rl.Color{186, 93, 58, 255}
				case .Exit:
					col = rl.Color{75, 126, 126, 255}
				}
				rl.DrawRectangleRec(rec, col)
				rl.DrawRectangleLinesEx(rec, 1, rl.Color{66, 51, 40, 255})
			}
		}

		// Placement ghost cursor
		if hover_ok && world.grid[hover_tile.y][hover_tile.x] == .Empty {
			valid := can_place_tower_in_world(&world, hover_tile) && world.gold >= TOWER_SPECS[world.selected_kind].cost
			gx := GRID_ORIGIN_X + f32(hover_tile.x) * TILE_SIZE
			gy := GRID_ORIGIN_Y + f32(hover_tile.y) * TILE_SIZE
			ghost_col := rl.Color{89, 199, 137, 90} if valid else rl.Color{224, 82, 66, 110}
			rl.DrawRectangleRec({gx + 2, gy + 2, TILE_SIZE - 4, TILE_SIZE - 4}, ghost_col)
			if valid {
				center := tile_center_world(hover_tile)
				rl.DrawCircleLinesV({center.x, center.y}, TOWER_RANGE * TOWER_SPECS[world.selected_kind].range_scale, rl.Color{216, 166, 87, 120})
			}
		}

		// Draw towers with crisp .POINT Aseprite frames
		for i in 0 ..< MAX_TOWERS {
			t := world.towers[i]
			if !t.active {
				continue
			}
			spec := TOWER_SPECS[t.kind]
			tag := spec.fire_tag if t.fire_timer > 0 else spec.idle_tag
			_, frame_r, ok_f := advance_aseprite_tag(tower_sheet, tag, t.anim_ms)
			if ok_f {
				dst := rl.Rectangle{t.pos.x, t.pos.y, 44, 44}
				rl.DrawTexturePro(tower_tex, rect_to_rl(frame_r), dst, {22, 22}, 0, rl.WHITE)
			}
			tier := upgrade_tier_index(t.upgrade)
			for p in 0 ..< tier {
				rl.DrawRectangle(i32(t.pos.x) - 12 + i32(p) * 8, i32(t.pos.y) + 16, 5, 4, rl.Color{255, 210, 117, 255})
			}
			if i == world.selected_tower {
				_, rng, _ := tower_effective_stats(t)
				rl.DrawCircleLinesV({t.pos.x, t.pos.y}, rng, rl.Color{235, 196, 125, 160})
			}
		}

		// Draw clockwork creeps
		for c in world.creeps {
			if !c.alive {
				continue
			}
			tag := "hit" if c.hit_flash > 0 else "walk"
			_, frame_r, ok_f := advance_aseprite_tag(creep_sheet, tag, c.anim_ms)
			if ok_f {
				tint := rl.Color{142, 216, 248, 255} if c.slow_timer > 0 else rl.WHITE
				dst := rl.Rectangle{c.pos.x, c.pos.y, 40, 40}
				rl.DrawTexturePro(creep_tex, rect_to_rl(frame_r), dst, {20, 20}, 0, tint)
			}
			bar_w := f32(30.0)
			ratio := clamp(f32(c.hp) / f32(max(c.max_hp, 1)), 0.0, 1.0)
			rl.DrawRectangle(i32(c.pos.x - 15), i32(c.pos.y - 24), i32(bar_w), 4, rl.Color{24, 18, 15, 220})
			rl.DrawRectangle(i32(c.pos.x - 15), i32(c.pos.y - 24), i32(bar_w * ratio), 4, rl.Color{89, 199, 137, 255})
		}

		// Draw homing missiles
		for m in world.missiles {
			if !m.active {
				continue
			}
			col := rl.Color{255, 210, 117, 255}
			if m.kind == .Tesla {
				col = rl.Color{89, 199, 137, 255}
			} else if m.kind == .Frost {
				col = rl.Color{142, 216, 248, 255}
			}
			rl.DrawCircleV({m.pos.x, m.pos.y}, 5, col)
		}

		// Draw #soa sparks & splash rings
		for i in 0 ..< MAX_SPARKS {
			if !world.sparks[i].active {
				continue
			}
			elapsed := int((world.sparks[i].max_life - world.sparks[i].life) * 1000.0)
			tag := "splash" if world.sparks[i].is_splash else "spark"
			_, frame_r, ok_f := advance_aseprite_tag(fx_sheet, tag, elapsed)
			if ok_f {
				sz := f32(52.0) if world.sparks[i].is_splash else f32(22.0)
				dst := rl.Rectangle{world.sparks[i].pos.x, world.sparks[i].pos.y, sz, sz}
				rl.DrawTexturePro(fx_tex, rect_to_rl(frame_r), dst, {sz * 0.5, sz * 0.5}, 0, rl.WHITE)
			}
		}
		rl.EndMode2D()

		sel_info := "NONE"
		if world.selected_tower >= 0 && world.towers[world.selected_tower].active {
			st := world.towers[world.selected_tower]
			sel_info = fmt.tprintf("%s Mk%d (%s)", TOWER_SPECS[st.kind].name, upgrade_tier_index(st.upgrade), target_mode_label(st.mode))
		}
		hud := fmt.ctprintf(
			"BRASS BASTION | GOLD: %d | LIVES: %d | WAVE: %d | SPEED: %.1fx | BUILD [1/2/3]: %s (%dg)",
			world.gold,
			world.lives,
			world.wave,
			world.speed_mult,
			TOWER_SPECS[world.selected_kind].name,
			TOWER_SPECS[world.selected_kind].cost,
		)
		rl.DrawText(hud, 20, 16, 18, rl.Color{245, 236, 217, 255})

		sub := fmt.ctprintf("SELECTED: %s | [LMB] Place/Select | [U] Upgrade | [T] Target Mode | [SPACE] 1x/2x | [R] Reset", sel_info)
		rl.DrawText(sub, 20, 44, 15, rl.Color{216, 166, 87, 255})

		if world.game_over {
			rl.DrawRectangle(280, 240, 400, 100, rl.Color{24, 18, 15, 235})
			rl.DrawRectangleLines(280, 240, 400, 100, rl.Color{224, 82, 66, 255})
			rl.DrawText("BASTION BREACHED — PRESS [R] TO REBUILD", 306, 280, 16, rl.Color{255, 210, 117, 255})
		}

		rl.EndDrawing()
		free_all(context.temp_allocator)
	}
}
