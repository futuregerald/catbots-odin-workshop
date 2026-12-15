package td_game

import "core:math"
import "core:mem"

MAX_CREEPS   :: 64
MAX_TOWERS   :: 48
MAX_MISSILES :: 96
MAX_SPARKS   :: 128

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
	name:          string,
	cost:          int,
	range_scale:   f32,
	fire_rate:     f32,
	damage:        i32,
	splash_radius: f32,
	slow_factor:   f32,
	idle_tag:      string,
	fire_tag:      string,
}

@(rodata)
TOWER_SPECS := [Tower_Kind]Tower_Spec{
	.Cannon = {
		name          = "Cannon",
		cost          = 40,
		range_scale   = 1.0,
		fire_rate     = 0.9,
		damage        = 28,
		splash_radius = 48.0,
		slow_factor   = 1.0,
		idle_tag      = "cannon_idle",
		fire_tag      = "cannon_fire",
	},
	.Tesla = {
		name          = "Tesla",
		cost          = 55,
		range_scale   = 0.92,
		fire_rate     = 1.7,
		damage        = 16,
		splash_radius = 0.0,
		slow_factor   = 1.0,
		idle_tag      = "tesla_idle",
		fire_tag      = "tesla_fire",
	},
	.Frost = {
		name          = "Frost",
		cost          = 45,
		range_scale   = 0.88,
		fire_rate     = 1.2,
		damage        = 10,
		splash_radius = 36.0,
		slow_factor   = 0.55,
		idle_tag      = "frost_idle",
		fire_tag      = "frost_fire",
	},
}

Tier_Base :: struct {}

Tier_Mk2 :: struct {
	bonus_dmg:  i32,
	range_mult: f32,
}

Tier_Overclock :: struct {
	bonus_dmg:  i32,
	range_mult: f32,
	fire_mult:  f32,
}

Tower_Upgrade :: union #no_nil {
	Tier_Base,
	Tier_Mk2,
	Tier_Overclock,
}

Creep_Handle :: struct {
	idx: u32,
	gen: u32,
}

Creep :: struct {
	gen:          u32,
	alive:        bool,
	pos:          [2]f32,
	tile:         Coord,
	hp:           i32,
	max_hp:       i32,
	speed:        f32,
	slow_timer:   f32,
	hit_flash:    f32,
	anim_ms:      int,
	dist_to_exit: int,
	reward:       int,
}

Tower :: struct {
	active:     bool,
	kind:       Tower_Kind,
	tile:       Coord,
	pos:        [2]f32,
	mode:       Target_Mode,
	upgrade:    Tower_Upgrade,
	cooldown:   f32,
	fire_timer: f32,
	anim_ms:    int,
}

Missile :: struct {
	active:        bool,
	pos:           [2]f32,
	target:        Creep_Handle,
	speed:         f32,
	damage:        i32,
	splash_radius: f32,
	slow_factor:   f32,
	kind:          Tower_Kind,
}

Hit_Spark :: struct {
	pos:       [2]f32,
	vel:       [2]f32,
	life:      f32,
	max_life:  f32,
	is_splash: bool,
	active:    bool,
}

TD_World :: struct {
	grid:            [GRID_ROWS][GRID_COLS]Tile,
	flow:            [GRID_ROWS][GRID_COLS]int,
	creeps:          [MAX_CREEPS]Creep,
	towers:          [MAX_TOWERS]Tower,
	missiles:        [MAX_MISSILES]Missile,
	sparks:          #soa[MAX_SPARKS]Hit_Spark,
	gold:            int,
	lives:           int,
	wave:            int,
	kills:           int,
	speed_mult:      f32,
	wave_spawn_left: int,
	spawn_timer:     f32,
	selected_kind:   Tower_Kind,
	selected_tower:  int,
	game_over:       bool,
}

