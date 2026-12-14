package game

import "core:mem"
import "core:os"
import "core:testing"

@(test)
test_physics_anim_and_coins :: proc(t: ^testing.T) {
	world: World
	init_world(&world)

	testing.expect_value(t, world.jump_impulse, JUMP_VEL)
	testing.expect_value(t, world.gravity, GRAVITY)

	platforms := []Rect{
		{x = 90, y = 360, w = 120, h = 16},
	}
	coins := []Coin{
		{pos = {120, 404}},
		{pos = {300, 404}},
	}

	collected := collect_coins(&world.player, coins)
	testing.expect_value(t, collected, 1)
	testing.expect(t, coins[0].collected, "first coin should be collected via pointer iteration")
	testing.expect(t, !coins[1].collected, "distant coin must remain uncollected")

	step_player(&world, Input_State{move_x = 1, jump_pressed = true}, platforms, 0.016)
	testing.expect(t, .Grounded not_in world.player.flags, "player should leave ground on jump")
	testing.expect(t, world.player.vel.y < 0, "jump velocity should move upward")

	for _ in 0 ..< 15 {
		update_anim(&world.player.anims[.Run], 0.02)
	}
	testing.expect(t, world.player.anims[.Run].frame > 0, "pointer update_anim must advance frame")
}

@(test)
test_reverse_unordered_remove :: proc(t: ^testing.T) {
	plats := make([dynamic]Rect, 0, 4)
	defer delete(plats)

	append(&plats, Rect{x = 10, y = 10, w = 40, h = 20})
	append(&plats, Rect{x = 12, y = 12, w = 40, h = 20})
	append(&plats, Rect{x = 200, y = 10, w = 40, h = 20})

	removed := remove_platforms_at(&plats, {20, 20})
	testing.expect_value(t, removed, 2)
	testing.expect_value(t, len(plats), 1)
}

@(test)
test_arena_json_and_zero_leaks :: proc(t: ^testing.T) {
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, context.allocator)
	old_alloc := context.allocator
	context.allocator = mem.tracking_allocator(&track)
	defer {
		context.allocator = old_alloc
		testing.expect_value(t, len(track.allocation_map), 0)
		testing.expect_value(t, len(track.bad_free_array), 0)
		mem.tracking_allocator_destroy(&track)
	}

	lv: Level_Runtime
	err := level_init_default(&lv)
	testing.expect(t, err == nil, "arena init must succeed")
	defer level_destroy(&lv)

	cmd_count := build_frame_commands(lv.platforms[:], context.temp_allocator)
	testing.expect_value(t, cmd_count, 3)

	tmp_path := "odin_starter_level_test.tmp.json"
	defer _ = os.remove(tmp_path)

	save_err := save_level_json(tmp_path, &lv)
	testing.expect(t, save_err == nil, "save_level_json should succeed")

	loaded, load_err := load_level_json(tmp_path, lv.alloc)
	testing.expect(t, load_err == nil, "load_level_json should succeed")
	testing.expect_value(t, len(loaded.platforms), 3)
	testing.expect_value(t, len(loaded.coins), 3)

	free_all(context.temp_allocator)
}

@(test)
test_union_no_nil_soa_and_generational_handles :: proc(t: ^testing.T) {
	world: World
	init_world(&world)

	testing.expect_value(t, screen_label(world.screen), "TITLE")

	h1, ok1 := spawn_drone(&world, Drone_Id(10), {200, 200})
	testing.expect(t, ok1, "first drone should spawn")
	testing.expect(t, despawn_drone(&world, h1), "first drone should despawn")

	h2, ok2 := spawn_drone(&world, Drone_Id(20), {240, 200})
	testing.expect(t, ok2, "recycled slot should spawn new drone")
	testing.expect_value(t, h2.idx, h1.idx)
	testing.expect(t, h2.gen > h1.gen, "generation must increment on recycle")

	_, stale_ok := resolve_drone(&world, h1)
	testing.expect(t, !stale_ok, "stale handle must be rejected after slot recycle")
	_, live_ok := resolve_drone(&world, h2)
	testing.expect(t, live_ok, "fresh handle must resolve cleanly")

	queue_spark_burst(&world, {100, 100}, 6)
	step_sparks(&world, 0.016)
	testing.expect_value(t, world.spark_count, 6)
	testing.expect_value(t, len(world.burst_queue), 0)
}
