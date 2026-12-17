package workshop_server

import "core:mem"

@(private = "file")
M13_STARTER :: `package main

build_flow_field :: proc(grid: ^[ROWS][COLS]Tile, exit: Coord) -> [ROWS][COLS]int {
	dist: [ROWS][COLS]int
	for y in 0 ..< ROWS {
		for x in 0 ..< COLS {
			dist[y][x] = -1
		}
	}
	queue: [ROWS * COLS]Coord
	head, tail := 0, 0
	dist[exit.y][exit.x] = 0
	queue[tail] = exit
	tail += 1

	dirs := [4]Coord{{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
	for head < tail {
		cur := queue[head]
		head += 1
		for d in dirs {
			nb := Coord{cur.x + d.x, cur.y + d.y}
			if nb.x < 0 || nb.x >= COLS || nb.y < 0 || nb.y >= ROWS {
				continue
			}
			if grid[nb.y][nb.x] == .Wall || dist[nb.y][nb.x] >= 0 {
				continue
			}
			dist[nb.y][nb.x] = dist[cur.y][cur.x] + 1
			queue[tail] = nb
			tail += 1
		}
	}
	return dist
}

// BUG: This accepts any empty tile without checking if placing a wall seals off the exit!
can_place_tower :: proc(grid: ^[ROWS][COLS]Tile, spawn, exit, pos: Coord) -> bool {
	if pos.x < 0 || pos.x >= COLS || pos.y < 0 || pos.y >= ROWS {
		return false
	}
	if pos == spawn || pos == exit || grid[pos.y][pos.x] != .Empty {
		return false
	}
	_ = build_flow_field(grid, exit)
	return true
}
`

@(private = "file")
M13_SOLUTION :: `package main

build_flow_field :: proc(grid: ^[ROWS][COLS]Tile, exit: Coord) -> [ROWS][COLS]int {
	dist: [ROWS][COLS]int
	for y in 0 ..< ROWS {
		for x in 0 ..< COLS {
			dist[y][x] = -1
		}
	}
	queue: [ROWS * COLS]Coord
	head, tail := 0, 0
	dist[exit.y][exit.x] = 0
	queue[tail] = exit
	tail += 1

	dirs := [4]Coord{{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
	for head < tail {
		cur := queue[head]
		head += 1
		for d in dirs {
			nb := Coord{cur.x + d.x, cur.y + d.y}
			if nb.x < 0 || nb.x >= COLS || nb.y < 0 || nb.y >= ROWS {
				continue
			}
			if grid[nb.y][nb.x] == .Wall || dist[nb.y][nb.x] >= 0 {
				continue
			}
			dist[nb.y][nb.x] = dist[cur.y][cur.x] + 1
			queue[tail] = nb
			tail += 1
		}
	}
	return dist
}

can_place_tower :: proc(grid: ^[ROWS][COLS]Tile, spawn, exit, pos: Coord) -> bool {
	if pos.x < 0 || pos.x >= COLS || pos.y < 0 || pos.y >= ROWS {
		return false
	}
	if pos == spawn || pos == exit || grid[pos.y][pos.x] != .Empty {
		return false
	}
	grid[pos.y][pos.x] = .Wall
	defer grid[pos.y][pos.x] = .Empty

	dist := build_flow_field(grid, exit)
	return dist[spawn.y][spawn.x] >= 0
}
`

@(private = "file")
M13_DARE_TELEPORT :: `package main

build_flow_field :: proc(grid: ^[ROWS][COLS]Tile, exit: Coord) -> [ROWS][COLS]int {
	dist: [ROWS][COLS]int
	for y in 0 ..< ROWS {
		for x in 0 ..< COLS {
			dist[y][x] = -1
		}
	}
	queue: [ROWS * COLS]Coord
	head, tail := 0, 0
	dist[exit.y][exit.x] = 0
	queue[tail] = exit
	tail += 1

	// Diagonal teleport directions bypass normal Manhattan walking cost!
	dirs := [8]Coord{{1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}}
	for head < tail {
		cur := queue[head]
		head += 1
		for d in dirs {
			nb := Coord{cur.x + d.x, cur.y + d.y}
			if nb.x < 0 || nb.x >= COLS || nb.y < 0 || nb.y >= ROWS {
				continue
			}
			if grid[nb.y][nb.x] == .Wall || dist[nb.y][nb.x] >= 0 {
				continue
			}
			dist[nb.y][nb.x] = dist[cur.y][cur.x] + 1
			queue[tail] = nb
			tail += 1
		}
	}
	return dist
}

can_place_tower :: proc(grid: ^[ROWS][COLS]Tile, spawn, exit, pos: Coord) -> bool {
	if pos.x < 0 || pos.x >= COLS || pos.y < 0 || pos.y >= ROWS {
		return false
	}
	if pos == spawn || pos == exit || grid[pos.y][pos.x] != .Empty {
		return false
	}
	grid[pos.y][pos.x] = .Wall
	defer grid[pos.y][pos.x] = .Empty
	dist := build_flow_field(grid, exit)
	return dist[spawn.y][spawn.x] >= 0
}
`

@(private = "file")
M14_STARTER :: `package main

import rl "vendor:raylib"

FRAME_MS     :: 110
CANNON_RANGE :: f32(140.0)

TOWER_SPECS := [Tower_Kind]Tower_Spec{
	.Cannon = {range = CANNON_RANGE, damage = 28},
	.Tesla  = {range = 125.0, damage = 16},
	.Frost  = {range = 120.0, damage = 10},
}

configure_pixel_texture :: proc(tex: rl.Texture2D) {
	rl.SetTextureFilter(tex, .POINT)
}

advance_aseprite_tag :: proc(sheet: Aseprite_Sheet, tag_name: string, elapsed_ms: int) -> (frame_idx: int, rect: Aseprite_Rect) {
	for tag in sheet.meta.frame_tags {
		if tag.name != tag_name {
			continue
		}
		seq: [16]int
		n := 0
		for i in tag.from ..= tag.to {
			seq[n] = i
			n += 1
		}
		if tag.direction == "pingpong" && tag.to - tag.from >= 2 {
			for i := tag.to - 1; i > tag.from; i -= 1 {
				seq[n] = i
				n += 1
			}
		}
		step_ms := max(FRAME_MS, 1)
		slot := (elapsed_ms / step_ms) % n
		idx := seq[slot]
		return idx, sheet.frames[idx].frame
	}
	return 0, sheet.frames[0].frame
}

// BUG: Ignores tower range and only checks .Closest — handle .First, .Closest, and .Strongest!
select_target :: proc(tower_pos: [2]f32, kind: Tower_Kind, mode: Target_Mode, creeps: []Creep_View) -> (idx: int, found: bool) {
	_ = kind
	_ = mode
	best_idx := -1
	best_dist_sq := f32(1e30)
	for c, i in creeps {
		dx := c.pos.x - tower_pos.x
		dy := c.pos.y - tower_pos.y
		d_sq := dx * dx + dy * dy
		if d_sq < best_dist_sq {
			best_dist_sq = d_sq
			best_idx = i
		}
	}
	return best_idx, best_idx >= 0
}
`