init_td_world :: proc(w: ^TD_World) {
	w^ = {}
	w.grid = init_default_grid()
	w.flow = build_flow_field(&w.grid, EXIT_COORD)
	w.gold = START_GOLD
	w.lives = 12
	w.wave = 1
	w.speed_mult = clamp(WAVE_SPEED, 0.5, 4.0)
	w.wave_spawn_left = 8
	w.spawn_timer = 0.6
	w.selected_kind = .Cannon
	w.selected_tower = -1
}

spawn_creep :: proc(w: ^TD_World, hp: i32, speed: f32, reward: int) -> (h: Creep_Handle, ok: bool) {
	for i in 0 ..< MAX_CREEPS {
		if !w.creeps[i].alive {
			next_gen := w.creeps[i].gen + 1
			w.creeps[i] = Creep{
				gen          = next_gen,
				alive        = true,
				pos          = tile_center_world(SPAWN_COORD),
				tile         = SPAWN_COORD,
				hp           = hp,
				max_hp       = hp,
				speed        = speed,
				dist_to_exit = w.flow[SPAWN_COORD.y][SPAWN_COORD.x],
				reward       = reward,
			}
			return Creep_Handle{idx = u32(i), gen = next_gen}, true
		}
	}
	return {}, false
}

resolve_creep :: proc(w: ^TD_World, h: Creep_Handle) -> (c: ^Creep, ok: bool) {
	if int(h.idx) >= MAX_CREEPS || h.gen == 0 {
		return nil, false
	}
	slot := &w.creeps[h.idx]
	if !slot.alive || slot.gen != h.gen {
		return nil, false
	}
	return slot, true
}

kill_creep :: proc(w: ^TD_World, h: Creep_Handle, award_gold: bool) -> bool {
	c, ok := resolve_creep(w, h)
	if !ok {
		return false
	}
	c.alive = false
	c.gen += 1
	if award_gold {
		w.gold += c.reward
		w.kills += 1
	}
	return true
}

tower_effective_stats :: proc(t: Tower) -> (dmg: i32, rng: f32, rate: f32) {
	spec := TOWER_SPECS[t.kind]
	dmg = spec.damage
	rng = TOWER_RANGE * spec.range_scale
	rate = spec.fire_rate
	switch u in t.upgrade {
	case Tier_Base:
	case Tier_Mk2:
		dmg += u.bonus_dmg
		rng *= u.range_mult
	case Tier_Overclock:
		dmg += u.bonus_dmg
		rng *= u.range_mult
		rate *= u.fire_mult
	}
	return dmg, rng, rate
}

upgrade_tier_index :: proc(u: Tower_Upgrade) -> int {
	switch _ in u {
	case Tier_Base:
		return 1
	case Tier_Mk2:
		return 2
	case Tier_Overclock:
		return 3
	}
	return 1
}

upgrade_cost :: proc(u: Tower_Upgrade) -> (cost: int, can_upgrade: bool) {
	switch _ in u {
	case Tier_Base:
		return 45, true
	case Tier_Mk2:
		return 75, true
	case Tier_Overclock:
		return 0, false
	}
	return 0, false
}

upgrade_tower :: proc(w: ^TD_World, tower_idx: int) -> bool {
	if tower_idx < 0 || tower_idx >= MAX_TOWERS || !w.towers[tower_idx].active {
		return false
	}
	t := &w.towers[tower_idx]
	cost, ok := upgrade_cost(t.upgrade)
	if !ok || cost <= 0 || w.gold < cost {
		return false
	}
	w.gold -= cost
	switch _ in t.upgrade {
	case Tier_Base:
		t.upgrade = Tier_Mk2{bonus_dmg = 12, range_mult = 1.18}
	case Tier_Mk2:
		t.upgrade = Tier_Overclock{bonus_dmg = 24, range_mult = 1.32, fire_mult = 1.45}
	case Tier_Overclock:
		return false
	}
	emit_sparks(w, t.pos, 8, false)
	return true
}

find_tower_at :: proc(w: ^TD_World, tile: Coord) -> int {
	for i in 0 ..< MAX_TOWERS {
		if w.towers[i].active && w.towers[i].tile == tile {
			return i
		}
	}
	return -1
}

