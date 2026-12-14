#+feature dynamic-literals
package game

import "core:math"
import "core:math/linalg"

TARGET_FRAME_MS :: 16.6
SCREEN_WIDTH    :: 960
SCREEN_HEIGHT   :: 540
MOVE_SPEED      :: f32(190.0)
MAX_SPARKS      :: 128
MAX_DRONES      :: 64
FLOOR_Y         :: f32(420.0)

Vec2 :: [2]f32

Player_Id :: distinct u32
Drone_Id  :: distinct u32

Anim_Kind :: enum {
	Idle,
	Run,
	Jump,
}

Anim :: struct {
	frame_count: int,
	frame:       int,
	frame_time:  f32,
	timer:       f32,
	row:         int,
}

DEFAULT_ANIMS :: [Anim_Kind]Anim{
	.Idle = {frame_count = 2, frame_time = 0.28, row = 0},
	.Run  = {frame_count = 4, frame_time = 0.11, row = 1},
	.Jump = {frame_count = 2, frame_time = 0.18, row = 2},
}

Status_Flag :: enum u8 {
	Grounded,
	Facing_Left,
	Invuln,
	Editor_Mode,
}

Status_Mask :: bit_set[Status_Flag; u8]

Screen_Title   :: struct { blink: f32 }
Screen_Playing :: struct { score: int, elapsed: f32 }
Screen_Editor  :: struct { cursor: Vec2, placed: int }
Screen_Victory :: struct { final_score: int, best_ms: f32 }

Game_Screen :: union #no_nil {
	Screen_Title,
	Screen_Playing,
	Screen_Editor,
	Screen_Victory,
}

Rect :: struct {
	x, y, w, h: f32,
}

Coin :: struct {
	pos:       Vec2,
	collected: bool,
}

Entity_Handle :: struct {
	idx: u32,
	gen: u32,
}

Drone :: struct {
	id:    Drone_Id,
	gen:   u32,
	alive: bool,
	pos:   Vec2,
	vx:    f32,
	hp:    i32,
}

Spark :: struct {
	pos:    Vec2,
	vel:    Vec2,
	life:   f32,
	active: bool,
}

Player :: struct {
	id:          Player_Id,
	pos:         Vec2,
	vel:         Vec2,
	size:        Vec2,
	flags:       Status_Mask,
	active_anim: Anim_Kind,
	anims:       [Anim_Kind]Anim,
}

Input_State :: struct {
	move_x:       f32,
	jump_pressed: bool,
}

World :: struct {
	screen:       Game_Screen,
	player:       Player,
	drones:       [MAX_DRONES]Drone,
	drone_count:  u32,
	sparks:       #soa[MAX_SPARKS]Spark,
	spark_count:  int,
	burst_queue:  [dynamic; 16]Spark,
	gravity:      f32,
	jump_impulse: f32,
}

@(private = "file")
clamp_dt :: proc(raw_dt: f32) -> f32 {
	return min(max(raw_dt, 0.0), 0.05)
}

init_world :: proc(w: ^World) {
	w^ = World{}
	cfg := map[string]f32{
		"gravity"      = GRAVITY,
		"jump_impulse" = JUMP_VEL,
	}
	defer delete(cfg)

	w.gravity = cfg["gravity"] or_else GRAVITY
	w.jump_impulse = cfg["jump_impulse"] or_else JUMP_VEL
	w.player = Player{
		id          = Player_Id(1),
		pos         = {120, FLOOR_Y},
		size        = {28, 32},
		flags       = {.Grounded},
		active_anim = .Idle,
		anims       = DEFAULT_ANIMS,
	}
}

speed_tier :: proc(speed: f32) -> int {
	abs_speed := math.abs(speed)
	switch abs_speed {
	case 0 ..< 40:
		return 0
	case 40 ..= 140:
		return 1
	case:
		return 2
	}
}

rects_overlap :: proc(a, b: Rect) -> bool {
	return a.x < b.x + b.w && a.x + a.w > b.x && a.y < b.y + b.h && a.y + a.h > b.y
}

player_body_rect :: proc(p: ^Player) -> Rect {
	return Rect{
		x = p.pos.x - p.size.x * 0.5,
		y = p.pos.y - p.size.y,
		w = p.size.x,
		h = p.size.y,
	}
}

player_feet_rect :: proc(p: ^Player) -> Rect {
	return Rect{
		x = p.pos.x - p.size.x * 0.35,
		y = p.pos.y - 4,
		w = p.size.x * 0.7,
		h = 6,
	}
}

update_anim :: proc(a: ^Anim, dt: f32) {
	if a.frame_count <= 0 || a.frame_time <= 0 {
		return
	}
	a.timer += dt
	for a.timer >= a.frame_time {
		a.timer -= a.frame_time
		a.frame = (a.frame + 1) % a.frame_count
	}
}