@(private = "file")
M14_SOLUTION :: `package main

import rl "vendor:raylib"

FRAME_MS     :: 110
CANNON_RANGE :: f32(140.0)

TOWER_SPECS := [Tower_Kind]Tower_Spec{
	.Cannon = {range = CANNON_RANGE, damage = 28},
	.Tesla  = {range = 125.0, damage = 16},
	.Frost  = {range = 120.0, damage = 10},
}

configure_pixel_texture :: proc(tex: rl.Texture2D) {
	rl.SetTextureFilter(tex, .POINT)
}

advance_aseprite_tag :: proc(sheet: Aseprite_Sheet, tag_name: string, elapsed_ms: int) -> (frame_idx: int, rect: Aseprite_Rect) {
	for tag in sheet.meta.frame_tags {
		if tag.name != tag_name {
			continue
		}
		seq: [16]int
		n := 0
		for i in tag.from ..= tag.to {
			seq[n] = i
			n += 1
		}
		if tag.direction == "pingpong" && tag.to - tag.from >= 2 {
			for i := tag.to - 1; i > tag.from; i -= 1 {
				seq[n] = i
				n += 1
			}
		}
		step_ms := max(FRAME_MS, 1)
		slot := (elapsed_ms / step_ms) % n
		idx := seq[slot]
		return idx, sheet.frames[idx].frame
	}
	return 0, sheet.frames[0].frame
}

select_target :: proc(tower_pos: [2]f32, kind: Tower_Kind, mode: Target_Mode, creeps: []Creep_View) -> (idx: int, found: bool) {
	spec := TOWER_SPECS[kind]
	max_sq := spec.range * spec.range
	best_idx := -1
	best_dist_sq := f32(1e30)
	best_exit := max(int)
	best_hp := i32(-1)

	for c, i in creeps {
		dx := c.pos.x - tower_pos.x
		dy := c.pos.y - tower_pos.y
		d_sq := dx * dx + dy * dy
		if d_sq > max_sq {
			continue
		}
		take := false
		switch mode {
		case .First:
			take = c.dist_to_exit < best_exit
		case .Closest:
			take = d_sq < best_dist_sq
		case .Strongest:
			take = c.hp > best_hp
		}
		if take {
			best_idx = i
			best_dist_sq = d_sq
			best_exit = c.dist_to_exit
			best_hp = c.hp
		}
	}
	return best_idx, best_idx >= 0
}
`

@(private = "file")
M14_DARE_HYPER :: `package main

import rl "vendor:raylib"

FRAME_MS     :: 2
CANNON_RANGE :: f32(140.0)

TOWER_SPECS := [Tower_Kind]Tower_Spec{
	.Cannon = {range = CANNON_RANGE, damage = 28},
	.Tesla  = {range = 125.0, damage = 16},
	.Frost  = {range = 120.0, damage = 10},
}

configure_pixel_texture :: proc(tex: rl.Texture2D) {
	rl.SetTextureFilter(tex, .POINT)
}

advance_aseprite_tag :: proc(sheet: Aseprite_Sheet, tag_name: string, elapsed_ms: int) -> (frame_idx: int, rect: Aseprite_Rect) {
	for tag in sheet.meta.frame_tags {
		if tag.name != tag_name {
			continue
		}
		step_ms := max(FRAME_MS, 1)
		idx := tag.from + (elapsed_ms / step_ms) % (tag.to - tag.from + 1)
		return idx, sheet.frames[idx].frame
	}
	return 0, sheet.frames[0].frame
}

select_target :: proc(tower_pos: [2]f32, kind: Tower_Kind, mode: Target_Mode, creeps: []Creep_View) -> (idx: int, found: bool) {
	_ = tower_pos
	_ = kind
	_ = mode
	if len(creeps) == 0 {
		return -1, false
	}
	return 0, true
}
`

@(private = "file")
M14_DARE_SNIPER :: `package main

import rl "vendor:raylib"

FRAME_MS     :: 110
CANNON_RANGE :: f32(9999.0)

TOWER_SPECS := [Tower_Kind]Tower_Spec{
	.Cannon = {range = CANNON_RANGE, damage = 28},
	.Tesla  = {range = 125.0, damage = 16},
	.Frost  = {range = 120.0, damage = 10},
}

configure_pixel_texture :: proc(tex: rl.Texture2D) {
	rl.SetTextureFilter(tex, .POINT)
}

advance_aseprite_tag :: proc(sheet: Aseprite_Sheet, tag_name: string, elapsed_ms: int) -> (frame_idx: int, rect: Aseprite_Rect) {
	for tag in sheet.meta.frame_tags {
		if tag.name != tag_name {
			continue
		}
		seq: [16]int
		n := 0
		for i in tag.from ..= tag.to {
			seq[n] = i
			n += 1
		}
		if tag.direction == "pingpong" && tag.to - tag.from >= 2 {
			for i := tag.to - 1; i > tag.from; i -= 1 {
				seq[n] = i
				n += 1
			}
		}
		idx := seq[(elapsed_ms / FRAME_MS) % n]
		return idx, sheet.frames[idx].frame
	}
	return 0, sheet.frames[0].frame
}

select_target :: proc(tower_pos: [2]f32, kind: Tower_Kind, mode: Target_Mode, creeps: []Creep_View) -> (idx: int, found: bool) {
	spec := TOWER_SPECS[kind]
	max_sq := spec.range * spec.range
	best_idx := -1
	best_dist_sq := f32(1e30)
	best_exit := max(int)
	best_hp := i32(-1)
	for c, i in creeps {
		dx := c.pos.x - tower_pos.x
		dy := c.pos.y - tower_pos.y
		d_sq := dx * dx + dy * dy
		if d_sq > max_sq {
			continue
		}
		take := false
		switch mode {
		case .First:
			take = c.dist_to_exit < best_exit
		case .Closest:
			take = d_sq < best_dist_sq
		case .Strongest:
			take = c.hp > best_hp
		}
		if take {
			best_idx = i
			best_dist_sq = d_sq
			best_exit = c.dist_to_exit
			best_hp = c.hp
		}
	}
	return best_idx, best_idx >= 0
}
`

@(private = "file")
M14_SOURCE_DIVE_EXCERPT :: `// vendor/raylib/raylib.odin
TextureFilter :: enum c.int {
    POINT           = 0, // No filter, just pixel approximation
    BILINEAR        = 1, // Linear filtering
    TRILINEAR       = 2, // Trilinear filtering (linear with mipmaps)
}

LoadImageFromMemory  :: proc(fileType: cstring, fileData: rawptr, dataSize: c.int) -> Image ---
LoadTextureFromImage :: proc(image: Image) -> Texture2D ---
SetTextureFilter     :: proc(texture: Texture2D, filter: TextureFilter) ---`

@(private = "file")
M15_STARTER :: `package main

SPLASH_RADIUS :: f32(48.0)

// BUG 1: Checks alive without comparing slot.gen == h.gen -> ABA missile hijack!
resolve_creep :: proc(w: ^TD_World, h: Creep_Handle) -> (^Creep, bool) {
	if int(h.idx) >= MAX_CREEPS {
		return nil, false
	}
	slot := &w.creeps[h.idx]
	if !slot.alive {
		return nil, false
	}
	return slot, true
}

// BUG 2: Only hits the single primary creep instead of splash AoE within SPLASH_RADIUS!
detonate_missile :: proc(w: ^TD_World, m: ^Missile) -> (hits: int, fizzled: bool) {
	m.active = false
	target, ok := resolve_creep(w, m.target)
	if !ok {
		return 0, true
	}
	target.hp -= m.damage
	if w.spark_count < MAX_SPARKS {
		w.sparks[w.spark_count] = Hit_Spark{pos = target.pos, life = 0.25, active = true}
		w.spark_count += 1
	}
	return 1, false
}
`

@(private = "file")
M15_SOLUTION :: `package main

SPLASH_RADIUS :: f32(48.0)

resolve_creep :: proc(w: ^TD_World, h: Creep_Handle) -> (^Creep, bool) {
	if int(h.idx) >= MAX_CREEPS || h.gen == 0 {
		return nil, false
	}
	slot := &w.creeps[h.idx]
	if !slot.alive || slot.gen != h.gen {
		return nil, false
	}
	return slot, true
}

detonate_missile :: proc(w: ^TD_World, m: ^Missile) -> (hits: int, fizzled: bool) {
	m.active = false
	target, ok := resolve_creep(w, m.target)
	if !ok {
		return 0, true
	}
	impact := target.pos
	r_sq := SPLASH_RADIUS * SPLASH_RADIUS
	for i in 0 ..< MAX_CREEPS {
		c := &w.creeps[i]
		if !c.alive {
			continue
		}
		dx := c.pos.x - impact.x
		dy := c.pos.y - impact.y
		if dx * dx + dy * dy <= r_sq {
			c.hp -= m.damage
			hits += 1
		}
	}
	for _ in 0 ..< 6 {
		if w.spark_count < MAX_SPARKS {
			w.sparks[w.spark_count] = Hit_Spark{pos = impact, life = 0.25, active = true}
			w.spark_count += 1
		}
	}
	return hits, false
}
`