can_place_tower_in_world :: proc(w: ^TD_World, tile: Coord) -> bool {
	if !in_bounds(tile) || tile == SPAWN_COORD || tile == EXIT_COORD {
		return false
	}
	if w.grid[tile.y][tile.x] != .Empty {
		return false
	}
	for c in w.creeps {
		if c.alive && c.tile == tile {
			return false
		}
	}

	w.grid[tile.y][tile.x] = .Wall
	defer w.grid[tile.y][tile.x] = .Empty

	next_flow := build_flow_field(&w.grid, EXIT_COORD)
	if next_flow[SPAWN_COORD.y][SPAWN_COORD.x] < 0 {
		return false
	}
	for c in w.creeps {
		if c.alive {
			if !in_bounds(c.tile) || next_flow[c.tile.y][c.tile.x] < 0 {
				return false
			}
		}
	}
	return true
}

place_tower :: proc(w: ^TD_World, kind: Tower_Kind, tile: Coord) -> (idx: int, ok: bool) {
	spec := TOWER_SPECS[kind]
	if spec.cost <= 0 || w.gold < spec.cost {
		return -1, false
	}
	if !can_place_tower_in_world(w, tile) {
		return -1, false
	}
	for i in 0 ..< MAX_TOWERS {
		if !w.towers[i].active {
			w.grid[tile.y][tile.x] = .Wall
			w.flow = build_flow_field(&w.grid, EXIT_COORD)
			w.gold -= spec.cost
			w.towers[i] = Tower{
				active  = true,
				kind    = kind,
				tile    = tile,
				pos     = tile_center_world(tile),
				mode    = .First,
				upgrade = Tier_Base{},
			}
			w.selected_tower = i
			emit_sparks(w, w.towers[i].pos, 6, false)
			return i, true
		}
	}
	return -1, false
}

select_target :: proc(w: ^TD_World, t: Tower) -> (handle: Creep_Handle, found: bool) {
	_, rng, _ := tower_effective_stats(t)
	rng_sq := rng * rng

	best_idx := -1
	best_dist_to_exit := max(int)
	best_dist_sq := f32(1e30)
	best_hp := i32(-1)

	for i in 0 ..< MAX_CREEPS {
		c := w.creeps[i]
		if !c.alive {
			continue
		}
		dx := c.pos.x - t.pos.x
		dy := c.pos.y - t.pos.y
		d_sq := dx * dx + dy * dy
		if d_sq > rng_sq {
			continue
		}

		take := false
		switch t.mode {
		case .First:
			if c.dist_to_exit < best_dist_to_exit || (c.dist_to_exit == best_dist_to_exit && d_sq < best_dist_sq) {
				take = true
			}
		case .Closest:
			if d_sq < best_dist_sq {
				take = true
			}
		case .Strongest:
			if c.hp > best_hp || (c.hp == best_hp && c.dist_to_exit < best_dist_to_exit) {
				take = true
			}
		}

		if take {
			best_idx = i
			best_dist_to_exit = c.dist_to_exit
			best_dist_sq = d_sq
			best_hp = c.hp
		}
	}

	if best_idx < 0 {
		return {}, false
	}
	return Creep_Handle{idx = u32(best_idx), gen = w.creeps[best_idx].gen}, true
}

spawn_missile :: proc(
	w: ^TD_World,
	from: [2]f32,
	target: Creep_Handle,
	dmg: i32,
	splash_r: f32,
	slow: f32,
	kind: Tower_Kind,
) -> bool {
	for i in 0 ..< MAX_MISSILES {
		if !w.missiles[i].active {
			w.missiles[i] = Missile{
				active        = true,
				pos           = from,
				target        = target,
				speed         = 340.0,
				damage        = dmg,
				splash_radius = splash_r,
				slow_factor   = slow,
				kind          = kind,
			}
			return true
		}
	}
	return false
}

