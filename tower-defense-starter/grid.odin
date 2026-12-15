package td_game

import "core:math"

GRID_ROWS     :: 10
GRID_COLS     :: 16
TILE_SIZE     :: f32(48.0)
GRID_ORIGIN_X :: f32(96.0)
GRID_ORIGIN_Y :: f32(84.0)

Tile :: enum u8 {
	Empty,
	Wall,
	Spawn,
	Exit,
}

Coord :: struct {
	x: int,
	y: int,
}

SPAWN_COORD :: Coord{0, 4}
EXIT_COORD  :: Coord{15, 5}

@(rodata)
CARDINAL_DIRS := [4]Coord{
	{1, 0},
	{-1, 0},
	{0, 1},
	{0, -1},
}

in_bounds :: proc(c: Coord) -> bool {
	return c.x >= 0 && c.x < GRID_COLS && c.y >= 0 && c.y < GRID_ROWS
}

init_default_grid :: proc() -> [GRID_ROWS][GRID_COLS]Tile {
	g: [GRID_ROWS][GRID_COLS]Tile
	g[SPAWN_COORD.y][SPAWN_COORD.x] = .Spawn
	g[EXIT_COORD.y][EXIT_COORD.x] = .Exit

	for y in 1 ..= 6 {
		g[y][4] = .Wall
	}
	for y in 3 ..= 8 {
		g[y][10] = .Wall
	}
	return g
}

build_flow_field :: proc(grid: ^[GRID_ROWS][GRID_COLS]Tile, exit: Coord) -> [GRID_ROWS][GRID_COLS]int {
	dist: [GRID_ROWS][GRID_COLS]int
	for y in 0 ..< GRID_ROWS {
		for x in 0 ..< GRID_COLS {
			dist[y][x] = -1
		}
	}
	if !in_bounds(exit) || grid[exit.y][exit.x] == .Wall {
		return dist
	}

	queue: [GRID_ROWS * GRID_COLS]Coord
	head := 0
	tail := 0

	dist[exit.y][exit.x] = 0
	queue[tail] = exit
	tail += 1

	for head < tail {
		cur := queue[head]
		head += 1
		next_d := dist[cur.y][cur.x] + 1

		for d in CARDINAL_DIRS {
			nb := Coord{cur.x + d.x, cur.y + d.y}
			if !in_bounds(nb) {
				continue
			}
			if grid[nb.y][nb.x] == .Wall || dist[nb.y][nb.x] >= 0 {
				continue
			}
			dist[nb.y][nb.x] = next_d
			queue[tail] = nb
			tail += 1
		}
	}
	return dist
}

can_place_tower :: proc(grid: ^[GRID_ROWS][GRID_COLS]Tile, spawn, exit, pos: Coord) -> bool {
	if !in_bounds(pos) || pos == spawn || pos == exit {
		return false
	}
	if grid[pos.y][pos.x] != .Empty {
		return false
	}

	grid[pos.y][pos.x] = .Wall
	defer grid[pos.y][pos.x] = .Empty

	dist := build_flow_field(grid, exit)
	return dist[spawn.y][spawn.x] >= 0
}

next_step_toward_exit :: proc(flow: ^[GRID_ROWS][GRID_COLS]int, pos: Coord) -> (best: Coord, ok: bool) {
	if !in_bounds(pos) {
		return pos, false
	}
	cur_d := flow[pos.y][pos.x]
	if cur_d <= 0 {
		return pos, false
	}
	best = pos
	best_d := cur_d
	for d in CARDINAL_DIRS {
		nb := Coord{pos.x + d.x, pos.y + d.y}
		if !in_bounds(nb) {
			continue
		}
		nd := flow[nb.y][nb.x]
		if nd >= 0 && nd < best_d {
			best_d = nd
			best = nb
			ok = true
		}
	}
	return best, ok
}

tile_center_world :: proc(c: Coord) -> [2]f32 {
	return {
		GRID_ORIGIN_X + (f32(c.x) + 0.5) * TILE_SIZE,
		GRID_ORIGIN_Y + (f32(c.y) + 0.5) * TILE_SIZE,
	}
}

world_to_tile :: proc(world: [2]f32) -> (c: Coord, ok: bool) {
	rx := (world.x - GRID_ORIGIN_X) / TILE_SIZE
	ry := (world.y - GRID_ORIGIN_Y) / TILE_SIZE
	if rx < 0 || ry < 0 {
		return {}, false
	}
	c = Coord{int(math.floor(rx)), int(math.floor(ry))}
	return c, in_bounds(c)
}