@(private = "file")
M15_DARE_NUKE :: `package main

SPLASH_RADIUS :: f32(280.0)

resolve_creep :: proc(w: ^TD_World, h: Creep_Handle) -> (^Creep, bool) {
	if int(h.idx) >= MAX_CREEPS || h.gen == 0 {
		return nil, false
	}
	slot := &w.creeps[h.idx]
	if !slot.alive || slot.gen != h.gen {
		return nil, false
	}
	return slot, true
}

detonate_missile :: proc(w: ^TD_World, m: ^Missile) -> (hits: int, fizzled: bool) {
	m.active = false
	target, ok := resolve_creep(w, m.target)
	if !ok {
		return 0, true
	}
	impact := target.pos
	r_sq := SPLASH_RADIUS * SPLASH_RADIUS
	for i in 0 ..< MAX_CREEPS {
		c := &w.creeps[i]
		if !c.alive {
			continue
		}
		dx := c.pos.x - impact.x
		dy := c.pos.y - impact.y
		if dx * dx + dy * dy <= r_sq {
			c.hp -= m.damage
			hits += 1
		}
	}
	for _ in 0 ..< 12 {
		if w.spark_count < MAX_SPARKS {
			w.sparks[w.spark_count] = Hit_Spark{pos = impact, life = 0.35, active = true}
			w.spark_count += 1
		}
	}
	return hits, false
}
`

@(private = "file")
M16_STARTER :: `package main

import rl "vendor:raylib"

START_GOLD  :: 120
TOWER_COST  :: 40
WAVE_SPEED  :: f32(1.0)
TOWER_RANGE :: f32(140.0)

snap_to_tile :: proc(mouse_screen: rl.Vector2, cam: rl.Camera2D) -> Coord {
	world := rl.GetScreenToWorld2D(mouse_screen, cam)
	return Coord{int(world.x / TILE_SIZE), int(world.y / TILE_SIZE)}
}

// BUG 1: Missing cost <= 0 || gold^ < cost guard allows debt and negative-cost exploits!
buy_tower :: proc(gold: ^int, cost: int) -> bool {
	gold^ -= cost
	return true
}

upgrade_tower :: proc(u: ^Tower_Upgrade, gold: ^int) -> bool {
	switch _ in u^ {
	case Tier_Base:
		if !buy_tower(gold, 45) { return false }
		u^ = Tier_Mk2{bonus_dmg = 12}
		return true
	case Tier_Mk2:
		if !buy_tower(gold, 75) { return false }
		u^ = Tier_Overclock{bonus_dmg = 24, fire_mult = 1.45}
		return true
	case Tier_Overclock:
		return false
	}
	return false
}

// BUG 2: Does not clamp speed_mult into [0.5, 4.0]!
step_wave_dt :: proc(raw_dt: f32, speed_mult: f32) -> f32 {
	dt := min(raw_dt, 0.05)
	return dt * speed_mult
}
`

@(private = "file")
M16_SOLUTION :: `package main

import rl "vendor:raylib"

START_GOLD  :: 120
TOWER_COST  :: 40
WAVE_SPEED  :: f32(1.0)
TOWER_RANGE :: f32(140.0)

snap_to_tile :: proc(mouse_screen: rl.Vector2, cam: rl.Camera2D) -> Coord {
	world := rl.GetScreenToWorld2D(mouse_screen, cam)
	return Coord{int(world.x / TILE_SIZE), int(world.y / TILE_SIZE)}
}

buy_tower :: proc(gold: ^int, cost: int) -> bool {
	if cost <= 0 || gold^ < cost {
		return false
	}
	gold^ -= cost
	return true
}

upgrade_tower :: proc(u: ^Tower_Upgrade, gold: ^int) -> bool {
	switch _ in u^ {
	case Tier_Base:
		if !buy_tower(gold, 45) { return false }
		u^ = Tier_Mk2{bonus_dmg = 12}
		return true
	case Tier_Mk2:
		if !buy_tower(gold, 75) { return false }
		u^ = Tier_Overclock{bonus_dmg = 24, fire_mult = 1.45}
		return true
	case Tier_Overclock:
		return false
	}
	return false
}

step_wave_dt :: proc(raw_dt: f32, speed_mult: f32) -> f32 {
	dt := min(raw_dt, 0.05)
	return dt * clamp(speed_mult, 0.5, 4.0)
}
`

@(private = "file")
M16_DARE_NEG_GOLD :: `package main

import rl "vendor:raylib"

START_GOLD  :: 120
TOWER_COST  :: -500
WAVE_SPEED  :: f32(1.0)
TOWER_RANGE :: f32(140.0)

snap_to_tile :: proc(mouse_screen: rl.Vector2, cam: rl.Camera2D) -> Coord {
	world := rl.GetScreenToWorld2D(mouse_screen, cam)
	return Coord{int(world.x / TILE_SIZE), int(world.y / TILE_SIZE)}
}

buy_tower :: proc(gold: ^int, cost: int) -> bool {
	gold^ -= cost
	return true
}

upgrade_tower :: proc(u: ^Tower_Upgrade, gold: ^int) -> bool {
	switch _ in u^ {
	case Tier_Base:
		u^ = Tier_Mk2{bonus_dmg = 12}
		return true
	case Tier_Mk2:
		u^ = Tier_Overclock{bonus_dmg = 24, fire_mult = 1.45}
		return true
	case Tier_Overclock:
		return false
	}
	return false
}

step_wave_dt :: proc(raw_dt: f32, speed_mult: f32) -> f32 {
	return min(raw_dt, 0.05) * clamp(speed_mult, 0.5, 4.0)
}
`

@(private = "file")
M16_DARE_LUDICROUS :: `package main

import rl "vendor:raylib"

START_GOLD  :: 120
TOWER_COST  :: 40
WAVE_SPEED  :: f32(10.0)
TOWER_RANGE :: f32(140.0)

snap_to_tile :: proc(mouse_screen: rl.Vector2, cam: rl.Camera2D) -> Coord {
	world := rl.GetScreenToWorld2D(mouse_screen, cam)
	return Coord{int(world.x / TILE_SIZE), int(world.y / TILE_SIZE)}
}

buy_tower :: proc(gold: ^int, cost: int) -> bool {
	if cost <= 0 || gold^ < cost {
		return false
	}
	gold^ -= cost
	return true
}

upgrade_tower :: proc(u: ^Tower_Upgrade, gold: ^int) -> bool {
	switch _ in u^ {
	case Tier_Base:
		if !buy_tower(gold, 45) { return false }
		u^ = Tier_Mk2{bonus_dmg = 12}
		return true
	case Tier_Mk2:
		if !buy_tower(gold, 75) { return false }
		u^ = Tier_Overclock{bonus_dmg = 24, fire_mult = 1.45}
		return true
	case Tier_Overclock:
		return false
	}
	return false
}

step_wave_dt :: proc(raw_dt: f32, speed_mult: f32) -> f32 {
	return min(raw_dt, 0.05) * speed_mult
}
`

@(private = "file")
M17_STARTER :: `package main

import "core:mem"

run_bfs_table_tests :: proc() -> int {
	Case :: struct {
		name:      string,
		wall_x:    int,
		expect_ok: bool,
	}
	cases := []Case{
		{name = "open lane", wall_x = 2, expect_ok = true},
		{name = "choke wall", wall_x = 5, expect_ok = false},
	}
	passed := 0
	for tc in cases {
		got := (tc.wall_x != 5)
		if got == tc.expect_ok {
			passed += 1
		}
	}
	return passed
}

// BUG: Missing defer delete(...) and ignores OOM Allocator_Error on scratch!
run_wave_reset :: proc(wave_size: int, alloc := context.allocator) -> (total_hp: int, err: mem.Allocator_Error) {
	hp_buf, err1 := make([]int, wave_size, alloc)
	if err1 != nil {
		return 0, err1
	}
	scratch, _ := make([]int, wave_size, alloc)
	for i in 0 ..< len(hp_buf) {
		hp_buf[i] = 50 + i * 10
		if i < len(scratch) {
			scratch[i] = i
		}
		total_hp += hp_buf[i]
	}
	return total_hp, nil
}
`