emit_sparks :: proc(w: ^TD_World, pos: [2]f32, count: int, is_splash: bool) {
	emitted := 0
	for i in 0 ..< MAX_SPARKS {
		if emitted >= count {
			return
		}
		if !w.sparks[i].active {
			angle := f32(emitted) * (2.0 * math.PI / f32(max(count, 1)))
			spd := f32(20.0) if is_splash else f32(65.0)
			life := f32(0.24) if is_splash else f32(0.22)
			w.sparks[i] = Hit_Spark{
				pos       = pos,
				vel       = {math.cos(angle) * spd, math.sin(angle) * spd},
				life      = life,
				max_life  = life,
				is_splash = is_splash,
				active    = true,
			}
			emitted += 1
		}
	}
}

detonate_missile :: proc(w: ^TD_World, m: ^Missile) -> (hits: int, fizzled: bool) {
	m.active = false
	primary, ok := resolve_creep(w, m.target)
	if !ok {
		emit_sparks(w, m.pos, 2, false)
		return 0, true
	}

	impact := primary.pos
	if m.splash_radius > 0 {
		r_sq := m.splash_radius * m.splash_radius
		for i in 0 ..< MAX_CREEPS {
			c := &w.creeps[i]
			if !c.alive {
				continue
			}
			dx := c.pos.x - impact.x
			dy := c.pos.y - impact.y
			if dx * dx + dy * dy <= r_sq {
				c.hp -= m.damage
				c.hit_flash = 0.16
				if m.slow_factor < 1.0 {
					c.slow_timer = 1.6
				}
				hits += 1
				if c.hp <= 0 {
					_ = kill_creep(w, Creep_Handle{idx = u32(i), gen = c.gen}, true)
				}
			}
		}
		emit_sparks(w, impact, 1, true)
	} else {
		primary.hp -= m.damage
		primary.hit_flash = 0.16
		if m.slow_factor < 1.0 {
			primary.slow_timer = 1.6
		}
		hits = 1
		if primary.hp <= 0 {
			_ = kill_creep(w, m.target, true)
		}
		emit_sparks(w, impact, 4, false)
	}
	return hits, false
}

