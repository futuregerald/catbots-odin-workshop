package td_game

import "core:mem"
import "core:testing"

Failing_Allocator :: struct {
	fail_after: int,
	calls:      int,
	backing:    mem.Allocator,
}

failing_alloc_proc :: proc(
	allocator_data: rawptr,
	mode: mem.Allocator_Mode,
	size, alignment: int,
	old_memory: rawptr,
	old_size: int,
	loc := #caller_location,
) -> ([]byte, mem.Allocator_Error) {
	fa := (^Failing_Allocator)(allocator_data)
	if mode == .Alloc || mode == .Alloc_Non_Zeroed || mode == .Resize || mode == .Resize_Non_Zeroed {
		fa.calls += 1
		if fa.calls > fa.fail_after {
			return nil, .Out_Of_Memory
		}
	}
	return fa.backing.procedure(fa.backing.data, mode, size, alignment, old_memory, old_size, loc)
}

@(test)
test_table_driven_bfs_and_choke_rejection :: proc(t: ^testing.T) {
	// Build a corridor with a single-tile choke point at (4, 0)
	grid: [GRID_ROWS][GRID_COLS]Tile
	grid[SPAWN_COORD.y][SPAWN_COORD.x] = .Spawn
	grid[EXIT_COORD.y][EXIT_COORD.x] = .Exit
	for y in 1 ..< GRID_ROWS {
		grid[y][4] = .Wall
	}

	flow := build_flow_field(&grid, EXIT_COORD)
	testing.expect(t, flow[SPAWN_COORD.y][SPAWN_COORD.x] > 0, "spawn must reach exit via (4, 0)")

	Case :: struct {
		name:      string,
		wall:      Coord,
		expect_ok: bool,
	}
	cases := []Case{
		{name = "open tile allowed", wall = {2, 2}, expect_ok = true},
		{name = "choke point rejected", wall = {4, 0}, expect_ok = false},
		{name = "spawn tile rejected", wall = SPAWN_COORD, expect_ok = false},
		{name = "exit tile rejected", wall = EXIT_COORD, expect_ok = false},
		{name = "out of bounds rejected", wall = {-1, 0}, expect_ok = false},
	}

	for tc in cases {
		got := can_place_tower(&grid, SPAWN_COORD, EXIT_COORD, tc.wall)
		testing.expectf(t, got == tc.expect_ok, "case %s: got %v, expected %v", tc.name, got, tc.expect_ok)
	}
	testing.expect_value(t, grid[0][4], Tile.Empty)
	testing.expect_value(t, grid[2][2], Tile.Empty)
}

@(test)
test_aseprite_json_tags_forward_and_pingpong :: proc(t: ^testing.T) {
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, context.allocator)
	old := context.allocator
	context.allocator = mem.tracking_allocator(&track)
	defer {
		context.allocator = old
		testing.expect_value(t, len(track.allocation_map), 0)
		testing.expect_value(t, len(track.bad_free_array), 0)
		mem.tracking_allocator_destroy(&track)
	}

	creep, err_c := parse_aseprite_sheet(CREEP_JSON)
	testing.expect(t, err_c == nil, "clockwork_creep.json must parse")
	defer destroy_aseprite_sheet(&creep)
	testing.expect_value(t, len(creep.frames), 10)

	// Forward tag: idle (frames 0..1, 240ms each)
	f0, r0, ok0 := advance_aseprite_tag(creep, "idle", 10)
	testing.expect(t, ok0 && f0 == 0 && r0.x == 1 && r0.y == 1 && r0.w == 32 && r0.h == 32, "idle frame 0 rect")
	f1, r1, ok1 := advance_aseprite_tag(creep, "idle", 260)
	testing.expect(t, ok1 && f1 == 1 && r1.x == 35, "idle frame 1 stride 34")

	// Pingpong tag: walk (frames 2..5 -> sequence [2, 3, 4, 5, 4, 3], 110ms each)
	w0, _, ok_w0 := advance_aseprite_tag(creep, "walk", 0)
	w3, _, ok_w3 := advance_aseprite_tag(creep, "walk", 335)
	w4, _, ok_w4 := advance_aseprite_tag(creep, "walk", 445)
	w5, _, ok_w5 := advance_aseprite_tag(creep, "walk", 555)
	testing.expect(t, ok_w0 && w0 == 2, "walk pingpong start = 2")
	testing.expect(t, ok_w3 && w3 == 5, "walk pingpong peak = 5")
	testing.expect(t, ok_w4 && w4 == 4, "walk pingpong reverse = 4")
	testing.expect(t, ok_w5 && w5 == 3, "walk pingpong reverse = 3")

	towers, err_t := parse_aseprite_sheet(TOWER_JSON)
	testing.expect(t, err_t == nil, "brass_towers.json must parse")
	defer destroy_aseprite_sheet(&towers)
	testing.expect_value(t, len(towers.frames), 9)

	fx, err_fx := parse_aseprite_sheet(FX_JSON)
	testing.expect(t, err_fx == nil, "fx_sparks.json must parse")
	defer destroy_aseprite_sheet(&fx)
	testing.expect_value(t, len(fx.frames), 6)
}