@(private = "file")
M17_SOLUTION :: `package main

import "core:mem"

run_bfs_table_tests :: proc() -> int {
	Case :: struct {
		name:      string,
		wall_x:    int,
		expect_ok: bool,
	}
	cases := []Case{
		{name = "open lane", wall_x = 2, expect_ok = true},
		{name = "choke wall", wall_x = 5, expect_ok = false},
	}
	passed := 0
	for tc in cases {
		got := (tc.wall_x != 5)
		if got == tc.expect_ok {
			passed += 1
		}
	}
	return passed
}

run_wave_reset :: proc(wave_size: int, alloc := context.allocator) -> (total_hp: int, err: mem.Allocator_Error) {
	hp_buf := make([]int, wave_size, alloc) or_return
	defer delete(hp_buf, alloc)

	scratch := make([]int, wave_size, alloc) or_return
	defer delete(scratch, alloc)

	for i in 0 ..< wave_size {
		hp_buf[i] = 50 + i * 10
		scratch[i] = i
		total_hp += hp_buf[i]
	}
	return total_hp, nil
}
`

@(private = "file")
M17_DARE_OOM_IGNORE :: `package main

import "core:mem"

run_bfs_table_tests :: proc() -> int {
	return 2
}

run_wave_reset :: proc(wave_size: int, alloc := context.allocator) -> (total_hp: int, err: mem.Allocator_Error) {
	hp_buf := make([]int, wave_size, alloc) or_return
	defer delete(hp_buf, alloc)

	// Silently swallows .Out_Of_Memory instead of propagating err!
	scratch, _ := make([]int, wave_size, alloc)
	defer delete(scratch, alloc)

	for i in 0 ..< wave_size {
		hp_buf[i] = 50 + i * 10
		total_hp += hp_buf[i]
	}
	return total_hp, nil
}
`

@(private = "file")
M17_SOURCE_DIVE_EXCERPT :: `// Custom fault-injection allocator in Odin (core:mem)
Failing_Allocator :: struct {
    fail_after: int,
    calls:      int,
    backing:    mem.Allocator,
}
// Swap context.allocator temporarily to test OOM recovery with 0 leaks,
// and run odin test tower-defense-starter -debug -sanitize:address!`