step_player :: proc(w: ^World, input: Input_State, platforms: []Rect, raw_dt: f32) {
	dt := clamp_dt(raw_dt)
	p := &w.player

	dir := linalg.normalize0(Vec2{input.move_x, 0})
	p.vel.x = dir.x * MOVE_SPEED
	if dir.x < 0 {
		p.flags += {.Facing_Left}
	} else if dir.x > 0 {
		p.flags -= {.Facing_Left}
	}

	if input.jump_pressed && .Grounded in p.flags {
		p.vel.y = w.jump_impulse
		p.flags -= {.Grounded}
		queue_spark_burst(w, p.pos, 4)
	}

	prev_y := p.pos.y
	p.vel.y += w.gravity * dt
	p.pos += p.vel * dt
	p.flags -= {.Grounded}

	if p.vel.y >= 0 {
		feet := player_feet_rect(p)
		for plat in platforms {
			if rects_overlap(feet, plat) && prev_y <= plat.y + 6 {
				p.pos.y = plat.y
				p.vel.y = 0
				p.flags += {.Grounded}
				break
			}
		}
	}

	if p.pos.y >= FLOOR_Y {
		p.pos.y = FLOOR_Y
		p.vel.y = 0
		p.flags += {.Grounded}
	}

	if p.pos.y < 24 {
		p.pos.y = 24
		if p.vel.y < 0 {
			p.vel.y = 120
		}
	}

	if .Grounded not_in p.flags {
		p.active_anim = .Jump
	} else if speed_tier(p.vel.x) > 0 {
		p.active_anim = .Run
	} else {
		p.active_anim = .Idle
	}
	update_anim(&p.anims[p.active_anim], dt)
}

collect_coins :: proc(p: ^Player, coins: []Coin) -> int {
	body := player_body_rect(p)
	collected := 0
	for &coin in coins {
		if coin.collected {
			continue
		}
		coin_rect := Rect{x = coin.pos.x - 10, y = coin.pos.y - 10, w = 20, h = 20}
		if rects_overlap(body, coin_rect) {
			coin.collected = true
			collected += 1
		}
	}
	return collected
}

remove_platforms_at :: proc(platforms: ^[dynamic]Rect, point: Vec2) -> int {
	removed := 0
	#reverse for plat, i in platforms {
		if point.x >= plat.x && point.x <= plat.x + plat.w && point.y >= plat.y && point.y <= plat.y + plat.h {
			unordered_remove(platforms, i)
			removed += 1
		}
	}
	return removed
}

spawn_drone :: proc(w: ^World, id: Drone_Id, pos: Vec2, vx: f32 = 48.0) -> (handle: Entity_Handle, ok: bool) {
	for i in 0 ..< w.drone_count {
		if !w.drones[i].alive {
			next_gen := w.drones[i].gen + 1
			w.drones[i] = Drone{id = id, gen = next_gen, alive = true, pos = pos, vx = vx, hp = 30}
			return Entity_Handle{idx = i, gen = next_gen}, true
		}
	}
	if w.drone_count >= MAX_DRONES {
		return {}, false
	}
	slot := w.drone_count
	w.drone_count += 1
	next_gen := w.drones[slot].gen + 1
	w.drones[slot] = Drone{id = id, gen = next_gen, alive = true, pos = pos, vx = vx, hp = 30}
	return Entity_Handle{idx = slot, gen = next_gen}, true
}

resolve_drone :: proc(w: ^World, h: Entity_Handle) -> (slot: u32, ok: bool) {
	if h.idx >= w.drone_count {
		return 0, false
	}
	if !w.drones[h.idx].alive || w.drones[h.idx].gen != h.gen {
		return 0, false
	}
	return h.idx, true
}

despawn_drone :: proc(w: ^World, h: Entity_Handle) -> bool {
	slot, ok := resolve_drone(w, h)
	if !ok {
		return false
	}
	w.drones[slot].alive = false
	w.drones[slot].gen += 1
	return true
}

damage_drone :: proc(w: ^World, h: Entity_Handle, amount: i32) -> bool {
	slot, ok := resolve_drone(w, h)
	if !ok {
		return false
	}
	w.drones[slot].hp -= amount
	if w.drones[slot].hp <= 0 {
		despawn_drone(w, h)
	}
	return true
}

queue_spark_burst :: proc(w: ^World, origin: Vec2, count: int) {
	for i in 0 ..< count {
		if len(w.burst_queue) >= cap(w.burst_queue) {
			break
		}
		dx := f32((i % 2 == 0) ? 1 : -1) * f32(24 + i * 11)
		dy := f32(-60 - i * 16)
		append(&w.burst_queue, Spark{pos = origin, vel = {dx, dy}, life = 0.35, active = true})
	}
}

step_sparks :: proc(w: ^World, raw_dt: f32) {
	dt := clamp_dt(raw_dt)
	for s in w.burst_queue {
		if w.spark_count < MAX_SPARKS {
			w.sparks[w.spark_count] = s
			w.spark_count += 1
		}
	}
	clear(&w.burst_queue)

	for i in 0 ..< w.spark_count {
		if !w.sparks[i].active {
			continue
		}
		w.sparks[i].pos += w.sparks[i].vel * dt
		w.sparks[i].life -= dt
		if w.sparks[i].life <= 0 {
			w.sparks[i].active = false
		}
	}
}

screen_label :: proc(s: Game_Screen) -> string {
	switch _ in s {
	case Screen_Title:
		return "TITLE"
	case Screen_Playing:
		return "PLAYING"
	case Screen_Editor:
		return "EDITOR"
	case Screen_Victory:
		return "VICTORY"
	}
	return ""
}