@(test)
test_aba_stale_handle_missile_fizzle_and_splash :: proc(t: ^testing.T) {
	w: TD_World
	init_td_world(&w)

	h_a, ok_a := spawn_creep(&w, 50, 60, 10)
	testing.expect(t, ok_a, "spawn Creep A")
	testing.expect(t, kill_creep(&w, h_a, false), "kill Creep A")

	h_b, ok_b := spawn_creep(&w, 100, 60, 10)
	testing.expect(t, ok_b, "spawn Creep B into recycled slot 0")
	testing.expect_value(t, h_b.idx, h_a.idx)
	testing.expect(t, h_b.gen > h_a.gen, "recycled slot generation must increase")

	// Missile still holds stale handle h_a -> MUST fizzle without hurting Creep B!
	m := Missile{
		active        = true,
		pos           = tile_center_world(SPAWN_COORD),
		target        = h_a,
		damage        = 40,
		splash_radius = 48.0,
		kind          = .Cannon,
	}
	hits, fizzled := detonate_missile(&w, &m)
	testing.expect(t, fizzled && hits == 0, "stale-handle missile must fizzle cleanly")
	creep_b, ok_res := resolve_creep(&w, h_b)
	testing.expect(t, ok_res && creep_b.hp == 100, "Creep B must remain unharmed")

	// Live missile targeting Creep B applies splash damage cleanly
	m_live := Missile{
		active        = true,
		pos           = creep_b.pos,
		target        = h_b,
		damage        = 25,
		splash_radius = 48.0,
		kind          = .Cannon,
	}
	live_hits, live_fizzled := detonate_missile(&w, &m_live)
	testing.expect(t, !live_fizzled && live_hits == 1 && creep_b.hp == 75, "live missile must hit Creep B")
}

@(test)
test_economy_upgrades_and_targeting_modes :: proc(t: ^testing.T) {
	w: TD_World
	init_td_world(&w)
	w.gold = 200

	t_idx, ok_p := place_tower(&w, .Cannon, {2, 4})
	testing.expect(t, ok_p && t_idx >= 0, "valid tower placement must succeed")
	testing.expect_value(t, w.gold, 200 - TOWER_SPECS[.Cannon].cost)

	// Upgrade Tier_Base -> Tier_Mk2 -> Tier_Overclock -> max cap rejects
	testing.expect(t, upgrade_tower(&w, t_idx), "upgrade to Mk2")
	testing.expect_value(t, upgrade_tier_index(w.towers[t_idx].upgrade), 2)
	testing.expect(t, upgrade_tower(&w, t_idx), "upgrade to Overclock")
	testing.expect_value(t, upgrade_tier_index(w.towers[t_idx].upgrade), 3)
	testing.expect(t, !upgrade_tower(&w, t_idx), "cannot upgrade past Overclock")

	// Insufficient funds check
	w.gold = 10
	_, broke_ok := place_tower(&w, .Tesla, {2, 5})
	testing.expect(t, !broke_ok && w.gold == 10, "insufficient funds must reject without debt")

	// Targeting modes: First vs Closest vs Strongest
	h1, _ := spawn_creep(&w, 30, 50, 10)
	h2, _ := spawn_creep(&w, 120, 50, 10)
	c1, _ := resolve_creep(&w, h1)
	c2, _ := resolve_creep(&w, h2)
	c1.pos = {w.towers[t_idx].pos.x + 25, w.towers[t_idx].pos.y}
	c1.dist_to_exit = 9
	c2.pos = {w.towers[t_idx].pos.x + 65, w.towers[t_idx].pos.y}
	c2.dist_to_exit = 4

	w.towers[t_idx].mode = .First
	got_first, ok_f := select_target(&w, w.towers[t_idx])
	testing.expect(t, ok_f && got_first == h2, ".First picks lowest dist_to_exit")

	w.towers[t_idx].mode = .Closest
	got_close, ok_cl := select_target(&w, w.towers[t_idx])
	testing.expect(t, ok_cl && got_close == h1, ".Closest picks nearest creep")

	w.towers[t_idx].mode = .Strongest
	got_strong, ok_s := select_target(&w, w.towers[t_idx])
	testing.expect(t, ok_s && got_strong == h2, ".Strongest picks highest hp creep")
}