step_td_world :: proc(w: ^TD_World, raw_dt: f32) {
	if w.game_over {
		return
	}
	dt := min(raw_dt, 0.05) * clamp(w.speed_mult, 0.5, 4.0)
	dt_ms := int(dt * 1000.0)

	// Wave spawning
	if w.wave_spawn_left > 0 {
		w.spawn_timer -= dt
		if w.spawn_timer <= 0 {
			hp := i32(45 + w.wave * 18)
			spd := f32(58.0 + f32(w.wave) * 4.5)
			if _, ok := spawn_creep(w, hp, spd, 14 + w.wave * 2); ok {
				w.wave_spawn_left -= 1
				w.spawn_timer = max(0.38, 1.05 - f32(w.wave) * 0.05)
			}
		}
	} else {
		any_alive := false
		for c in w.creeps {
			if c.alive {
				any_alive = true
				break
			}
		}
		if !any_alive {
			w.wave += 1
			w.gold += 25
			w.wave_spawn_left = 6 + w.wave * 2
			w.spawn_timer = 1.1
		}
	}

	// Creeps walk along BFS flow field
	for i in 0 ..< MAX_CREEPS {
		c := &w.creeps[i]
		if !c.alive {
			continue
		}
		c.anim_ms += dt_ms
		if c.hit_flash > 0 {
			c.hit_flash = max(0, c.hit_flash - dt)
		}
		move_speed := c.speed
		if c.slow_timer > 0 {
			c.slow_timer = max(0, c.slow_timer - dt)
			move_speed *= 0.55
		}

		if cur_tile, ok_t := world_to_tile(c.pos); ok_t {
			c.tile = cur_tile
			c.dist_to_exit = w.flow[cur_tile.y][cur_tile.x]
		}
		if c.tile == EXIT_COORD {
			_ = kill_creep(w, Creep_Handle{idx = u32(i), gen = c.gen}, false)
			w.lives -= 1
			if w.lives <= 0 {
				w.lives = 0
				w.game_over = true
			}
			continue
		}
		if next_tile, ok_next := next_step_toward_exit(&w.flow, c.tile); ok_next {
			goal := tile_center_world(next_tile)
			dx := goal.x - c.pos.x
			dy := goal.y - c.pos.y
			dist := math.sqrt(dx * dx + dy * dy)
			step := move_speed * dt
			if dist <= step || dist < 0.001 {
				c.pos = goal
				c.tile = next_tile
				c.dist_to_exit = w.flow[next_tile.y][next_tile.x]
			} else {
				c.pos.x += (dx / dist) * step
				c.pos.y += (dy / dist) * step
			}
		}
	}

	// Towers acquire targets & fire homing missiles
	for i in 0 ..< MAX_TOWERS {
		t := &w.towers[i]
		if !t.active {
			continue
		}
		t.anim_ms += dt_ms
		if t.fire_timer > 0 {
			t.fire_timer = max(0, t.fire_timer - dt)
		}
		if t.cooldown > 0 {
			t.cooldown = max(0, t.cooldown - dt)
		}
		if t.cooldown <= 0 {
			if target, found := select_target(w, t^); found {
				spec := TOWER_SPECS[t.kind]
				dmg, _, rate := tower_effective_stats(t^)
				if spawn_missile(w, t.pos, target, dmg, spec.splash_radius, spec.slow_factor, t.kind) {
					t.cooldown = 1.0 / max(rate, 0.1)
					t.fire_timer = 0.22
					t.anim_ms = 0
				}
			}
		}
	}

	// Missiles home on generational targets & detonate or fizzle
	for i in 0 ..< MAX_MISSILES {
		m := &w.missiles[i]
		if !m.active {
			continue
		}
		target, ok := resolve_creep(w, m.target)
		if !ok {
			_, _ = detonate_missile(w, m)
			continue
		}
		dx := target.pos.x - m.pos.x
		dy := target.pos.y - m.pos.y
		dist := math.sqrt(dx * dx + dy * dy)
		step := m.speed * dt
		if dist <= step + 8.0 {
			_, _ = detonate_missile(w, m)
		} else {
			m.pos.x += (dx / dist) * step
			m.pos.y += (dy / dist) * step
		}
	}

	// Update #soa sparks
	for i in 0 ..< MAX_SPARKS {
		if !w.sparks[i].active {
			continue
		}
		w.sparks[i].life -= dt
		if w.sparks[i].life <= 0 {
			w.sparks[i].active = false
			continue
		}
		w.sparks[i].pos.x += w.sparks[i].vel.x * dt
		w.sparks[i].pos.y += w.sparks[i].vel.y * dt
	}
}

// Demonstrates zero-leak dynamic wave reset with full Allocator_Error propagation
// for deterministic OOM fault-injection testing.
reset_wave_buffers :: proc(wave_size: int, alloc := context.allocator) -> (total_hp: int, err: mem.Allocator_Error) {
	hp_buf := make([]int, wave_size, alloc) or_return
	defer delete(hp_buf, alloc)

	scratch := make([]Coord, wave_size, alloc) or_return
	defer delete(scratch, alloc)

	for i in 0 ..< wave_size {
		hp_buf[i] = 50 + i * 10
		scratch[i] = Coord{i % GRID_COLS, i % GRID_ROWS}
		total_hp += hp_buf[i]
	}
	return total_hp, nil
}

Tracking_State :: struct {
	inner: mem.Tracking_Allocator,
}

init_tracking_state :: proc(ts: ^Tracking_State, backing: mem.Allocator) -> mem.Allocator {
	mem.tracking_allocator_init(&ts.inner, backing)
	return mem.tracking_allocator(&ts.inner)
}

finish_tracking_state :: proc(ts: ^Tracking_State) -> (leaks: int, bad_frees: int) {
	leaks = len(ts.inner.allocation_map)
	bad_frees = len(ts.inner.bad_free_array)
	mem.tracking_allocator_destroy(&ts.inner)
	return leaks, bad_frees
}