MISSIONS_ACT3_TD := [5]Mission_Spec{
	{
		id            = "m13-pathfinding",
		number        = 13,
		act           = 3,
		title         = "Flow-Field Pathfinding AI",
		subtitle      = "2D `[ROWS][COLS]Tile` grid, fixed-cap BFS queue & choke-point validation",
		badge         = "ACT III · M13",
		file_name     = "pathfinding.odin",
		minutes       = 14,
		harness_mode  = .Tracking_Harness,
		toy_kind      = "td_flow_grid",
		uses_mock_rl  = false,
		can_launch_rl = false,
		launch_kind   = "tower_defense",
		goal_summary     = "A tower on the choke tile seals off the exit — in 2 Edit & Run, temporarily set `grid[pos.y][pos.x] = .Wall`, `defer` restoring `.Empty`, and return `dist[spawn.y][spawn.x] >= 0`, then RUN.",
		stage_hint       = "Choke wall seals the exit — test placing .Wall with defer restore + check dist[spawn.y][spawn.x] >= 0!",
		provided_types   = HARNESS_M13_STATE,
		raw_harness_main = HARNESS_M13_MAIN,
		harness_note     = "Sibling bench_state.odin defines `ROWS`, `COLS`, `Tile :: enum u8`, and `Coord :: struct`; sibling bench_main.odin builds a walled grid and calls `build_flow_field` & `can_place_tower` — press T to inspect both.",
		starter_code     = M13_STARTER,
		solution_code    = M13_SOLUTION,
		lines            = {
			{3, `build_flow_field :: proc(grid: ^[ROWS][COLS]Tile, exit: Coord) -> [ROWS][COLS]int {`, "flow_grid", "Takes a pointer to a 2D fixed-size grid (`^[ROWS][COLS]Tile` — see `ROWS`, `COLS`, `Tile`, `Coord` in `bench_state.odin`, press `T`) and runs reverse BFS from `exit` so every tile stores its step distance to the Brass Bastion gate.", "Reverse BFS computes paths for 100 creeps at once in O(ROWS*COLS) instead of running A* per creep!"},
			{10, `	queue: [ROWS * COLS]Coord`, "bfs_queue", "Stack-allocated fixed-capacity ring queue — zero heap allocations, zero leaks, and deterministic O(1) enqueue/dequeue!", "Fixed-size arrays on the stack are ideal when the maximum queue size is bounded by grid tiles."},
			{11, `	head, tail := 0, 0`, "bfs_queue", "Multi-variable `:=` declares and initializes `head` and `tail` together on one line (`int` inferred for both).", "Concise tuple-style declarations keep paired loop cursors tidy."},
			{23, `				continue`, "flow_grid", "`continue` immediately skips the rest of this loop body and advances to the next neighbor direction — keeping grid bounds and wall guards flat instead of deeply nested.", "Early `continue` guards keep pathfinding loops easy to read."},
			{37, `can_place_tower :: proc(grid: ^[ROWS][COLS]Tile, spawn, exit, pos: Coord) -> bool {`, "choke_gate", "Speculatively tests whether placing a tower at `pos` still leaves a valid route from `spawn` to `exit`.", "Always restore the mutated tile before returning so checking placement never corrupts the map."},
			{44, `	_ = build_flow_field(grid, exit)`, "choke_gate", "Bug alert! We never placed `.Wall` at `pos` before running BFS, so the choke tile illegally passes! Set `grid[pos.y][pos.x] = .Wall`, `defer grid[pos.y][pos.x] = .Empty`, and return `dist[spawn.y][spawn.x] >= 0`.", "Pairing speculative mutation with `defer` guarantees rollback on every return path."},
		},
		dares            = {
			{id = "path_blocked", label = "Dare: Wall Off the Exit", code = M13_STARTER, hint = "Watch clockwork creeps march into the brass wall with cartoon `?` bubbles!"},
			{id = "turbo_path", label = "Dare: Zero-Cost Diagonal Teleport", code = M13_DARE_TELEPORT, hint = "Allow diagonal jumps so creeps zip across brass tiles in lightning trails!"},
		},
		beat             = Level_Beat{
			id                  = "m13-pathfinding",
			kind                = "teach",
			intended_difficulty = 3,
			rules               = {"K13"},
			new_concepts        = {"reverse BFS flow-field", "speculative defer rollback"},
			goal                = "Compute exact BFS flow distances and reject any tower placement that seals off spawn from exit.",
			minutes             = 14,
		},
	},
	{
		id               = "m14-aseprite-towers",
		number           = 14,
		act              = 3,
		title            = "Aseprite Sheets & Targeting AI",
		subtitle         = "Aseprite JSON `frameTags`, `.POINT` filter, `[Tower_Kind]Tower_Spec` & `.First`/`.Closest`/`.Strongest`",
		badge            = "ACT III · M14",
		file_name        = "towers.odin",
		minutes          = 15,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "td_aseprite_towers",
		uses_mock_rl     = true,
		can_launch_rl    = false,
		launch_kind      = "tower_defense",
		goal_summary     = "`select_target` ignores range and `.First`/`.Strongest` — in 2 Edit & Run, skip creeps beyond `TOWER_SPECS[kind].range` and `switch mode` across `.First`, `.Closest`, and `.Strongest`, then RUN.",
		stage_hint       = "Turret ignores range & target modes — filter by TOWER_SPECS[kind].range and switch mode!",
		provided_types   = HARNESS_M14_STATE,
		raw_harness_main = HARNESS_M14_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Tower_Kind`, `Target_Mode`, `Tower_Spec`, `Creep_View`, and `Aseprite_Sheet`; sibling bench_main.odin unmarshals Aseprite JSON and tests all 3 targeting modes — press T to inspect both.",
		starter_code     = M14_STARTER,
		solution_code    = M14_SOLUTION,
		lines            = {
			{8, `TOWER_SPECS := [Tower_Kind]Tower_Spec{`, "tower_table", "An enumerated array indexed directly by `Tower_Kind` (`.Cannon`, `.Tesla`, `.Frost` from `bench_state.odin`, press `T`) — zero hash-map overhead and compile-time exhaustive!", "Odin's `[Enum]T` tables make game balance specs clean and impossible to index out of bounds."},
			{15, `	rl.SetTextureFilter(tex, .POINT)`, "pixel_filter", "Sets nearest-neighbor `.POINT` texture filtering so 32×32 Aseprite pixel art scales razor-sharp with zero blurry edges.", "Always pair pixel-art sprite sheets with `.POINT` filtering in Raylib."},
			{18, `advance_aseprite_tag :: proc(sheet: Aseprite_Sheet, tag_name: string, elapsed_ms: int) -> (frame_idx: int, rect: Aseprite_Rect) {`, "aseprite_strip", "Walks real Aseprite JSON `frameTags` (`Aseprite_Sheet` in `bench_state.odin`, press `T`), building the frame sequence for both `forward` and `pingpong` animations.", "Same parser runs live inside `tower-defense-starter/aseprite.odin`!"},
			{44, `select_target :: proc(tower_pos: [2]f32, kind: Tower_Kind, mode: Target_Mode, creeps: []Creep_View) -> (idx: int, found: bool) {`, "target_radar", "Bug alert! Check `Creep_View` in **Harness (`T`)** (`pos: [2]f32`, `hp: i32`, `dist_to_exit: int`). Filter `d_sq <= spec.range * spec.range`, initialize `best_exit := max(int)` and `best_hp := i32(-1)`, and `switch mode` across `.First`, `.Closest`, `.Strongest`!", "`max(int)` is a built-in type query returning the largest possible `int` value — ideal for minimum-search sentinels."},
			{49, `	for c, i in creeps {`, "target_radar", "Two-variable `for c, i in creeps` binds **value first, index second** (`c` is the `Creep_View`, `i` is its `int` slice index).", "Remember Odin's `val, idx` order — opposite of Go's `for i, c := range creeps`."},
		},
		dares            = {
			{id = "hyper_anim", label = "Dare: Set Frame Duration = 2ms", code = M14_DARE_HYPER, hint = "Watch the turret spin into a comic golden afterimage blur!"},
			{id = "sniper_globe", label = "Dare: Range = 9999px", code = M14_DARE_SNIPER, hint = "Extend a comical brass telescope across the entire workshop bench!"},
		},
		source_dive      = Source_Dive{
			title   = "Real Odin `vendor/raylib/raylib.odin` Pixel-Art Loaders",
			path    = "vendor/raylib/raylib.odin",
			excerpt = M14_SOURCE_DIVE_EXCERPT,
			note    = "Combine `#load(\"assets/*.png\")` with `LoadImageFromMemory`, `LoadTextureFromImage`, and `SetTextureFilter(tex, .POINT)` to embed crisp pixel art right inside your binary.",
		},
		beat             = Level_Beat{
			id                  = "m14-aseprite-towers",
			kind                = "practise",
			intended_difficulty = 3,
			rules               = {"K13", "K14"},
			new_concepts        = {"Aseprite JSON frameTags", "SetTextureFilter(.POINT)"},
			goal                = "Parse Aseprite pingpong tags, enforce tower range via [Tower_Kind]Tower_Spec, and implement .First/.Closest/.Strongest AI.",
			minutes             = 15,
		},
	},
	{
		id               = "m15-projectiles-handles",
		number           = 15,
		act              = 3,
		title            = "Missiles, Splash AoE & Slot Churn",
		subtitle         = "`{idx, gen}` homing targets under wave churn + splash radius + `#soa` sparks",
		badge            = "ACT III · M15",
		file_name        = "projectiles.odin",
		minutes          = 14,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "td_projectiles",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		launch_kind      = "tower_defense",
		goal_summary     = "A stale missile hijacks a newborn creep and misses nearby splash targets — in 2 Edit & Run, add `|| slot.gen != h.gen` in `resolve_creep` and loop over creeps within `SPLASH_RADIUS` in `detonate_missile`, then RUN.",
		stage_hint       = "Stale missile hijacks slot 0 & splash hits 1 — check slot.gen != h.gen + AoE SPLASH_RADIUS!",
		provided_types   = HARNESS_M15_STATE,
		raw_harness_main = HARNESS_M15_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Creep_Handle`, `Creep`, `Missile`, `Hit_Spark`, and `TD_World`; sibling bench_main.odin recycles slot 0 with a bumped `gen` and fires both stale and live missiles — press T to inspect both.",
		starter_code     = M15_STARTER,
		solution_code    = M15_SOLUTION,
		lines            = {
			{3, `SPLASH_RADIUS :: f32(48.0)`, "splash_ring", "Compile-time AoE blast radius in pixels. Try cranking it to `280.0` in the Dare to shake the whole brass workbench!", "Squared-distance comparisons (`dx*dx + dy*dy <= r*r`) avoid slow `sqrt` calls inside tight loops."},
			{6, `resolve_creep :: proc(w: ^TD_World, h: Creep_Handle) -> (^Creep, bool) {`, "slot_strip", "Uses an **unnamed multi-return** `(^Creep, bool)` (parentheses are required whenever returning 2+ values, even without names). Inspect `TD_World`, `Creep_Handle`, and `Creep` in **Harness (`T`)**!", "Unnamed `(^Creep, bool)` is idiomatic when the return types speak for themselves."},
			{11, `	if !slot.alive {`, "slot_strip", "Bug #1 (ABA hijack)! When Creep A dies and Creep B reuses slot 0 (`gen = 2`), checking only `alive` lets A's old missile hit B! Add `|| slot.gen != h.gen`.", "Generational handles guarantee mid-flight homing missiles fizzle cleanly when their target dies."},
			{18, `detonate_missile :: proc(w: ^TD_World, m: ^Missile) -> (hits: int, fizzled: bool) {`, "splash_ring", "Bug #2: Only damages `target` directly! Loop through `w.creeps` and damage every alive creep within `SPLASH_RADIUS * SPLASH_RADIUS`, counting `hits`.", "Combining `{idx, gen}` lookup with AoE iteration keeps combat deterministic and pointer-safe."},
			{26, `		w.sparks[w.spark_count] = Hit_Spark{pos = target.pos, life = 0.25, active = true}`, "soa_sparks", "Writes particle bursts into `#soa[MAX_SPARKS]Hit_Spark` (Structure of Arrays) for cache-friendly rendering.", "Emit multiple `#soa` sparks per detonation so impacts pop visually on the diorama."},
		},
		dares            = {
			{id = "aba_missile_hijack", label = "Dare: Drop `gen` Check — ABA Hijack", code = M15_STARTER, hint = "Watch a stale missile swerve mid-air into an innocent newborn creep!"},
			{id = "nuke_bench", label = "Dare: Splash Radius = 280px", code = M15_DARE_NUKE, hint = "Shake the brass workbench and blast every creep on screen at once!"},
		},
		beat             = Level_Beat{
			id                  = "m15-projectiles-handles",
			kind                = "twist",
			intended_difficulty = 4,
			rules               = {"K12", "K15"},
			new_concepts        = {"generational missile fizzle", "AoE splash + #soa sparks"},
			goal                = "Reject stale recycled creep handles in resolve_creep and apply splash AoE damage within SPLASH_RADIUS.",
			minutes             = 14,
		},
	},
	{
		id               = "m16-economy-upgrades",
		number           = 16,
		act              = 3,
		title            = "Economy, Upgrades & Launch TD",
		subtitle         = "`GetScreenToWorld2D` tile snap, `union #no_nil` upgrades, gold guard & 1-click desktop TD",
		badge            = "ACT III · M16",
		file_name        = "economy.odin",
		minutes          = 14,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "td_economy",
		uses_mock_rl     = true,
		can_launch_rl    = true,
		launch_kind      = "tower_defense",
		goal_summary     = "Towers can be bought into negative gold and speed is unclamped — in 2 Edit & Run, guard `cost <= 0 || gold^ < cost` in `buy_tower` and `clamp(speed_mult, 0.5, 4.0)` in `step_wave_dt`, then RUN.",
		stage_hint       = "Debt & unclamped speed! Guard cost <= 0 || gold^ < cost and clamp speed_mult to [0.5, 4.0]!",
		provided_types   = HARNESS_M16_STATE,
		raw_harness_main = HARNESS_M16_MAIN,
		harness_note     = "Sibling bench_state.odin declares `TILE_SIZE`, `Coord`, and `Tower_Upgrade :: union #no_nil`; sibling bench_main.odin tests tile snapping, negative/debt buys, upgrades, and speed clamping — press T to inspect both.",
		starter_code     = M16_STARTER,
		solution_code    = M16_SOLUTION,
		lines            = {
			{5, `START_GOLD  :: 120`, "coin_purse", "Starting gold tuned right here (`WAVE_SPEED` and `TOWER_RANGE` below too) feeds directly into the 1-click **Launch Tower Defense** desktop button!", "The server injects only validated clamped numeric constants into `workshop_tuning.odin`."},
			{10, `snap_to_tile :: proc(mouse_screen: rl.Vector2, cam: rl.Camera2D) -> Coord {`, "ghost_tile", "Transforms raw screen pixels through `rl.GetScreenToWorld2D` and snaps to integer grid coordinates `(x, y)` using `TILE_SIZE` from `bench_state.odin` (press `T`).", "Separating screen space from tile grid space keeps tower placement crisp at any window size."},
			{16, `buy_tower :: proc(gold: ^int, cost: int) -> bool {`, "coin_purse", "Bug #1: Subtracts `cost` blindly! Add `if cost <= 0 || gold^ < cost { return false }` so negative-cost glitches and debt are blocked.", "Validating invariants at the mutation boundary prevents economy exploits."},
			{21, `upgrade_tower :: proc(u: ^Tower_Upgrade, gold: ^int) -> bool {`, "upgrade_anvil", "Takes a pointer `^Tower_Upgrade` to a `union #no_nil` (see `bench_state.odin`, press `T`) so it can evolve `Tier_Base -> Tier_Mk2 -> Tier_Overclock` in place.", "Adding a 4th tier later makes Odin flag every switch that needs updating!"},
			{22, `	switch _ in u^ {`, "upgrade_anvil", "Dereferences the union pointer with `u^` before switching on its active variant — and writes the upgraded tier back through `u^ = Tier_Mk2{...}`!", "Pointer-to-union values must be dereferenced (`u^`) when switching or assigning variants."},
			{38, `step_wave_dt :: proc(raw_dt: f32, speed_mult: f32) -> f32 {`, "speed_lever", "Bug #2: Unclamped `speed_mult` lets 10× speed break simulation physics! Wrap `clamp(speed_mult, 0.5, 4.0)` using Odin's built-in `clamp(x, lo, hi)`.", "Clamping both `raw_dt` and `speed_mult` guarantees deterministic 1×/2× fast-forward."},
		},
		dares            = {
			{id = "infinite_gold_glitch", label = "Dare: Negative Tower Cost (-500g)", code = M16_DARE_NEG_GOLD, hint = "Watch the coin purse overflow in a cascade of spinning brass coins!"},
			{id = "ludicrous_speed", label = "Dare: Set Wave Speed = 10×", code = M16_DARE_LUDICROUS, hint = "Blast clockwork creeps into horizontal brass speedlines!"},
		},
		beat             = Level_Beat{
			id                  = "m16-economy-upgrades",
			kind                = "practise",
			intended_difficulty = 3,
			rules               = {"K10", "K16"},
			new_concepts        = {"tile snapping economy guard", "union #no_nil upgrade tiers"},
			goal                = "Enforce positive gold checks, upgrade through Tier_Overclock, and clamp wave speed multiplier to unlock native TD launch.",
			minutes             = 14,
		},
	},
	{
		id               = "m17-game-testing",
		number           = 17,
		act              = 3,
		title            = "Odin Game Testing & OOM Injection",
		subtitle         = "Table-driven tests, `Tracking_Allocator` 0-leak wave reset, `Failing_Allocator` & `-sanitize:address`",
		badge            = "ACT III · M17",
		file_name        = "td_tests.odin",
		minutes          = 15,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "td_testing",
		uses_mock_rl     = false,
		can_launch_rl    = true,
		launch_kind      = "tower_defense",
		goal_summary     = "`run_wave_reset` leaks both wave buffers and swallows OOM errors — in 2 Edit & Run, propagate both `make(...)` errors with `or_return` and pair each with `defer delete(..., alloc)`, then RUN.",
		stage_hint       = "Wave reset leaks memory & ignores OOM — use or_return + defer delete(..., alloc) on both slices!",
		raw_harness_main = HARNESS_M17_MAIN,
		harness_note     = "Sibling bench_main.odin defines `Failing_Allocator` and runs your `run_wave_reset` under both a `Tracking_Allocator` and an injected `.Out_Of_Memory` fault — press T to inspect it.",
		starter_code     = M17_STARTER,
		solution_code    = M17_SOLUTION,
		lines            = {
			{5, `run_bfs_table_tests :: proc() -> int {`, "nixie_bench", "Idiomatic Odin table-driven test: define a compact local `Case :: struct` and loop `for tc in cases` so adding edge cases takes one line.", "No heavyweight test framework macros needed — just plain Odin slices and structs."},
			{26, `run_wave_reset :: proc(wave_size: int, alloc := context.allocator) -> (total_hp: int, err: mem.Allocator_Error) {`, "leak_meter", "Default parameter `alloc := context.allocator` uses `context.allocator` when omitted, while letting `bench_main.odin` (press `T`) inject a `Tracking_Allocator` or `Failing_Allocator`!", "Default parameters (`param := expr`) keep common call sites concise while staying 100% injectable."},
			{27, `	hp_buf, err1 := make([]int, wave_size, alloc)`, "leak_meter", "Bug #1: Missing cleanup! Switch to `hp_buf := make([]int, wave_size, alloc) or_return` followed by 2-arg `defer delete(hp_buf, alloc)` — plain slices don't store their allocator, so you pass `alloc` explicitly to `delete(buf, alloc)`!", "Odin executes `defer` even on early `or_return` OOM exits, preventing half-allocated leaks!"},
			{31, `	scratch, _ := make([]int, wave_size, alloc)`, "oom_tube", "Bug #2: Discarding `_` hides `.Out_Of_Memory` when the fault injector fails allocation #2! Use `scratch := make([]int, wave_size, alloc) or_return` + `defer delete(scratch, alloc)`.", "Run `odin test tower-defense-starter -debug -sanitize:address` locally for hardware-speed memory checks!"},
		},
		dares         = {
			{id = "leak_alarm", label = "Dare: Drop `defer delete` on Wave Reset", code = M17_STARTER, hint = "Watch the red brass leak gauge flash exact leaked bytes from Tracking_Allocator!"},
			{id = "oom_crash", label = "Dare: Ignore `Allocator_Error` Under Fault Injection", code = M17_DARE_OOM_IGNORE, hint = "Watch the vacuum tubes dim when custom Failing_Allocator trips .Out_Of_Memory!"},
		},
		source_dive   = Source_Dive{
			title   = "Odin Custom `Failing_Allocator` & `-sanitize:address`",
			path    = "tower-defense-starter/game_test.odin",
			excerpt = M17_SOURCE_DIVE_EXCERPT,
			note    = "Swapping `context.allocator` with a 15-line `Failing_Allocator` lets you deterministically prove every OOM cleanup path frees 100% of earlier allocations.",
		},
		beat          = Level_Beat{
			id                  = "m17-game-testing",
			kind                = "climax",
			intended_difficulty = 4,
			rules               = {"K6", "K17"},
			new_concepts        = {"table-driven game tests", "OOM Failing_Allocator injection"},
			goal                = "Pass table-driven BFS tests, reach 0 leaked bytes on wave reset, and cleanly handle injected .Out_Of_Memory.",
			minutes             = 15,
		},
	},
}

@(private = "file")
HARNESS_M13_STATE :: `package main

ROWS :: 8
COLS :: 12

Tile :: enum u8 {
	Empty,
	Wall,
	Spawn,
	Exit,
}

Coord :: struct {
	x, y: int,
}
`

@(private = "file")
HARNESS_M13_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"

@(private = "file")
Bench_M13_Event :: struct {
	ok:              bool ` + "`json:\"ok\"`" + `,
	path_len:        int  ` + "`json:\"pathLen\"`" + `,
	path_blocked:    bool ` + "`json:\"pathBlocked\"`" + `,
	placed_rejected: bool ` + "`json:\"placedRejected\"`" + `,
	shortest_ok:     bool ` + "`json:\"shortestOk\"`" + `,
}

main :: proc() {
	grid: [ROWS][COLS]Tile
	spawn := Coord{0, 3}
	exit := Coord{11, 3}
	grid[spawn.y][spawn.x] = .Spawn
	grid[exit.y][exit.x] = .Exit
	// Vertical wall leaving ONLY (5, 0) as the single-tile choke point.
	for y in 1 ..< ROWS {
		grid[y][5] = .Wall
	}

	flow := build_flow_field(&grid, exit)
	path_len := flow[spawn.y][spawn.x]

	choke_allowed := can_place_tower(&grid, spawn, exit, Coord{5, 0})
	open_allowed := can_place_tower(&grid, spawn, exit, Coord{2, 2})
	unmutated := (grid[0][5] == .Empty && grid[2][2] == .Empty)

	// True 4-way shortest path from (0,3) -> (5,0) -> (11,3) is 8 + 9 = 17 steps.
	shortest_ok := (path_len == 17) && open_allowed && unmutated
	evt := Bench_M13_Event{
		ok              = shortest_ok && !choke_allowed,
		path_len        = path_len,
		path_blocked    = choke_allowed,
		placed_rejected = !choke_allowed,
		shortest_ok     = shortest_ok,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M14_STATE :: `package main

Tower_Kind :: enum {
	Cannon,
	Tesla,
	Frost,
}

Target_Mode :: enum {
	First,
	Closest,
	Strongest,
}

Tower_Spec :: struct {
	range:  f32,
	damage: i32,
}

Creep_View :: struct {
	pos:          [2]f32,
	hp:           i32,
	dist_to_exit: int,
}

Aseprite_Rect :: struct {
	x: int ` + "`json:\"x\"`" + `,
	y: int ` + "`json:\"y\"`" + `,
	w: int ` + "`json:\"w\"`" + `,
	h: int ` + "`json:\"h\"`" + `,
}

Aseprite_Frame :: struct {
	filename: string        ` + "`json:\"filename\"`" + `,
	frame:    Aseprite_Rect ` + "`json:\"frame\"`" + `,
	duration: int           ` + "`json:\"duration\"`" + `,
}

Aseprite_Frame_Tag :: struct {
	name:      string ` + "`json:\"name\"`" + `,
	from:      int    ` + "`json:\"from\"`" + `,
	to:        int    ` + "`json:\"to\"`" + `,
	direction: string ` + "`json:\"direction\"`" + `,
}

Aseprite_Meta :: struct {
	image:      string               ` + "`json:\"image\"`" + `,
	frame_tags: []Aseprite_Frame_Tag ` + "`json:\"frameTags\"`" + `,
}

Aseprite_Sheet :: struct {
	frames: []Aseprite_Frame ` + "`json:\"frames\"`" + `,
	meta:   Aseprite_Meta    ` + "`json:\"meta\"`" + `,
}
`

@(private = "file")
HARNESS_M14_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import rl "./mock_rl"

@(private = "file")
SAMPLE_ASEPRITE_JSON :: ` + "`" + `{"frames":[{"filename":"c 0","frame":{"x":1,"y":1,"w":32,"h":32},"duration":240},{"filename":"c 1","frame":{"x":35,"y":1,"w":32,"h":32},"duration":240},{"filename":"c 2","frame":{"x":69,"y":1,"w":32,"h":32},"duration":110},{"filename":"c 3","frame":{"x":103,"y":1,"w":32,"h":32},"duration":110},{"filename":"c 4","frame":{"x":137,"y":1,"w":32,"h":32},"duration":110},{"filename":"c 5","frame":{"x":171,"y":1,"w":32,"h":32},"duration":110}],"meta":{"image":"clockwork_creep.png","frameTags":[{"name":"idle","from":0,"to":1,"direction":"forward"},{"name":"walk","from":2,"to":5,"direction":"pingpong"}]}}` + "`" + `

@(private = "file")
Bench_M14_Event :: struct {
	ok:          bool   ` + "`json:\"ok\"`" + `,
	frame_count: int    ` + "`json:\"frameCount\"`" + `,
	frame_ms:    int    ` + "`json:\"frameMs\"`" + `,
	anim_tag:    string ` + "`json:\"animTag\"`" + `,
	target_idx:  int    ` + "`json:\"targetIdx\"`" + `,
	tower_range: f64    ` + "`json:\"towerRange\"`" + `,
}

main :: proc() {
	sheet: Aseprite_Sheet
	_ = json.unmarshal(transmute([]byte)string(SAMPLE_ASEPRITE_JSON), &sheet, allocator = context.temp_allocator)

	tex := rl.Texture2D{id = 7, width = 342, height = 34}
	configure_pixel_texture(tex)

	// Walk pingpong sequence: [2, 3, 4, 5, 4, 3] at 110ms -> 445ms must land on frame 4!
	f_idx, f_rect := advance_aseprite_tag(sheet, "walk", 445)
	anim_ok := (f_idx == 4 && f_rect.x == 137 && f_rect.w == 32)

	creeps := [4]Creep_View{
		{pos = {140, 100}, hp = 40, dist_to_exit = 9},  // idx 0: closest (dist 40)
		{pos = {195, 100}, hp = 60, dist_to_exit = 2},  // idx 1: first (dist 95, lowest dist_to_exit)
		{pos = {175, 130}, hp = 150, dist_to_exit = 6}, // idx 2: strongest (dist ~80.7, highest hp)
		{pos = {420, 100}, hp = 999, dist_to_exit = 1}, // idx 3: out of range (dist 320)
	}
	tower_pos := [2]f32{100, 100}

	i_first, ok_f := select_target(tower_pos, .Cannon, .First, creeps[:])
	i_close, ok_c := select_target(tower_pos, .Cannon, .Closest, creeps[:])
	i_strong, ok_s := select_target(tower_pos, .Cannon, .Strongest, creeps[:])

	ai_ok := ok_f && ok_c && ok_s && i_first == 1 && i_close == 0 && i_strong == 2
	evt := Bench_M14_Event{
		ok          = anim_ok && ai_ok && rl.mock_state.point_filtered,
		frame_count = len(sheet.frames),
		frame_ms    = FRAME_MS,
		anim_tag    = "walk",
		target_idx  = i_first,
		tower_range = f64(TOWER_SPECS[.Cannon].range),
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M15_STATE :: `package main

MAX_CREEPS :: 16
MAX_SPARKS :: 64

Creep_Handle :: struct {
	idx: u32,
	gen: u32,
}

Creep :: struct {
	gen:   u32,
	alive: bool,
	pos:   [2]f32,
	hp:    i32,
}

Missile :: struct {
	active: bool,
	target: Creep_Handle,
	damage: i32,
}

Hit_Spark :: struct {
	pos:    [2]f32,
	life:   f32,
	active: bool,
}

TD_World :: struct {
	creeps:      [MAX_CREEPS]Creep,
	sparks:      #soa[MAX_SPARKS]Hit_Spark,
	spark_count: int,
}
`

@(private = "file")
HARNESS_M15_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"

@(private = "file")
Bench_M15_Event :: struct {
	ok:            bool ` + "`json:\"ok\"`" + `,
	aba_hijacked:  bool ` + "`json:\"abaHijacked\"`" + `,
	splash_hits:   int  ` + "`json:\"splashHits\"`" + `,
	splash_radius: f64  ` + "`json:\"splashRadius\"`" + `,
	spark_count:   int  ` + "`json:\"sparkCount\"`" + `,
}

main :: proc() {
	w: TD_World
	// Slot 0 originally held Creep A (gen=1), died, and respawned as Creep B (gen=2).
	stale_handle := Creep_Handle{idx = 0, gen = 1}
	live_handle := Creep_Handle{idx = 0, gen = 2}
	w.creeps[0] = Creep{gen = 2, alive = true, pos = {100, 100}, hp = 100}
	w.creeps[1] = Creep{gen = 1, alive = true, pos = {128, 105}, hp = 100} // inside 48px splash
	w.creeps[2] = Creep{gen = 1, alive = true, pos = {260, 100}, hp = 100} // outside 48px splash

	stale_m := Missile{active = true, target = stale_handle, damage = 30}
	stale_hits, stale_fizzled := detonate_missile(&w, &stale_m)
	aba_hijacked := (!stale_fizzled || stale_hits > 0 || w.creeps[0].hp < 100)

	// Reset HP before live splash test
	w.creeps[0].hp = 100
	w.creeps[1].hp = 100
	w.creeps[2].hp = 100

	live_m := Missile{active = true, target = live_handle, damage = 25}
	splash_hits, live_fizzled := detonate_missile(&w, &live_m)

	evt := Bench_M15_Event{
		ok            = !aba_hijacked && !live_fizzled && splash_hits == 2 && w.creeps[2].hp == 100 && w.spark_count >= 1,
		aba_hijacked  = aba_hijacked,
		splash_hits   = splash_hits,
		splash_radius = f64(SPLASH_RADIUS),
		spark_count   = w.spark_count,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M16_STATE :: `package main

TILE_SIZE :: f32(48.0)

Coord :: struct {
	x, y: int,
}

Tier_Base :: struct {}
Tier_Mk2 :: struct {
	bonus_dmg: i32,
}
Tier_Overclock :: struct {
	bonus_dmg: i32,
	fire_mult: f32,
}

Tower_Upgrade :: union #no_nil {
	Tier_Base,
	Tier_Mk2,
	Tier_Overclock,
}
`

@(private = "file")
HARNESS_M16_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import rl "./mock_rl"

@(private = "file")
Bench_M16_Event :: struct {
	ok:          bool ` + "`json:\"ok\"`" + `,
	start_gold:  int  ` + "`json:\"startGold\"`" + `,
	gold_left:   int  ` + "`json:\"goldLeft\"`" + `,
	tower_tier:  int  ` + "`json:\"towerTier\"`" + `,
	speed_mult:  f64  ` + "`json:\"speedMult\"`" + `,
	tower_range: f64  ` + "`json:\"towerRange\"`" + `,
}

main :: proc() {
	cam := rl.Camera2D{offset = {0, 0}, target = {0, 0}, zoom = 1.0}
	snapped := snap_to_tile({150.0, 100.0}, cam)
	snap_ok := (snapped.x == 3 && snapped.y == 2)

	gold := START_GOLD
	bought_primary := buy_tower(&gold, TOWER_COST)
	probe_neg := 100
	neg_rejected := !buy_tower(&probe_neg, -500)
	probe_debt := 100
	debt_rejected := !buy_tower(&probe_debt, 9999)

	// Give enough gold to verify full Tier_Base -> Tier_Mk2 -> Tier_Overclock progression
	up_gold := 150
	tier_u: Tower_Upgrade = Tier_Base{}
	up1 := upgrade_tower(&tier_u, &up_gold)
	up2 := upgrade_tower(&tier_u, &up_gold)
	up3 := upgrade_tower(&tier_u, &up_gold)

	tier_idx := 1
	switch _ in tier_u {
	case Tier_Base:
		tier_idx = 1
	case Tier_Mk2:
		tier_idx = 2
	case Tier_Overclock:
		tier_idx = 3
	}

	eff_dt := step_wave_dt(1.0 / 60.0, WAVE_SPEED)
	eff_mult := f64(eff_dt * 60.0)
	clamped_high := step_wave_dt(1.0 / 60.0, 10.0) * 60.0
	clamp_ok := (clamped_high <= 4.01 && clamped_high >= 0.49)

	evt := Bench_M16_Event{
		ok          = snap_ok && bought_primary && neg_rejected && debt_rejected && up1 && up2 && !up3 && tier_idx == 3 && clamp_ok,
		start_gold  = START_GOLD,
		gold_left   = gold,
		tower_tier  = tier_idx,
		speed_mult  = eff_mult,
		tower_range = f64(TOWER_RANGE),
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M17_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"

@(private = "file")
Failing_Allocator :: struct {
	fail_after: int,
	calls:      int,
	backing:    mem.Allocator,
}

@(private = "file")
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

@(private = "file")
Bench_M17_Event :: struct {
	ok:           bool ` + "`json:\"ok\"`" + `,
	tests_passed: int  ` + "`json:\"testsPassed\"`" + `,
	oom_handled:  bool ` + "`json:\"oomHandled\"`" + `,
	wave_leaks:   int  ` + "`json:\"waveLeaks\"`" + `,
	leaked_bytes: int  ` + "`json:\"leakedBytes\"`" + `,
}

main :: proc() {
	orig := context.allocator
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, orig)
	tracked := mem.tracking_allocator(&track)

	bfs_ok := run_bfs_table_tests()

	total_hp, normal_err := run_wave_reset(12, tracked)

	fa := Failing_Allocator{fail_after = 1, backing = tracked}
	_, oom_err := run_wave_reset(12, mem.Allocator{failing_alloc_proc, &fa})
	oom_handled := (oom_err == .Out_Of_Memory)

	wave_leaks := len(track.allocation_map)
	leaked_bytes := 0
	for _, entry in track.allocation_map {
		leaked_bytes += entry.size
	}
	mem.tracking_allocator_destroy(&track)

	tests_passed := 0
	if bfs_ok >= 2 { tests_passed += 1 }
	if normal_err == nil && total_hp > 0 { tests_passed += 1 }
	if wave_leaks == 0 && leaked_bytes == 0 { tests_passed += 1 }
	if oom_handled { tests_passed += 1 }

	evt := Bench_M17_Event{
		ok           = (tests_passed == 4),
		tests_passed = tests_passed,
		oom_handled  = oom_handled,
		wave_leaks   = wave_leaks,
		leaked_bytes = leaked_bytes,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

build_act3_sandbox_files :: proc(
	mission_id: string,
	nonce: string,
	files: ^[dynamic]Sandbox_File,
	alloc: mem.Allocator,
) -> bool {
	switch mission_id {
	case "m13-pathfinding":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M13_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M13_MAIN, nonce, alloc)})
		return true
	case "m14-aseprite-towers":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M14_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M14_MAIN, nonce, alloc)})
		return true
	case "m15-projectiles-handles":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M15_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M15_MAIN, nonce, alloc)})
		return true
	case "m16-economy-upgrades":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M16_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M16_MAIN, nonce, alloc)})
		return true
	case "m17-game-testing":
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M17_MAIN, nonce, alloc)})
		return true
	}
	return false
}