@(test)
test_zero_leak_wave_reset_and_oom_fault_injection :: proc(t: ^testing.T) {
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, context.allocator)
	old := context.allocator
	tracked := mem.tracking_allocator(&track)
	context.allocator = tracked
	defer {
		context.allocator = old
		testing.expect_value(t, len(track.allocation_map), 0)
		testing.expect_value(t, len(track.bad_free_array), 0)
		mem.tracking_allocator_destroy(&track)
	}

	// Normal wave reset leaves 0 leaks
	total, err := reset_wave_buffers(12)
	testing.expect(t, err == nil && total > 0, "normal wave reset succeeds")

	// OOM fault injection: fail on the 2nd allocation (after hp_buf succeeds!)
	// Verifies defer delete(hp_buf) fires cleanly on early or_return with 0 leaks.
	fa := Failing_Allocator{fail_after = 1, backing = tracked}
	_, oom_err := reset_wave_buffers(12, mem.Allocator{failing_alloc_proc, &fa})
	testing.expect_value(t, oom_err, mem.Allocator_Error.Out_Of_Memory)
}

@(test)
test_place_tower_rejects_occupied_or_boxing_live_creep :: proc(t: ^testing.T) {
	w: TD_World
	init_td_world(&w)
	w.gold = 400

	h, ok_spawn := spawn_creep(&w, 60, 50, 10)
	testing.expect(t, ok_spawn, "spawn creep")
	c, ok_res := resolve_creep(&w, h)
	testing.expect(t, ok_res, "resolve creep")

	occupied_tile := Coord{2, 4}
	c.tile = occupied_tile
	c.pos = tile_center_world(occupied_tile)

	testing.expect(t, !can_place_tower_in_world(&w, occupied_tile), "occupied tile preview must be invalid")
	_, ok_occ := place_tower(&w, .Cannon, occupied_tile)
	testing.expect(t, !ok_occ, "place_tower must reject tile occupied by live creep")
	testing.expect_value(t, w.grid[occupied_tile.y][occupied_tile.x], Tile.Empty)

	w.grid[0][0] = .Wall
	w.grid[0][2] = .Wall
	w.flow = build_flow_field(&w.grid, EXIT_COORD)
	c.tile = Coord{1, 0}
	c.pos = tile_center_world(c.tile)

	choke_tile := Coord{1, 1}
	testing.expect(t, can_place_tower(&w.grid, SPAWN_COORD, EXIT_COORD, choke_tile), "spawn->exit remains open without creep check")
	testing.expect(t, !can_place_tower_in_world(&w, choke_tile), "sealing alcove around live creep must be invalid")
	_, ok_box := place_tower(&w, .Cannon, choke_tile)
	testing.expect(t, !ok_box, "place_tower must reject boxing in a live creep")
	testing.expect_value(t, w.grid[choke_tile.y][choke_tile.x], Tile.Empty)

	open_tile := Coord{2, 5}
	idx_open, ok_open := place_tower(&w, .Cannon, open_tile)
	testing.expect(t, ok_open && idx_open >= 0, "unrelated open tile must still allow placement")
}
