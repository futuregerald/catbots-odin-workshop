package workshop_server

import "core:mem"

@(private = "file")
M1_STARTER :: `package main

import "core:fmt"

main :: proc() {
	fmt.println("Meow! Catbot is awake!")
}
`

@(private = "file")
M1_DARE_GO_FUNC :: `package main

import "core:fmt"

func main() {
	fmt.println("Meow! Catbot is awake!")
}
`

@(private = "file")
M1_DARE_WHISPER :: `package main

import "core:fmt"

main :: proc() {
	fmt.println("")
}
`

@(private = "file")
M1_DARE_MEGA :: `package main

import "core:fmt"

main :: proc() {
	fmt.println("MEOW! CATBOT IS WIDE AWAKE ACROSS THE ENTIRE BRASS WORKSHOP STREET!")
	fmt.println("Waking every gear, vacuum tube, and brass desk lamp!")
	fmt.println("Let's build something wonderful in Odin!")
}
`

@(private = "file")
M2_STARTER :: `package main

BASE_BOOST :: f32(25.0)

compute_charge :: proc() -> (fuel: int, coins: int, charge: f32) {
	empty_cubby: int
	fuel = 8 + empty_cubby
	coins = 6
	total := fuel + coins
	scale: f32 = 4.5
	charge = BASE_BOOST + f32(total) * scale
	return fuel, coins, charge
}
`

@(private = "file")
M2_SOLUTION :: `package main

BASE_BOOST :: f32(25.0)

compute_charge :: proc() -> (fuel: int, coins: int, charge: f32) {
	empty_cubby: int
	fuel = 14 + empty_cubby
	coins = 8
	total := fuel + coins
	scale: f32 = 4.5
	charge = BASE_BOOST + f32(total) * scale
	return fuel, coins, charge
}
`

@(private = "file")
M2_DARE_CAST_BUG :: `package main

BASE_BOOST :: f32(25.0)

compute_charge :: proc() -> (fuel: int, coins: int, charge: f32) {
	fuel = 14
	coins = 8
	total := fuel + coins
	scale: f32 = 4.5
	charge = BASE_BOOST + total * scale
	return fuel, coins, charge
}
`

@(private = "file")
M2_DARE_FROST :: `package main

BASE_BOOST :: f32(25.0)

compute_charge :: proc() -> (fuel: int, coins: int, charge: f32) {
	fuel = -10
	coins = 4
	total := fuel + coins
	scale: f32 = 4.5
	charge = BASE_BOOST + f32(total) * scale
	return fuel, coins, charge
}
`

@(private = "file")
M2_DARE_OVERFLOW :: `package main

BASE_BOOST :: f32(25.0)

compute_charge :: proc() -> (fuel: int, coins: int, charge: f32) {
	fuel = 25000
	coins = 8
	total := fuel + coins
	scale: f32 = 4.5
	charge = BASE_BOOST + f32(total) * scale
	return fuel, coins, charge
}
`

@(private = "file")
M3_STARTER :: `package main

speed_tier :: proc(speed: int) -> int {
	switch speed {
	case 0 ..< 40:
		return 0
	case 40 ..= 140:
		return 1
	case:
		return 2
	}
}

sort_conveyor :: proc(speeds: []int) -> (slow, cruise, turbo, steps: int) {
	for i in 0 ..< len(speeds) - 1 {
		steps += 1
		switch speed_tier(speeds[i]) {
		case 0:
			slow += 1
		case 1:
			cruise += 1
		case:
			turbo += 1
		}
	}
	return slow, cruise, turbo, steps
}
`

@(private = "file")
M3_SOLUTION :: `package main

speed_tier :: proc(speed: int) -> int {
	switch speed {
	case 0 ..< 40:
		return 0
	case 40 ..= 140:
		return 1
	case:
		return 2
	}
}

sort_conveyor :: proc(speeds: []int) -> (slow, cruise, turbo, steps: int) {
	for i in 0 ..< len(speeds) {
		steps += 1
		switch speed_tier(speeds[i]) {
		case 0:
			slow += 1
		case 1:
			cruise += 1
		case:
			turbo += 1
		}
	}
	return slow, cruise, turbo, steps
}
`

@(private = "file")
M3_DARE_INFINITE :: `package main

speed_tier :: proc(speed: int) -> int {
	return 0
}

sort_conveyor :: proc(speeds: []int) -> (slow, cruise, turbo, steps: int) {
	for {
		steps += 1
	}
	return slow, cruise, turbo, steps
}
`

@(private = "file")
M3_DARE_ZERO :: `package main

speed_tier :: proc(speed: int) -> int {
	return 0
}

sort_conveyor :: proc(speeds: []int) -> (slow, cruise, turbo, steps: int) {
	return 0, 0, 0, 0
}
`

@(private = "file")
M4_STARTER :: `package main

import "core:fmt"

heal :: proc(c: Cat) {
	photocopy := c
	photocopy.hp = photocopy.max_hp
}

main :: proc() {
	heal(cat)
	fmt.printfln("Catbot HP: %d/%d", cat.hp, cat.max_hp)
}
`

@(private = "file")
M4_SOLUTION :: `package main

import "core:fmt"

heal :: proc(c: ^Cat) {
	c.hp = c.max_hp
}

main :: proc() {
	heal(&cat)
	fmt.printfln("Catbot HP: %d/%d", cat.hp, cat.max_hp)
}
`

@(private = "file")
M4_DARE_SUPER :: `package main

import "core:fmt"

heal :: proc(c: ^Cat) {
	c.hp = 99
}

main :: proc() {
	heal(&cat)
	fmt.printfln("Catbot HP: %d/%d", cat.hp, cat.max_hp)
}
`

@(private = "file")
M4_DARE_SNOOZE :: `package main

import "core:fmt"

heal :: proc(c: ^Cat) {
	c.hp = 0
}

main :: proc() {
	heal(&cat)
	fmt.printfln("Catbot HP: %d/%d", cat.hp, cat.max_hp)
}
`

@(private = "file")
M5_STARTER :: `package main

import "core:fmt"

collect_coins :: proc(cat_x: f32, coins: []Coin) -> (score: int, label: cstring) {
	for coin in coins {
		copy_coin := coin
		if !copy_coin.collected && copy_coin.x <= cat_x + 40 {
			copy_coin.collected = true
			score += COIN_VALUE[copy_coin.kind]
		}
	}
	label = fmt.ctprintf("SCORE: %d", score)
	return score, label
}
`

@(private = "file")
M5_SOLUTION :: `package main

import "core:fmt"

collect_coins :: proc(cat_x: f32, coins: []Coin) -> (score: int, label: cstring) {
	for &coin in coins {
		if !coin.collected && coin.x <= cat_x + 40 {
			coin.collected = true
			score += COIN_VALUE[coin.kind]
		}
	}
	label = fmt.ctprintf("SCORE: %d", score)
	return score, label
}
`

@(private = "file")
M6_STARTER :: `package main

import "core:encoding/json"
import "core:mem"
import "core:os"

archive_crates :: proc(path: string, alloc: mem.Allocator) -> (report: Crate_Report, err: Crate_Error) {
	crates := make([dynamic]int, 0, 8, alloc)
	weights := make(map[string]int, 8, alloc)
	weights["brass"] = 12
	weights["copper"] = 7

	append(&crates, weights["brass"] or_else 0)
	append(&crates, weights["copper"] or_else 0)
	append(&crates, weights["tin"] or_else 5)

	tag := "outer"
	{
		defer tag = "inner_first"
	}

	total := 0
	for w in crates {
		total += w
	}

	report = Crate_Report{count = len(crates), total_weight = total, defer_tag = tag}
	bytes := json.marshal(report, {}, context.temp_allocator) or_return
	os.write_entire_file(path, bytes) or_return
	_ = os.read_entire_file(path, context.temp_allocator) or_return
	return report, nil
}
`

@(private = "file")
M6_SOLUTION :: `package main

import "core:encoding/json"
import "core:mem"
import "core:os"

archive_crates :: proc(path: string, alloc: mem.Allocator) -> (report: Crate_Report, err: Crate_Error) {
	crates := make([dynamic]int, 0, 8, alloc)
	defer delete(crates)

	weights := make(map[string]int, 8, alloc)
	defer delete(weights)
	weights["brass"] = 12
	weights["copper"] = 7

	append(&crates, weights["brass"] or_else 0)
	append(&crates, weights["copper"] or_else 0)
	append(&crates, weights["tin"] or_else 5)

	tag := "outer"
	{
		defer tag = "inner_first"
	}

	total := 0
	for w in crates {
		total += w
	}

	report = Crate_Report{count = len(crates), total_weight = total, defer_tag = tag}
	defer free_all(context.temp_allocator)
	bytes := json.marshal(report, {}, context.temp_allocator) or_return
	os.write_entire_file(path, bytes) or_return
	_ = os.read_entire_file(path, context.temp_allocator) or_return
	return report, nil
}
`

@(private = "file")
M7_STARTER :: `package main

import rl "vendor:raylib"

main :: proc() {
	rl.InitWindow(960, 540, "Catbot's Brass Workshop")

	for !rl.WindowShouldClose() {
		rl.BeginDrawing()
		rl.ClearBackground(rl.Color{23, 18, 26, 255})
		rl.EndDrawing()
	}
}
`

@(private = "file")
M7_SOLUTION :: `package main

import rl "vendor:raylib"

main :: proc() {
	rl.InitWindow(960, 540, "Catbot's Brass Workshop")
	defer rl.CloseWindow()

	for !rl.WindowShouldClose() {
		rl.BeginDrawing()
		rl.ClearBackground(rl.Color{23, 18, 26, 255})
		rl.EndDrawing()
	}
}
`

@(private = "file")
M8_STARTER :: `package main

import rl "vendor:raylib"

JUMP_VEL :: f32(-220.0)
GRAVITY  :: f32(980.0)

step_jump :: proc(y, vy: ^f32, raw_dt: f32, jump_pressed: bool) {
	dt := min(raw_dt, 0.05)
	if jump_pressed || rl.IsKeyPressed(.SPACE) {
		vy^ = JUMP_VEL
	}
	vy^ += GRAVITY * dt
	y^ += vy^ * dt
}
`

@(private = "file")
M8_SOLUTION :: `package main

import rl "vendor:raylib"

JUMP_VEL :: f32(-420.0)
GRAVITY  :: f32(980.0)

step_jump :: proc(y, vy: ^f32, raw_dt: f32, jump_pressed: bool) {
	dt := min(raw_dt, 0.05)
	if jump_pressed || rl.IsKeyPressed(.SPACE) {
		vy^ = JUMP_VEL
	}
	vy^ += GRAVITY * dt
	y^ += vy^ * dt
}
`

@(private = "file")
M8_DARE_LAMP_BONK :: `package main

import rl "vendor:raylib"

JUMP_VEL :: f32(-1500.0)
GRAVITY  :: f32(980.0)

step_jump :: proc(y, vy: ^f32, raw_dt: f32, jump_pressed: bool) {
	dt := min(raw_dt, 0.05)
	if jump_pressed || rl.IsKeyPressed(.SPACE) {
		vy^ = JUMP_VEL
	}
	vy^ += GRAVITY * dt
	y^ += vy^ * dt
}
`

@(private = "file")
M8_DARE_SQUASH :: `package main

import rl "vendor:raylib"

JUMP_VEL :: f32(300.0)
GRAVITY  :: f32(980.0)

step_jump :: proc(y, vy: ^f32, raw_dt: f32, jump_pressed: bool) {
	dt := min(raw_dt, 0.05)
	if jump_pressed || rl.IsKeyPressed(.SPACE) {
		vy^ = JUMP_VEL
	}
	vy^ += GRAVITY * dt
	y^ += vy^ * dt
}
`

@(private = "file")
M8_DARE_ZERO_G :: `package main

import rl "vendor:raylib"

JUMP_VEL :: f32(-380.0)
GRAVITY  :: f32(0.0)

step_jump :: proc(y, vy: ^f32, raw_dt: f32, jump_pressed: bool) {
	dt := min(raw_dt, 0.05)
	if jump_pressed || rl.IsKeyPressed(.SPACE) {
		vy^ = JUMP_VEL
	}
	vy^ += GRAVITY * dt
	y^ += vy^ * dt
}
`

@(private = "file")
M8_DARE_LEAD :: `package main

import rl "vendor:raylib"

JUMP_VEL :: f32(-380.0)
GRAVITY  :: f32(3000.0)

step_jump :: proc(y, vy: ^f32, raw_dt: f32, jump_pressed: bool) {
	dt := min(raw_dt, 0.05)
	if jump_pressed || rl.IsKeyPressed(.SPACE) {
		vy^ = JUMP_VEL
	}
	vy^ += GRAVITY * dt
	y^ += vy^ * dt
}
`

@(private = "file")
M9_STARTER :: `package main

import rl "vendor:raylib"

draw_catbot_sprite :: proc(sheet: rl.Texture2D, frame, row: int, pos: rl.Vector2, facing_left: bool) {
	_ = facing_left
	src := rl.Rectangle{f32(frame * 32), f32(row * 32), 32, 32}
	dst := rl.Rectangle{pos.x, pos.y, 48, 48}
	origin := rl.Vector2{24, 48}
	rl.DrawTexturePro(sheet, src, dst, origin, 0, rl.WHITE)
}
`

@(private = "file")
M9_SOLUTION :: `package main

import rl "vendor:raylib"

draw_catbot_sprite :: proc(sheet: rl.Texture2D, frame, row: int, pos: rl.Vector2, facing_left: bool) {
	flip: f32 = facing_left ? -1 : 1
	src := rl.Rectangle{f32(frame * 32), f32(row * 32), 32 * flip, 32}
	dst := rl.Rectangle{pos.x, pos.y, 48, 48}
	origin := rl.Vector2{24, 48}
	rl.DrawTexturePro(sheet, src, dst, origin, 0, rl.WHITE)
}
`

@(private = "file")
M9_DARE_GIANT :: `package main

import rl "vendor:raylib"

draw_catbot_sprite :: proc(sheet: rl.Texture2D, frame, row: int, pos: rl.Vector2, facing_left: bool) {
	flip: f32 = facing_left ? -1 : 1
	src := rl.Rectangle{f32(frame * 32), f32(row * 32), 32 * flip, 32}
	dst := rl.Rectangle{pos.x, pos.y, 320, 320}
	origin := rl.Vector2{160, 320}
	rl.DrawTexturePro(sheet, src, dst, origin, 0, rl.WHITE)
}
`

@(private = "file")
M10_STARTER :: `package main

import rl "vendor:raylib"

make_workshop_camera :: proc() -> rl.Camera2D {
	return rl.Camera2D{
		offset = {480, 270},
		target = {480, 270},
		zoom   = 1.0,
	}
}

erase_platforms_at :: proc(plats: ^[dynamic]Rect, cam: rl.Camera2D, mouse_screen: rl.Vector2) -> int {
	pt := rl.GetScreenToWorld2D(mouse_screen, cam)
	removed := 0
	for i := 0; i < len(plats); i += 1 {
		p := plats[i]
		if pt.x >= p.x && pt.x <= p.x + p.w && pt.y >= p.y && pt.y <= p.y + p.h {
			unordered_remove(plats, i)
			removed += 1
		}
	}
	return removed
}
`

@(private = "file")
M10_SOLUTION :: `package main

import rl "vendor:raylib"

make_workshop_camera :: proc() -> rl.Camera2D {
	return rl.Camera2D{
		offset = {480, 270},
		target = {480, 270},
		zoom   = 1.0,
	}
}

erase_platforms_at :: proc(plats: ^[dynamic]Rect, cam: rl.Camera2D, mouse_screen: rl.Vector2) -> int {
	pt := rl.GetScreenToWorld2D(mouse_screen, cam)
	removed := 0
	#reverse for p, i in plats {
		if pt.x >= p.x && pt.x <= p.x + p.w && pt.y >= p.y && pt.y <= p.y + p.h {
			unordered_remove(plats, i)
			removed += 1
		}
	}
	return removed
}
`

@(private = "file")
M10_DARE_MICROSCOPE :: `package main

import rl "vendor:raylib"

make_workshop_camera :: proc() -> rl.Camera2D {
	return rl.Camera2D{
		offset = {480, 270},
		target = {480, 270},
		zoom   = 4.5,
	}
}

erase_platforms_at :: proc(plats: ^[dynamic]Rect, cam: rl.Camera2D, mouse_screen: rl.Vector2) -> int {
	pt := rl.GetScreenToWorld2D(mouse_screen, cam)
	removed := 0
	#reverse for p, i in plats {
		if pt.x >= p.x && pt.x <= p.x + p.w && pt.y >= p.y && pt.y <= p.y + p.h {
			unordered_remove(plats, i)
			removed += 1
		}
	}
	return removed
}
`

@(private = "file")
M11_STARTER :: `package main

import "core:mem/virtual"

build_workshop_frame :: proc(tile_count: int) -> int {
	tiles := make([]int, tile_count, context.allocator)
	scratch := make([]byte, 128, context.temp_allocator)
	for i in 0 ..< tile_count {
		tiles[i] = i * 2
	}
	scratch[0] = u8(tile_count & 0xFF)
	_ = virtual.Arena{}
	return len(tiles)
}
`

@(private = "file")
M11_SOLUTION :: `package main

import "core:mem/virtual"

build_workshop_frame :: proc(tile_count: int) -> int {
	arena: virtual.Arena
	if err := virtual.arena_init_growing(&arena); err != nil {
		return 0
	}
	defer virtual.arena_destroy(&arena)

	arena_alloc := virtual.arena_allocator(&arena)
	tiles := make([]int, tile_count, arena_alloc)
	for i in 0 ..< tile_count {
		tiles[i] = i * 2
	}

	defer free_all(context.temp_allocator)
	scratch := make([]byte, 128, context.temp_allocator)
	scratch[0] = u8(tile_count & 0xFF)
	return len(tiles)
}
`

@(private = "file")
M12_STARTER :: `package main

screen_name :: proc(s: Game_Screen) -> string {
	switch _ in s {
	case Screen_Title:
		return "TITLE"
	case Screen_Playing:
		return "PLAYING"
	case Screen_Victory:
		return "VICTORY"
	}
	return ""
}

resolve_drone :: proc(w: ^Finale_World, h: Entity_Handle) -> (slot: u32, ok: bool) {
	if h.idx >= w.drone_count {
		return 0, false
	}
	if !w.drones[h.idx].alive {
		return 0, false
	}
	return h.idx, true
}

emit_sparks :: proc(w: ^Finale_World, count: int) -> int {
	for i in 0 ..< count {
		if w.spark_count >= MAX_SPARKS {
			break
		}
		w.sparks[w.spark_count] = Spark{x = f32(i * 4), y = 120, life = 0.5, active = true}
		w.spark_count += 1
	}
	return w.spark_count
}
`

@(private = "file")
M12_SOLUTION :: `package main

screen_name :: proc(s: Game_Screen) -> string {
	switch _ in s {
	case Screen_Title:
		return "TITLE"
	case Screen_Playing:
		return "PLAYING"
	case Screen_Victory:
		return "VICTORY"
	}
	return ""
}

resolve_drone :: proc(w: ^Finale_World, h: Entity_Handle) -> (slot: u32, ok: bool) {
	if h.idx >= w.drone_count {
		return 0, false
	}
	if !w.drones[h.idx].alive || w.drones[h.idx].gen != h.gen {
		return 0, false
	}
	return h.idx, true
}

emit_sparks :: proc(w: ^Finale_World, count: int) -> int {
	for i in 0 ..< count {
		if w.spark_count >= MAX_SPARKS {
			break
		}
		w.sparks[w.spark_count] = Spark{x = f32(i * 4), y = 120, life = 0.5, active = true}
		w.spark_count += 1
	}
	return w.spark_count
}
`

@(private = "file")
M9_SOURCE_DIVE_EXCERPT :: `// From vendor/raylib/raylib.odin (Raylib v6.2 bundled with Odin):
Rectangle :: struct {
	x:      f32, // Rectangle top-left corner position x
	y:      f32, // Rectangle top-left corner position y
	width:  f32, // Rectangle width
	height: f32, // Rectangle height
}

DrawTexturePro :: proc(
	texture:  Texture2D,
	srcrec:   Rectangle, // negative width flips sprite horizontally!
	dstrec:   Rectangle, // on-screen position & scale
	origin:   Vector2,   // pivot relative to dstrec
	rotation: f32,
	tint:     Color,
) ---`

@(rodata)
MISSIONS_ACT1_2 := [12]Mission_Spec{
	{
		id            = "m1-wake",
		number        = 1,
		act           = 1,
		title         = "Wake Up, Catbot!",
		subtitle      = "Your first real Odin program from line 0",
		badge         = "ACT I · M1",
		file_name     = "main.odin",
		minutes       = 8,
		harness_mode  = .Standalone_Main,
		toy_kind      = "wake_bench",
		uses_mock_rl  = false,
		can_launch_rl = false,
		goal_summary  = "Catbot is asleep — click RUN now to wake Catbot, or switch to 2 Edit & Run to customize the `fmt.println(...)` message first.",
		stage_hint    = "Catbot is snoozing — click any bench toy to inspect, or click RUN to wake Catbot!",
		starter_code  = M1_STARTER,
		solution_code = M1_STARTER,
		lines         = {
			{1, `package main`, "folder_crate", "`package main` groups EVERY `.odin` file in the same folder into one shared runnable program scope — sibling files automatically share each other's types and procedures with zero `#include` headers!", "Like Go's `package main` — all `.odin` files in a folder compile together as one package."},
			{3, `import "core:fmt"`, "cassette_deck", "`import` loads Odin's built-in `core:fmt` formatting library so you can print text (`string`) to Catbot's brass desk speaker.", "Like `import \"fmt\"` in Go or using `console.log` in JS."},
			{5, `main :: proc() {`, "windup_key", "`main :: proc()` is the single entry point Odin runs when an app starts! `::` binds a permanent compile-time name, `proc` means procedure (function), empty `()` takes zero inputs, and omitting `->` means no return value.", "Unlike Go's `func main()` or JS `function main()`, Odin writes `name :: proc()`."},
			{6, `	fmt.println("Meow! Catbot is awake!")`, "desk_speaker", "Calls `fmt.println(...)` to print a double-quoted `string` to output. Click Edit Code -> to customize the greeting, or press RUN right now!", "Try editing the message or printing 3 lines to rattle the overhead lamp!"},
		},
		dares         = {
			{id = "go_func", label = "Try Go `func` Bug", code = M1_DARE_GO_FUNC, hint = "See Odin's real compiler explain `main :: proc()` vs Go's `func main()`."},
			{id = "whisper", label = "Try Empty Whisper", code = M1_DARE_WHISPER, hint = "Print an empty string to hear Catbot peep softly."},
			{id = "megaphone", label = "Try Megaphone Blast", code = M1_DARE_MEGA, hint = "Print 3 big lines to rattle the overhead brass desk lamp!"},
		},
		beat          = Level_Beat{
			id                  = "m1-wake",
			kind                = "teach",
			intended_difficulty = 1,
			rules               = {"K1"},
			new_concepts        = {"package main & import", "main :: proc()"},
			goal                = "Inspect the 4 bench parts and run any valid Odin program printing a non-empty greeting.",
			minutes             = 8,
		},
	},
	{
		id            = "m2-cubbies",
		number        = 2,
		act           = 1,
		title         = "Wooden RAM Cubbies",
		subtitle      = "Constants `::`, variables `:=`, explicit casts, and zero-init",
		badge         = "ACT I · M2",
		file_name     = "cubbies.odin",
		minutes       = 10,
		harness_mode  = .Tracking_Harness,
		toy_kind      = "ram_cubbies",
		uses_mock_rl  = false,
		can_launch_rl = false,
		goal_summary     = "Battery at 88/100 — read 1 Discover, then switch to 2 Edit & Run and raise fuel, coins, or scale to 100+.",
		stage_hint       = "Battery is 88/100 (needs 100+) — read 1 Discover, then raise fuel/coins/scale in 2 Edit & Run!",
		raw_harness_main = HARNESS_M2_MAIN,
		harness_note     = "Why no main here? Both cubbies.odin and sibling bench_main.odin declare package main in the same folder, so Odin compiles them together and starts at bench_main.odin's main :: proc(), which calls your compute_charge()!",
		starter_code     = M2_STARTER,
		solution_code    = M2_SOLUTION,
		lines            = {
			{1, `package main`, "brass_tag", "`package main` compiles `cubbies.odin` together with sibling `bench_main.odin` in the same folder! That's why `main :: proc()` isn't written here — click **Harness (`T`)** to inspect `bench_main.odin`'s `main :: proc()` calling `compute_charge()`.", "Odin compiles every `.odin` file in a folder as one shared package — zero `#include` headers."},
			{3, `BASE_BOOST :: f32(25.0)`, "brass_tag", "Binding form #1: `::` defines a permanent compile-time constant baked into the program. `f32(25.0)` makes `25.0` an `f32` (32-bit decimal number) — valid inputs are decimals like `25.0`, `4.5`, or `-12.5`.", "All 4 Odin binding forms live in this file: `::` constant, `:=` inferred var, `: Type` typed var, `=` assign."},
			{5, `compute_charge :: proc() -> (fuel: int, coins: int, charge: f32) {`, "brass_tag", "`proc` defines a procedure: inputs go in `()` (empty here; `(a: int)` when taking params) and outputs follow `->` (unnamed `-> int` for one value, or named multi-return `-> (...)` here). Named returns are pre-declared locals starting at `0`, and sibling `bench_main.odin`'s `main :: proc()` calls this directly (press `T`)!", "Unlike `main :: proc()` with empty `()` and no `->`, `compute_charge` returns 3 named outputs."},
			{6, `	empty_cubby: int`, "zero_cubby", "Binding form #3: a single colon `:` declares a variable with explicit type (`int` = whole numbers like `0`, `8`, `14`). With no `=`, Odin guarantees `zero-init`: `empty_cubby` starts at `0`, never random RAM garbage!", "Unlike C/C++, Odin guarantees zero-initialization by default."},
			{7, `	fuel = 8 + empty_cubby`, "zero_cubby", "Binding form #4: assigns `8 + 0` into `fuel` using plain `=` (no `:=`) because `fuel: int` was already declared as a named return variable in the signature! Try raising `8` to `14` in 2 Edit & Run to charge the battery past 100.", "Using `:=` here would error because `fuel` is already declared in `-> (...)`."},
			{8, `	coins = 6`, "zero_cubby", "Assigns `6` into named return variable `coins` with plain `=`. Right now `fuel + coins = 14`, giving only `88.0 / 100` charge — raise `coins` (e.g. `8`) or `fuel` in 2 Edit & Run!", "Any non-negative `int` values that bring `charge >= 100.0` will pass."},
			{9, `	total := fuel + coins`, "zero_cubby", "Binding form #2: `:=` declares a new runtime variable and infers its type (`int`) from `fuel + coins`! Together you now know all 4 forms: `::` constant, `:=` inferred var, `: Type` / `: Type = val` typed var, and `=` assign.", "`:=` is shorthand for `: Type =` whenever the right-hand side already has the exact type you want."},
			{10, `	scale: f32 = 4.5`, "float_cubby", "Uses `: Type = val` to declare a runtime variable with exact type `f32` (32-bit float used in games and Raylib) and starting value `4.5`. You can also raise `scale` (e.g. `6.0`) to clear `100.0`.", "`:= 4.5` would infer `f64`, so write `: f32 =` when you need exact 32-bit float precision."},
			{11, `	charge = BASE_BOOST + f32(total) * scale`, "caliper_gauge", "Odin NEVER silently mixes `int` whole numbers with `f32` decimals! Wrapping `total` in an explicit `f32(...)` cast converts the `int` sum into an `f32` decimal before multiplying by `scale`.", "Prevents hidden precision bugs common in JS and C."},
			{12, `	return fuel, coins, charge`, "caliper_gauge", "`return` hands all 3 values back to `bench_main.odin`'s `main :: proc()` (`25 + (8+6)*4.5 = 88.0`). With named returns, Odin also allows bare `return`, though listing values stays crystal clear — click Edit Code -> to reach `100.0`!", "Odin procedures natively return multiple values without wrapper structs."},
		},
		dares         = {
			{id = "cast_bug", label = "Try Missing `f32()` Cast", code = M2_DARE_CAST_BUG, hint = "Remove `f32(...)` to see Odin catch implicit numeric conversion."},
			{id = "frost", label = "Try Negative Fuel (-10)", code = M2_DARE_FROST, hint = "Freeze the wooden RAM cubbies with sub-zero fuel!"},
			{id = "overflow", label = "Try Huge Fuel (25000)", code = M2_DARE_OVERFLOW, hint = "Pop the brass cubby latch with 25,000 fuel!"},
		},
		beat          = Level_Beat{
			id                  = "m2-cubbies",
			kind                = "teach",
			intended_difficulty = 1,
			rules               = {"K1", "K2"},
			new_concepts        = {":: vs := & zero-init", "explicit f32() casts"},
			goal                = "Use explicit `f32()` casts and reach launch charge >= 100.0 with non-negative values.",
			minutes             = 10,
		},
	},
	{
		id            = "m3-conveyor",
		number        = 3,
		act           = 1,
		title         = "The Brass Gear Conveyor",
		subtitle      = "Half-open `0 ..< n` loops, range `switch`, and steam governor",
		badge         = "ACT I · M3",
		file_name     = "conveyor.odin",
		minutes       = 10,
		harness_mode  = .Tracking_Harness,
		toy_kind      = "gear_conveyor",
		uses_mock_rl  = false,
		can_launch_rl = false,
		goal_summary     = "Gear #5 (210) is getting skipped — in 2 Edit & Run, remove `- 1` from `for i in 0 ..< len(speeds) - 1`, then click RUN.",
		stage_hint       = "Last gear (210) is skipped — remove - 1 from the loop in 2 Edit & Run, then click RUN!",
		raw_harness_main = HARNESS_M3_MAIN,
		harness_note     = "Sibling bench_main.odin defines main :: proc(), builds a 5-gear array, and slices it (`sample[:]`) into your sort_conveyor() — press T anytime to inspect it.",
		starter_code     = M3_STARTER,
		solution_code    = M3_SOLUTION,
		lines            = {
			{3, `speed_tier :: proc(speed: int) -> int {`, "bin_gate", "`speed_tier` is a `proc` taking one parameter `(speed: int)` and returning a single unnamed value `-> int` (`0` = Slow, `1` = Cruise, `2` = Turbo) — no parentheses needed around a single unnamed return type.", "Compare unnamed `-> int` here with named multi-return `-> (...)` in M2 and `sort_conveyor` below."},
			{4, `	switch speed {`, "bin_gate", "`switch` checks `speed` against each `case` branch in order and stops automatically when one matches — zero accidental C fallthrough!", "An empty `case:` at the bottom acts as the default catch-all branch."},
			{5, `	case 0 ..< 40:`, "slow_bin", "Half-open range `0 ..< 40` matches whole numbers from `0` up through `39`, stopping right BEFORE `40`. Valid Slow inputs: `0..39`.", "Clear `..<` boundary syntax prevents overlapping edges with `40`."},
			{7, `	case 40 ..= 140:`, "cruise_bin", "Inclusive range `40 ..= 140` matches BOTH endpoints — every whole number from `40` through `140` inclusive.", "Pair `..<` (exclusive) and `..=` (inclusive) to partition ranges cleanly."},
			{9, `	case:`, "bin_gate", "An empty `case:` acts as Odin's `default` branch — any gear speed above `140` (like `210`) lands here and returns `2` (Turbo).", "No `default:` keyword needed; `case:` handles every remaining value."},
			{14, `sort_conveyor :: proc(speeds: []int) -> (slow, cruise, turbo, steps: int) {`, "belt_gear", "`speeds: []int` is a slice view `{pointer, len}` over any `int` array without copying it. Grouped named returns `(slow, cruise, turbo, steps: int)` share one `int` type and all start zero-initialized at `0`.", "Writing `a, b, c: int` shares one type across grouped parameters or named returns."},
			{15, `	for i in 0 ..< len(speeds) - 1 {`, "belt_gear", "Bug alert! Built-in `len(speeds)` returns the slice length (`5`). Because `0 ..< n` already stops BEFORE `n`, subtracting `1` skips gear #5 (`210`)! Change this to `for i in 0 ..< len(speeds) {`.", "Odin has only one loop keyword (`for`) — no separate `while` or `foreach`."},
			{16, `		steps += 1`, "belt_gear", "`+=` is Odin's compound addition operator (`steps = steps + 1`). Note that Odin intentionally has NO `++` or `--` operators — always write `+= 1` or `-= 1`!", "Removing `++`/`--` eliminates C's pre- vs post-increment ambiguity."},
			{17, `		switch speed_tier(speeds[i]) {`, "bin_gate", "Indexes element `i` from the `[]int` slice (`speeds[i]`), passes it to `speed_tier(...)`, and switches on the returned `int` tier (`0`, `1`, or catch-all `case:`).", "Slice indexing is bounds-checked in debug builds so out-of-range indices fail fast."},
		},
		dares         = {
			{id = "infinite", label = "Try Infinite Loop (`for {}`)", code = M3_DARE_INFINITE, hint = "Trip the 2.5-second Brass Steam Governor safely!"},
			{id = "zero", label = "Try 0 Belt Steps", code = M3_DARE_ZERO, hint = "See the quiet dust-mote conveyor when 0 steps execute."},
		},
		beat          = Level_Beat{
			id                  = "m3-conveyor",
			kind                = "practise",
			intended_difficulty = 2,
			rules               = {"K2", "K3"},
			new_concepts        = {"for i in 0..<n", "switch ranges ..< / ..="},
			goal                = "Fix the off-by-one loop bound so all 5 gears sort into Slow, Cruise, and Turbo.",
			minutes             = 10,
		},
	},
	{
		id            = "m4-wire",
		number        = 4,
		act           = 1,
		title         = "Photocopy vs. Brass Wire",
		subtitle      = "Pointers `^T`, address-of `&x`, and auto-deref `c.hp`",
		badge         = "ACT I · M4",
		file_name     = "wire.odin",
		minutes       = 12,
		harness_mode  = .Bench_State_Fini,
		toy_kind      = "photocopy_wire",
		uses_mock_rl  = false,
		can_launch_rl = false,
		goal_summary   = "Catbot is stuck at 1/3 HP (healing a paper copy) — in 2 Edit & Run, change `c: Cat` to `c: ^Cat`, set `c.hp = c.max_hp`, call `heal(&cat)`, then RUN.",
		stage_hint     = "Catbot is stuck at 1/3 HP — wire c: ^Cat and heal(&cat) in 2 Edit & Run, then RUN!",
		provided_types = HARNESS_M4_STATE,
		harness_note   = "Sibling bench_state.odin defines the `Cat :: struct` and package-level `cat` variable in the same `package main` folder — press T to inspect it while keeping your own `main :: proc()` here.",
		starter_code   = M4_STARTER,
		solution_code  = M4_SOLUTION,
		lines          = {
			{1, `package main`, "wire_jack", "`package main` shares scope with sibling `bench_state.odin`, which declares `Cat :: struct` and `cat` (press **Harness (`T`)** to view!). Your file still owns `main :: proc()`.", "Any `.odin` file in the same package folder can read types and globals declared in sibling files."},
			{5, `heal :: proc(c: Cat) {`, "photocopier", "Passing `c: Cat` by value hands `heal` a read-only photocopy of the `Cat` `struct` (from `bench_state.odin`, press `T`)! Change the parameter to a pointer `c: ^Cat` so `heal` wires directly to the real Catbot.", "Odin puts the caret BEFORE the type (`^Cat`) instead of C/Go `*Cat`."},
			{6, `	photocopy := c`, "heart_meter", "`:=` creates a throwaway local copy (`photocopy`) on the stack. Delete the `photocopy` lines and write `c.hp = c.max_hp` once `c` is a `^Cat`!", "Odin auto-dereferences struct pointers: `c.hp` works on `^Cat` with a plain dot (no `c->hp`!)."},
			{7, `	photocopy.hp = photocopy.max_hp`, "photocopier", "Dot syntax (`struct.field`) accesses fields on a `struct`. This heals only the temporary `photocopy` — the moment `heal` returns, the paper copy is tossed and the real `cat` stays at `1/3` HP!", "Click RUN once to watch the photocopier comedy, then fix it with `c: ^Cat`."},
			{10, `main :: proc() {`, "wire_jack", "Here your file defines the program's `main :: proc()` entry point directly, calling `heal` on the `cat` variable provided by sibling `bench_state.odin`.", "Open **Harness (`T`)** to inspect `Cat` and `cat`'s starting fields (`hp = 1, max_hp = 3`)."},
			{11, `	heal(cat)`, "wire_jack", "Right now `heal(cat)` sends a value copy. Change it to `heal(&cat)` — the `&x` address-of operator clips a live brass wire onto the real `cat` variable on the bench!", "`&cat` produces a `^Cat` address matching `c: ^Cat` in `heal`."},
			{12, `	fmt.printfln("Catbot HP: %d/%d", cat.hp, cat.max_hp)`, "heart_meter", "Prints Catbot's real HP (`%d` = whole number). Click Edit Code -> to wire `c: ^Cat` and `heal(&cat)` so this reads `3/3`!", "Click Output after RUN to see the printed line alongside the bench reaction."},
		},
		dares          = {
			{id = "photocopy", label = "Run Photocopy Trap", code = M4_STARTER, hint = "Watch the photocopier heal a paper copy and toss it in the wastebasket!"},
			{id = "supercharged", label = "Try Supercharged (`hp = 99`)", code = M4_DARE_SUPER, hint = "Overcharge Catbot with 99 HP for orbiting brass halo hearts!"},
			{id = "snooze", label = "Try Power Down (`hp = 0`)", code = M4_DARE_SNOOZE, hint = "Put Catbot into cozy standby snooze mode."},
		},
		beat           = Level_Beat{
			id                  = "m4-wire",
			kind                = "teach",
			intended_difficulty = 2,
			rules               = {"K4"},
			new_concepts        = {"pointers ^T & &x", "auto-deref c.hp"},
			goal                = "Replace the value-copy photocopy trap so real `cat.hp` heals to 3/3.",
			minutes             = 12,
		},
	},
	{
		id               = "m5-slices",
		number           = 5,
		act              = 1,
		title            = "Coin Tray & Pointer Loops",
		subtitle         = "`struct`, `enum`, `[Enum]T`, `[]Coin`, `for &coin`, and `fmt.ctprintf`",
		badge            = "ACT I · M5",
		file_name        = "coins.odin",
		minutes          = 12,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "coin_tray",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		goal_summary     = "Real coins stay uncollected — in 2 Edit & Run, change `for coin in coins` to `for &coin in coins` (remove `copy_coin`) so `coin.collected = true` sticks, then RUN.",
		stage_hint       = "Real coins stay uncollected — switch to for &coin in coins in 2 Edit & Run, then RUN!",
		provided_types   = HARNESS_M5_STATE,
		raw_harness_main = HARNESS_M5_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Coin_Kind :: enum`, `COIN_VALUE` (`[Coin_Kind]int`), and `Coin :: struct`; sibling bench_main.odin defines `main :: proc()` and calls `collect_coins(...)` — press T to inspect both.",
		starter_code     = M5_STARTER,
		solution_code    = M5_SOLUTION,
		lines            = {
			{5, `collect_coins :: proc(cat_x: f32, coins: []Coin) -> (score: int, label: cstring) {`, "coin_tray", "`coins: []Coin` is a slice — a lightweight `{pointer, length}` window over the coin tray (no hidden copy). `Coin` (`struct`), `Coin_Kind` (`enum`), and `COIN_VALUE` live in `bench_state.odin` (press `T`).", "Slices pass cheaply by value without copying the underlying array."},
			{6, `	for coin in coins {`, "ghost_copy", "Bug alert! Plain `for coin in coins` yields read-only copies, so edits never touch the real tray. Switch this loop to `for &coin in coins {` so `&` gives a live pointer to each real coin!", "Odin's `for &item in slice` lets you mutate items in place with clean dot syntax (`coin.collected = true`)."},
			{7, `		copy_coin := coin`, "ghost_copy", "This makes an extra throwaway copy of each coin! Once the loop uses `for &coin in coins`, delete this line and use `coin` directly inside the `if` block.", "Mutating `copy_coin.collected` leaves the original `coins` slice untouched."},
			{8, `		if !copy_coin.collected && copy_coin.x <= cat_x + 40 {`, "coin_tray", "`if` runs the block when the condition is `true` (no parentheses required around conditions!). `!` is boolean NOT, and `&&` is short-circuit logical AND.", "Odin requires curly braces `{ ... }` on every `if` body — preventing dangling-else bugs."},
			{10, `			score += COIN_VALUE[copy_coin.kind]`, "enum_array", "`COIN_VALUE` is an enumerated lookup array `[Coin_Kind]int` (defined in `bench_state.odin`, press `T`) indexed safely by an `enum` variant (`.Copper`, `.Brass`, `.Gold`) — zero out-of-bounds bugs!", "Uniquely ergonomic Odin feature for lookup tables and animation sets."},
			{13, `	label = fmt.ctprintf("SCORE: %d", score)`, "hud_stamp", "`fmt.ctprintf` formats `%d` into a null-terminated `cstring` on `context.temp_allocator`, ready for C/Raylib `DrawText`! Click Edit Code -> to switch to `for &coin in coins` and press RUN.", "In `ctprintf`, `c` = `cstring` and `t` = `temp_allocator`."},
		},
		dares            = {
			{id = "ghosts", label = "Run Ghost Coins Bug", code = M5_STARTER, hint = "Watch ghost coin overlays leave the real brass tray uncollected!"},
		},
		beat             = Level_Beat{
			id                  = "m5-slices",
			kind                = "practise",
			intended_difficulty = 3,
			rules               = {"K4", "K5"},
			new_concepts        = {"for &item in slice", "[Enum]T & fmt.ctprintf"},
			goal                = "Mutate in-range coins directly via `for &coin in coins` and format the `cstring` HUD.",
			minutes             = 12,
		},
	},
	{
		id               = "m6-tubes",
		number           = 6,
		act              = 1,
		title            = "Vacuum Tubes & Zero Leaks",
		subtitle         = "`[dynamic]T`, `map`, lexical `defer`, `core:os` + JSON `or_return`, and `Tracking_Allocator`",
		badge            = "ACT I · M6",
		file_name        = "tubes.odin",
		minutes          = 15,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "vacuum_tubes",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		goal_summary     = "Memory tubes are leaking — in 2 Edit & Run, add `defer delete(crates)`, `defer delete(weights)`, and `defer free_all(context.temp_allocator)`, then RUN.",
		stage_hint       = "Memory is leaking — add defer delete(...) & free_all(context.temp_allocator), then RUN!",
		provided_types   = HARNESS_M6_STATE,
		raw_harness_main = HARNESS_M6_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Crate_Error :: union #shared_nil` and `Crate_Report`; sibling bench_main.odin wraps `context.allocator` and `context.temp_allocator` in dual `Tracking_Allocator`s before calling `archive_crates(...)` — press T to inspect.",
		starter_code     = M6_STARTER,
		solution_code    = M6_SOLUTION,
		lines            = {
			{7, `archive_crates :: proc(path: string, alloc: mem.Allocator) -> (report: Crate_Report, err: Crate_Error) {`, "tube_heap", "Accepts a file `path` (`string`) and explicit `alloc` memory allocator, returning `Crate_Report` (`struct`) and `Crate_Error` (`union #shared_nil` in `bench_state.odin`, press `T`) so `or_return` can forward file or JSON errors.", "Passing an explicit `mem.Allocator` lets callers swap in a leak tracker or arena."},
			{8, `	crates := make([dynamic]int, 0, 8, alloc)`, "tube_heap", "Allocates a growable `[dynamic]int` list (length `0`, capacity `8`) from `alloc`. Add `defer delete(crates)` right below so Odin frees it automatically when the proc exits!", "Explicit cleanup means zero garbage-collector frame-rate stutters in games."},
			{9, `	weights := make(map[string]int, 8, alloc)`, "tube_map", "Allocates a `map[string]int` hash table storing string keys -> `int` weights. Add `defer delete(weights)` right below so this map never leaks!", "Pair every `make(...)` with its matching `defer delete(...)` on the next line."},
			{13, `	append(&crates, weights["brass"] or_else 0)`, "tube_map", "`append(&crates, ...)` grows the dynamic list via pointer `&crates`, while `or_else 0` safely supplies a default fallback if a map key is missing (like `weights[\"tin\"]` below).", "Modern Odin uses `or_else` instead of verbose two-line comma-ok lookups."},
			{19, `		defer tag = "inner_first"`, "trapdoor", "Odin's `defer` is LEXICAL — it runs at the end of the nearest `{ ... }` block (NOT the whole procedure like Go!), so `tag` flips to `\"inner_first\"` immediately when this inner block closes.", "Great for closing scoped locks or releasing scratch buffers early."},
			{27, `	report = Crate_Report{count = len(crates), total_weight = total, defer_tag = tag}`, "json_tube", "Constructs a `Crate_Report` struct literal using named fields (`field = value`). Any omitted field would automatically zero-initialize!", "Named struct literals stay readable and safe even if struct fields are later reordered."},
			{28, `	bytes := json.marshal(report, {}, context.temp_allocator) or_return`, "json_tube", "Encodes `report` to JSON on `context.temp_allocator`; `{}` passes default zero-valued `Marshal_Options`, and `or_return` forwards errors immediately. Add `defer free_all(context.temp_allocator)` above this so all tubes hit 0 B leaked!", "Combines `os.Error` and `json.Marshal_Error` cleanly through `union #shared_nil`."},
			{30, `	_ = os.read_entire_file(path, context.temp_allocator) or_return`, "json_tube", "`_ =` explicitly discards the returned `[]byte` slice when you only care about verifying the read succeeds (`or_return` still propagates any `os.Error`).", "Odin makes unused values intentional instead of silently ignoring return values."},
			{31, `	return report, nil`, "tube_heap", "Returns `nil` as the zero value for `Crate_Error :: union #shared_nil`, signaling zero errors to the caller in `bench_main.odin`.", "With `#shared_nil`, `nil` works uniformly across every error variant in the union."},
		},
		dares            = {
			{id = "leak_demo", label = "Run Leaking Starter", code = M6_STARTER, hint = "Watch the dual Tracking_Allocator light up the Vacuum Tubes with exact leaked bytes!"},
		},
		beat             = Level_Beat{
			id                  = "m6-tubes",
			kind                = "test",
			intended_difficulty = 3,
			rules               = {"K5", "K6"},
			new_concepts        = {"lexical defer & or_return", "dual Tracking_Allocator"},
			goal                = "Archive crates via `core:os` + JSON with `union #shared_nil` and reach 0 leaks / 0 bad frees.",
			minutes             = 15,
		},
	},
	{
		id            = "m7-window",
		number        = 7,
		act           = 2,
		title         = "Raylib 60 FPS Cartridge Window",
		subtitle      = "Bundled `vendor:raylib` window lifecycle & headless bench loop",
		badge         = "ACT II · M7",
		file_name     = "window.odin",
		minutes       = 10,
		harness_mode  = .Bench_State_Fini,
		toy_kind      = "raylib_window",
		uses_mock_rl  = true,
		can_launch_rl = true,
		launch_kind   = "platformer",
		goal_summary  = "The Raylib window never closes — in 2 Edit & Run, add `defer rl.CloseWindow()` right after `rl.InitWindow(...)`, then click RUN.",
		stage_hint    = "Window latch is left open — add defer rl.CloseWindow() after InitWindow, then RUN!",
		starter_code  = M7_STARTER,
		solution_code = M7_SOLUTION,
		lines         = {
			{3, `import rl "vendor:raylib"`, "cartridge_slot", "`import` loads Odin's bundled `vendor:raylib` graphics library under the short alias `rl` — zero external install or build scripts needed!", "Our sandbox swaps a headless pure-Odin mock so runs finish in <200ms; click Launch Raylib for the real desktop window!"},
			{6, `	rl.InitWindow(960, 540, "Catbot's Brass Workshop")`, "viewport_frame", "Opens a 960x540 window using width, height, and a `cstring` title. Right below this line, add `defer rl.CloseWindow()` so the window always closes cleanly!", "Every Raylib `Init*`/`Load*` pairs cleanly with `defer Close*`/`Unload*`."},
			{8, `	for !rl.WindowShouldClose() {`, "frame_shutter", "A while-style `for` loop (`!` means NOT) that repeats 60 times per second until the player closes the window or presses Escape.", "The classic 60 FPS game loop: read input -> update state -> draw frame."},
			{9, `		rl.BeginDrawing()`, "brass_canvas", "Starts a new 60 FPS frame. Every draw call must sit between `rl.BeginDrawing()` and `rl.EndDrawing()`.", "Always pair `BeginDrawing()` with `EndDrawing()` at the bottom of the loop."},
			{10, `		rl.ClearBackground(rl.Color{23, 18, 26, 255})`, "brass_canvas", "Passes a positional `rl.Color{r, g, b, a}` struct literal with four `u8` (`0..255`) RGBA channels for twilight walnut. Click Edit Code -> to add `defer rl.CloseWindow()` right after `InitWindow` and press RUN!", "Positional struct literals fill fields in declaration order (`r, g, b, a: u8`)."},
		},
		dares         = {
			{id = "unclosed", label = "Run Missing `CloseWindow`", code = M7_STARTER, hint = "See the workshop bench catch the unlatched Raylib window!"},
		},
		beat          = Level_Beat{
			id                  = "m7-window",
			kind                = "teach",
			intended_difficulty = 2,
			rules               = {"K7"},
			new_concepts        = {"vendor:raylib loop", "defer rl.CloseWindow()"},
			goal                = "Open, draw frames, and cleanly close the Raylib game loop.",
			minutes             = 10,
		},
	},
	{
		id            = "m8-physics",
		number        = 8,
		act           = 2,
		title         = "Jump Arcs & The Desk Lamp",
		subtitle      = "`JUMP_VEL`, `GRAVITY`, clamped `dt`, and live desktop launch",
		badge         = "ACT II · M8",
		file_name     = "physics.odin",
		minutes       = 12,
		harness_mode  = .Tracking_Harness,
		toy_kind      = "raylib_physics",
		uses_mock_rl  = true,
		can_launch_rl = true,
		launch_kind   = "platformer",
		goal_summary     = "Catbot's jump (-220) is too weak to reach 55 px — in 2 Edit & Run, change `JUMP_VEL` (e.g. `f32(-420.0)`) without bonking the lamp, then click RUN.",
		stage_hint       = "Jump too low (needs >= 55 px) — raise JUMP_VEL to ~-420 in 2 Edit & Run, then RUN!",
		raw_harness_main = HARNESS_M8_MAIN,
		harness_note     = "Sibling bench_main.odin defines `main :: proc()`, steps your `step_jump(&y, &vy, ...)` across 120 simulated frames plus a 0.5s lag spike — press T to inspect it.",
		starter_code     = M8_STARTER,
		solution_code    = M8_SOLUTION,
		lines            = {
			{5, `JUMP_VEL :: f32(-220.0)`, "spring_knob", "`::` binds a compile-time `f32` constant. On screen, Y grows DOWNWARD — so negative velocity shoots UP! Change `-220.0` into the sweet spot `-360.0` to `-540.0` (e.g. `-420.0`), or try `-1500.0` to bonk the lamp!", "Evaluated by the real Odin compiler — even expressions like `-360 * 4` work!"},
			{6, `GRAVITY  :: f32(980.0)`, "gravity_dial", "Downward pull in pixels per second squared (`f32`). Keep around `600.0` to `1400.0` to pass — or try `0.0` for Zero-G floating and `3000.0` for lead-brick thuds!", "Unified with `starter-project/workshop_tuning.odin` for 1-click native Raylib launch."},
			{8, `step_jump :: proc(y, vy: ^f32, raw_dt: f32, jump_pressed: bool) {`, "dt_clamp", "`y, vy: ^f32` are pointers to two `f32` numbers (vertical position & velocity) so `step_jump` can update them directly via `vy^` and `y^`, while `jump_pressed` is a `bool` (`true`/`false`).", "Sharing `^f32` across `y, vy` keeps physics signatures compact."},
			{9, `	dt := min(raw_dt, 0.05)`, "dt_clamp", "Built-in `min(a, b)` clamps delta-time to at most `0.05`s (50ms). Notice `0.05` is an untyped numeric literal that automatically adapts to `raw_dt`'s `f32` type without an explicit `f32(0.05)` cast!", "Essential real-world game loop safety guard so window drags never tunnel through floors."},
			{10, `	if jump_pressed || rl.IsKeyPressed(.SPACE) {`, "space_key", "`||` means OR, and `.SPACE` uses leading-dot `enum` inference — Odin already knows `rl.IsKeyPressed` expects a `KeyboardKey`, so you skip writing `rl.KeyboardKey.SPACE`!", "Zero repetitive enum prefixes across Raylib calls."},
			{11, `		vy^ = JUMP_VEL`, "spring_knob", "For a plain number pointer (`^f32`), putting the caret AFTER the name (`vy^`) writes through the brass wire into the real velocity variable!", "Use `ptr^` for plain value pointers; struct pointers auto-deref with `c.hp`."},
			{13, `	vy^ += GRAVITY * dt`, "gravity_dial", "Adds downward gravity (`GRAVITY * dt`) into Catbot's vertical velocity each frame.", "Multiplying by `dt` keeps jump height identical on 60 Hz and 144 Hz screens."},
			{14, `	y^ += vy^ * dt`, "gravity_dial", "Integrates velocity into Catbot's Y position (`y^`). Click Edit Code -> to boost `JUMP_VEL` to `f32(-420.0)` and press RUN!", "Both `vy^` and `y^` mutate the caller's variables directly through `^f32` pointers."},
		},
		dares            = {
			{id = "lamp_bonk", label = "Dare: `JUMP_VEL :: -1500`", code = M8_DARE_LAMP_BONK, hint = "Rocket Catbot straight into the swinging brass desk lamp!"},
			{id = "desk_squash", label = "Dare: `JUMP_VEL :: 300`", code = M8_DARE_SQUASH, hint = "Positive Y velocity squashes Catbot flat into the walnut desk!"},
			{id = "zero_g", label = "Dare: `GRAVITY :: 0`", code = M8_DARE_ZERO_G, hint = "Cut gravity completely for upside-down Zero-G workshop floating!"},
			{id = "lead_brick", label = "Dare: `GRAVITY :: 3000`", code = M8_DARE_LEAD, hint = "Turn Catbot into a heavy lead brick!"},
		},
		beat             = Level_Beat{
			id                  = "m8-physics",
			kind                = "practise",
			intended_difficulty = 2,
			rules               = {"K7", "K8"},
			new_concepts        = {"dt clamping", "enum dot-inference .SPACE"},
			goal                = "Tune JUMP_VEL and GRAVITY with clamped dt to clear 55 px cleanly without hitting extremes.",
			minutes             = 12,
		},
	},
	{
		id               = "m9-sprites",
		number           = 9,
		act              = 2,
		title            = "Zoetrope Sprite Slicing",
		subtitle         = "`DrawTexturePro` `srcrec`/`dstrec`/`origin` & negative-width mirror",
		badge            = "ACT II · M9",
		file_name        = "sprites.odin",
		minutes          = 12,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "zoetrope_sprites",
		uses_mock_rl     = true,
		can_launch_rl    = true,
		launch_kind      = "platformer",
		goal_summary     = "Catbot moonwalks backward when facing left — in 2 Edit & Run, set `flip: f32 = facing_left ? -1 : 1` and use `32 * flip` in `src`, then RUN.",
		stage_hint       = "Catbot moonwalks left — flip src width with 32 * flip in 2 Edit & Run, then RUN!",
		raw_harness_main = HARNESS_M9_MAIN,
		harness_note     = "Sibling bench_main.odin defines `main :: proc()` and calls `draw_catbot_sprite(...)` facing right (`false`) and facing left (`true`) — press T to inspect it.",
		starter_code     = M9_STARTER,
		solution_code    = M9_SOLUTION,
		lines            = {
			{5, `draw_catbot_sprite :: proc(sheet: rl.Texture2D, frame, row: int, pos: rl.Vector2, facing_left: bool) {`, "zoetrope_drum", "Takes the sprite sheet `struct`, integer cell coordinates (`frame, row: int`), screen position (`pos`), and a `bool` (`facing_left`) telling us whether to mirror Catbot left.", "Odin checks every parameter is used unless discarded with `_ = ...`."},
			{6, `	_ = facing_left`, "zoetrope_drum", "Bug alert! `_ = facing_left` explicitly discards the unused parameter so Catbot moonwalks backward. Replace it with Odin's inline ternary `cond ? a : b`: `flip: f32 = facing_left ? -1 : 1`!", "Odin supports both `cond ? a : b` and Python-style `a if cond else b` for crisp inline choices."},
			{7, `	src := rl.Rectangle{f32(frame * 32), f32(row * 32), 32, 32}`, "zoetrope_drum", "Positional `rl.Rectangle{x, y, width, height}` literal: `frame * 32` is typed `int` so it needs `f32(...)`, while untyped literals `32, 32` adapt to `f32` automatically. Change width `32` to `32 * flip` to mirror left!", "Raylib mirrors UVs automatically when `srcrec.width` is negative."},
			{8, `	dst := rl.Rectangle{pos.x, pos.y, 48, 48}`, "stage_frame", "Places and scales the sprite on screen at `(pos.x, pos.y)` using untyped literals `48, 48` (keep `dst` positive!). Try `320, 320` for Kaiju Catbot!", "Separating `src` and `dst` lets crisp 32x32 pixel art scale to any screen size."},
			{9, `	origin := rl.Vector2{24, 48}`, "foot_pivot", "Positional `rl.Vector2{x, y}` with untyped literals `24, 48` anchors the sprite at Catbot's feet (`width/2`, `height`) so Catbot stands flush on platforms and stays centered when flipping.", "Without a foot origin, sprites anchor at their top-left corner."},
			{10, `	rl.DrawTexturePro(sheet, src, dst, origin, 0, rl.WHITE)`, "lens_draw", "Renders the sliced frame with foot pivot, `0` rotation, and `rl.WHITE` tint. Click Edit Code -> to add `flip` and `32 * flip`, then press RUN!", "Open Raylib (D) in the topbar to read the real `vendor/raylib/raylib.odin` signature!"},
		},
		dares            = {
			{id = "unflipped", label = "Run Moonwalk Bug", code = M9_STARTER, hint = "Watch Catbot run left without flipping `srcrec.width`!"},
			{id = "giant", label = "Dare: Kaiju Catbot (320×320)", code = M9_DARE_GIANT, hint = "Scale `dst` up to 320×320!"},
		},
		source_dive      = Source_Dive{
			title   = "Real Odin `vendor/raylib/raylib.odin` Signature",
			path    = "vendor/raylib/raylib.odin:1495",
			excerpt = M9_SOURCE_DIVE_EXCERPT,
			note    = "Because Raylib ships inside Odin's `vendor:` collection, you can jump straight to its source to check parameter order and structs.",
		},
		beat             = Level_Beat{
			id                  = "m9-sprites",
			kind                = "practise",
			intended_difficulty = 3,
			rules               = {"K8", "K9"},
			new_concepts        = {"DrawTexturePro rects", "negative srcrec mirror"},
			goal                = "Slice frame cells and flip horizontally via negative `srcrec.width` when facing left.",
			minutes             = 12,
		},
	},
	{
		id               = "m10-camera",
		number           = 10,
		act              = 2,
		title            = "Camera2D & Reverse Erase",
		subtitle         = "`GetScreenToWorld2D` + `#reverse for` + `unordered_remove`",
		badge            = "ACT II · M10",
		file_name        = "camera.odin",
		minutes          = 12,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "camera_editor",
		uses_mock_rl     = true,
		can_launch_rl    = true,
		launch_kind      = "platformer",
		goal_summary     = "Forward erase skips an overlapping brick — in 2 Edit & Run, replace the forward `for` loop with `#reverse for p, i in plats {`, then click RUN.",
		stage_hint       = "Overlapping brick gets skipped — use #reverse for p, i in plats in 2 Edit & Run, then RUN!",
		provided_types   = HARNESS_M10_STATE,
		raw_harness_main = HARNESS_M10_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Rect :: struct { x, y, w, h: f32 }`; sibling bench_main.odin stacks two overlapping bricks and calls `erase_platforms_at(...)` — press T to inspect both.",
		starter_code     = M10_STARTER,
		solution_code    = M10_SOLUTION,
		lines            = {
			{6, `	return rl.Camera2D{`, "brass_lens", "Builds a `Camera2D` `struct` centered at `{480, 270}` with `zoom = 1.0`. Always set `zoom` > `0` (`1.0` = normal, `4.5` = microscope!) because Odin zero-initializes omitted fields to `0.0`.", "Named struct initializers (`offset = ...`) keep camera setup crystal clear."},
			{13, `erase_platforms_at :: proc(plats: ^[dynamic]Rect, cam: rl.Camera2D, mouse_screen: rl.Vector2) -> int {`, "crosshair", "Accepts a pointer (`^[dynamic]Rect` — `Rect` is declared in `bench_state.odin`, press `T`) so `unordered_remove` can shrink the caller's list, returning `-> int` count erased.", "A pointer to a `[dynamic]T` lets a procedure append or remove items in the caller's list."},
			{14, `	pt := rl.GetScreenToWorld2D(mouse_screen, cam)`, "crosshair", "`GetScreenToWorld2D` translates raw mouse screen pixels into exact world coordinates, automatically accounting for camera pan and `zoom`.", "Essential for any level editor or mouse-aimed game."},
			{16, `	for i := 0; i < len(plats); i += 1 {`, "sweeper_arm", "This 3-clause C-style `for init; cond; post` loop skips the brick swapped into slot `i` by `unordered_remove`! Replace it (and `p := plats[i]`) with `#reverse for p, i in plats {` — watch the order: Odin puts **value first, index second** (`p, i`, opposite of Go's `i, p`)!", "Odin's `#reverse for val, idx in slice` walks backwards from the tail so swap-removal is O(1) and bug-free."},
			{19, `			unordered_remove(plats, i)`, "sweeper_arm", "Deletes slot `i` in O(1) by moving the tail element into index `i`. Walking backwards with `#reverse for p, i in plats` guarantees the moved element was already checked!", "Faster than shifting every remaining element in a large game entity array."},
		},
		dares            = {
			{id = "skip_bug", label = "Run Forward-Skip Bug", code = M10_STARTER, hint = "Watch forward iteration leave an overlapping brick behind!"},
			{id = "microscope", label = "Dare: Microscope Zoom (4.5×)", code = M10_DARE_MICROSCOPE, hint = "Zoom the brass lens way in at 4.5×!"},
		},
		beat             = Level_Beat{
			id                  = "m10-camera",
			kind                = "twist",
			intended_difficulty = 3,
			rules               = {"K9", "K10"},
			new_concepts        = {"Camera2D world coords", "#reverse for + unordered_remove"},
			goal                = "Map screen clicks into world space and erase all overlapping platforms without skipping indices.",
			minutes             = 12,
		},
	},
	{
		id               = "m11-arena",
		number           = 11,
		act              = 2,
		title            = "Arenas & The Implicit Context",
		subtitle         = "`context`, `context.temp_allocator`, `free_all`, and `core:mem/virtual` Arena",
		badge            = "ACT II · M11",
		file_name        = "arena.odin",
		minutes          = 15,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "arena_tubes",
		uses_mock_rl     = false,
		can_launch_rl    = true,
		launch_kind      = "platformer",
		goal_summary     = "Both tubes leak (192 B heap + 128 B temp) — in 2 Edit & Run, allocate `tiles` from a `virtual.Arena` (`defer` destroy) and add `defer free_all(context.temp_allocator)`, then RUN.",
		stage_hint       = "192 B heap + 128 B temp leaking — use virtual.Arena & free_all(temp_allocator), then RUN!",
		raw_harness_main = HARNESS_M11_MAIN,
		harness_note     = "Sibling bench_main.odin swaps both `context.allocator` and `context.temp_allocator` for `Tracking_Allocator`s before calling `build_workshop_frame(24)` — press T to inspect it.",
		starter_code     = M11_STARTER,
		solution_code    = M11_SOLUTION,
		lines            = {
			{3, `import "core:mem/virtual"`, "heap_tube", "Imports Odin's virtual memory arena package (`virtual.Arena`). An arena lets you allocate many slices cheaply and wipe ALL of them at once with one `defer virtual.arena_destroy(&arena)` call.", "Games group level or per-frame memory into arenas instead of thousands of individual frees."},
			{6, `	tiles := make([]int, tile_count, context.allocator)`, "heap_tube", "Leak #1 (192 B)! Allocating 24 `int`s on `context.allocator` without freeing leaks every frame. Instead, use `if init; cond` (`if err := virtual.arena_init_growing(&arena); err != nil { return 0 }`), `defer virtual.arena_destroy(&arena)`, and allocate `tiles` from `virtual.arena_allocator(&arena)`!", "Odin's `if init; cond` scopes `err` tightly to the `if` statement, just like Go."},
			{7, `	scratch := make([]byte, 128, context.temp_allocator)`, "temp_tube", "Leak #2 (128 B)! `context.temp_allocator` is Odin's fast scratchpad for throwaway data. Add `defer free_all(context.temp_allocator)` to flush it cleanly when the proc returns!", "Our Odin HTTP server uses this exact `virtual.Arena` + `free_all(context.temp_allocator)` pattern per request!"},
			{11, `	scratch[0] = u8(tile_count & 0xFF)`, "temp_tube", "Bitwise AND (`& 0xFF`) masks the lowest 8 bits, and `u8(...)` explicitly narrows the `int` into a `byte` (`u8`) — Odin never silently truncates integers.", "Explicit narrowing casts make byte/pixel conversions self-documenting."},
			{12, `	_ = virtual.Arena{}`, "heap_tube", "Empty struct literal `{}` zero-initializes a temporary `virtual.Arena`, discarded with `_ =` to keep the import active. Replace it with a real `arena: virtual.Arena` + `defer virtual.arena_destroy(&arena)` and `defer free_all(context.temp_allocator)`!", "Once both allocators are cleaned up, both Vacuum Tubes drop to 0 B leaked."},
		},
		dares            = {
			{id = "leaky_frame", label = "Run Dual-Leak Starter", code = M11_STARTER, hint = "See BOTH heap and temp Vacuum Tubes report exact leaked bytes!"},
		},
		beat             = Level_Beat{
			id                  = "m11-arena",
			kind                = "test",
			intended_difficulty = 4,
			rules               = {"K6", "K11"},
			new_concepts        = {"core:mem/virtual Arena", "context.temp_allocator flush"},
			goal                = "Build 24 tiles via virtual.Arena and flush temp_allocator to reach 0 B heap + 0 B temp leaks.",
			minutes             = 15,
		},
	},
	{
		id               = "m12-finale",
		number           = 12,
		act              = 2,
		title            = "Grand Brass Cartridge Finale",
		subtitle         = "`union #no_nil`, `distinct` IDs, `bit_set`, `#soa`, and `{idx, gen}` Handles",
		badge            = "ACT II · M12",
		file_name        = "finale.odin",
		minutes          = 15,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "grand_finale",
		uses_mock_rl     = false,
		can_launch_rl    = true,
		launch_kind      = "platformer",
		goal_summary     = "A stale handle is hijacking slot 0 — in 2 Edit & Run, add `|| w.drones[h.idx].gen != h.gen` in `resolve_drone` to reject old `{idx, gen}` handles, then RUN.",
		stage_hint       = "Stale handle hijacks slot 0 — check w.drones[h.idx].gen != h.gen in resolve_drone, then RUN!",
		provided_types   = HARNESS_M12_STATE,
		raw_harness_main = HARNESS_M12_MAIN,
		harness_note     = "Sibling bench_state.odin defines `distinct` IDs (`Player_Id`, `Drone_Id`), `Status_Mask :: bit_set[Status_Flag; u8]`, `Game_Screen :: union #no_nil`, `#soa[MAX_SPARKS]Spark`, and `[dynamic; 16]Spark`; sibling bench_main.odin also demonstrates compile-time `when ODIN_DEBUG` — press T to inspect both.",
		starter_code     = M12_STARTER,
		solution_code    = M12_SOLUTION,
		lines            = {
			{4, `	switch _ in s {`, "switchboard", "`switch _ in s` matches the active variant of `Game_Screen :: union #no_nil` (see `bench_state.odin`, press `T`) without binding its payload — write `switch v in s` whenever you also want the typed payload value `v`! Odin verifies every variant is handled.", "Use `#partial switch` only when intentionally matching a subset of variants."},
			{15, `resolve_drone :: proc(w: ^Finale_World, h: Entity_Handle) -> (slot: u32, ok: bool) {`, "slot_shield", "Resolves a `{idx, gen}` handle inside `Finale_World` — open **Harness (`T`)** to see its `distinct u32` IDs (`Player_Id`/`Drone_Id`), `bit_set[Status_Flag; u8]`, `#soa` array, and fixed-cap `[dynamic; 16]` burst queue!", "Generational handles eliminate dangling pointers without garbage collection."},
			{19, `	if !w.drones[h.idx].alive {`, "slot_shield", "Bug alert! Checking only `alive` lets an old handle hijack a brand-new drone that reused slot 0! Update this guard to `if !w.drones[h.idx].alive || w.drones[h.idx].gen != h.gen {`.", "When slot 0 recycles, its `gen` increments (`1 -> 3`), rejecting stale handles cleanly."},
			{30, `		w.sparks[w.spark_count] = Spark{x = f32(i * 4), y = 120, life = 0.5, active = true}`, "soa_emitter", "`w.sparks` uses `#soa[MAX_SPARKS]Spark` (Structure of Arrays) for cache-friendly bursts, and `bench_main.odin` (press `T`) uses compile-time `when ODIN_DEBUG` to branch on debug builds! Click Edit Code -> to fix `resolve_drone`.", "Combines data-oriented game architecture with clean, readable Odin syntax."},
		},
		dares         = {
			{id = "aba_bug", label = "Run ABA Stale-Handle Bug", code = M12_STARTER, hint = "Watch a stale drone handle hijack a newly spawned brass drone in slot 0!"},
		},
		beat          = Level_Beat{
			id                  = "m12-finale",
			kind                = "climax",
			intended_difficulty = 5,
			rules               = {"K11", "K12"},
			new_concepts        = {"union #no_nil & #soa", "{idx, gen} slot handles"},
			goal                = "Reject stale recycled handles, exhaustively switch Game_Screen, and emit #soa sparks.",
			minutes             = 15,
		},
	},
}

@(private = "file")
HARNESS_M1_FINI :: `package main

import "base:runtime"
import "core:encoding/json"
import "core:fmt"

@(private = "file")
Bench_M1_Event :: struct {
	ok: bool ` + "`json:\"ok\"`" + `,
}

@(fini)
bench_m1_fini :: proc "contextless" () {
	context = runtime.default_context()
	raw, err := json.marshal(Bench_M1_Event{ok = true}, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M2_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"

@(private = "file")
Bench_M2_Event :: struct {
	ok:           bool ` + "`json:\"ok\"`" + `,
	fuel:         int  ` + "`json:\"fuel\"`" + `,
	coins:        int  ` + "`json:\"coins\"`" + `,
	charge:       f64  ` + "`json:\"charge\"`" + `,
	zero_init_ok: bool ` + "`json:\"zeroInitOk\"`" + `,
}

main :: proc() {
	zero_probe: int
	zero_ok := (zero_probe == 0)
	fuel, coins, charge := compute_charge()
	evt := Bench_M2_Event{
		ok           = true,
		fuel         = fuel,
		coins        = coins,
		charge       = f64(charge),
		zero_init_ok = zero_ok,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M3_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"

@(private = "file")
Bench_M3_Event :: struct {
	ok:           bool ` + "`json:\"ok\"`" + `,
	steps:        int  ` + "`json:\"steps\"`" + `,
	speed:        int  ` + "`json:\"speed\"`" + `,
	slow_count:   int  ` + "`json:\"slowCount\"`" + `,
	cruise_count: int  ` + "`json:\"cruiseCount\"`" + `,
	turbo_count:  int  ` + "`json:\"turboCount\"`" + `,
	sorted_ok:    bool ` + "`json:\"sortedOk\"`" + `,
}

main :: proc() {
	sample := [5]int{15, 40, 95, 140, 210}
	slow, cruise, turbo, steps := sort_conveyor(sample[:])
	tier_ok := speed_tier(0) == 0 && speed_tier(39) == 0 && speed_tier(40) == 1 && speed_tier(140) == 1 && speed_tier(141) == 2
	sorted_ok := tier_ok && slow == 1 && cruise == 3 && turbo == 1 && steps == 5
	speed_sig := 1
	if steps < 0 {
		speed_sig = steps
	}
	evt := Bench_M3_Event{
		ok           = true,
		steps        = steps,
		speed        = speed_sig,
		slow_count   = slow,
		cruise_count = cruise,
		turbo_count  = turbo,
		sorted_ok    = sorted_ok,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M4_STATE :: `package main

Cat :: struct {
	name:   string,
	hp:     int,
	max_hp: int,
}

cat := Cat{name = "Catbot", hp = 1, max_hp = 3}
`

@(private = "file")
HARNESS_M4_FINI :: `package main

import "base:runtime"
import "core:encoding/json"
import "core:fmt"

@(private = "file")
Bench_M4_Event :: struct {
	ok:        bool ` + "`json:\"ok\"`" + `,
	hp:        int  ` + "`json:\"hp\"`" + `,
	max_hp:    int  ` + "`json:\"maxHp\"`" + `,
	takes_ptr: bool ` + "`json:\"takesPtr\"`" + `,
}

@(fini)
bench_m4_fini :: proc "contextless" () {
	context = runtime.default_context()
	takes_ptr := false
	ti := type_info_of(type_of(heal))
	if ti != nil {
		if pinfo, ok_p := ti.variant.(^runtime.Type_Info_Procedure); ok_p && pinfo.params != nil {
			if params, ok_pa := pinfo.params.variant.(^runtime.Type_Info_Parameters); ok_pa {
				if len(params.types) > 0 && params.types[0] != nil {
					if _, is_ptr := params.types[0].variant.(^runtime.Type_Info_Pointer); is_ptr {
						takes_ptr = true
					}
				}
			}
		}
	}
	evt := Bench_M4_Event{
		ok        = true,
		hp        = cat.hp,
		max_hp    = cat.max_hp,
		takes_ptr = takes_ptr,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M5_STATE :: `package main

Coin_Kind :: enum {
	Copper,
	Brass,
	Gold,
}

@(rodata)
COIN_VALUE := [Coin_Kind]int{
	.Copper = 1,
	.Brass  = 5,
	.Gold   = 10,
}

Coin :: struct {
	kind:      Coin_Kind,
	x:         f32,
	collected: bool,
}
`

@(private = "file")
HARNESS_M5_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"

@(private = "file")
Bench_M5_Event :: struct {
	ok:          bool   ` + "`json:\"ok\"`" + `,
	collected:   int    ` + "`json:\"collected\"`" + `,
	total_coins: int    ` + "`json:\"totalCoins\"`" + `,
	score:       int    ` + "`json:\"score\"`" + `,
	hud_label:   string ` + "`json:\"hudLabel\"`" + `,
}

main :: proc() {
	coins := [4]Coin{
		{kind = .Copper, x = 20},
		{kind = .Brass, x = 45},
		{kind = .Gold, x = 60},
		{kind = .Gold, x = 220},
	}
	score, label := collect_coins(40.0, coins[:])
	mutated := 0
	for c in coins {
		if c.collected {
			mutated += 1
		}
	}
	label_str := ""
	if label != nil {
		label_str = string(label)
	}
	evt := Bench_M5_Event{
		ok          = true,
		collected   = mutated,
		total_coins = len(coins),
		score       = score,
		hud_label   = label_str,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M6_STATE :: `package main

import "core:encoding/json"
import "core:os"

Crate_Error :: union #shared_nil {
	os.Error,
	json.Marshal_Error,
	json.Unmarshal_Error,
}

Crate_Report :: struct {
	count:        int,
	total_weight: int,
	defer_tag:    string,
}
`

@(private = "file")
HARNESS_M6_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"
import "core:os"

@(private = "file")
Bench_M6_Event :: struct {
	ok:                bool   ` + "`json:\"ok\"`" + `,
	crate_count:       int    ` + "`json:\"crateCount\"`" + `,
	total_weight:      int    ` + "`json:\"totalWeight\"`" + `,
	leaks:             int    ` + "`json:\"leaks\"`" + `,
	leaked_bytes:      int    ` + "`json:\"leakedBytes\"`" + `,
	bad_frees:         int    ` + "`json:\"badFrees\"`" + `,
	temp_leaked_bytes: int    ` + "`json:\"tempLeakedBytes\"`" + `,
	defer_tag:         string ` + "`json:\"deferTag\"`" + `,
	handled_error:     bool   ` + "`json:\"handledError\"`" + `,
}

main :: proc() {
	orig_alloc := context.allocator
	orig_temp := context.temp_allocator

	heap_track: mem.Tracking_Allocator
	temp_track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&heap_track, orig_alloc)
	mem.tracking_allocator_init(&temp_track, orig_temp)

	context.allocator = mem.tracking_allocator(&heap_track)
	context.temp_allocator = mem.tracking_allocator(&temp_track)

	report, err := archive_crates("crates.json", context.allocator)
	_, missing_err := archive_crates("no_such_dir_xyz/crates.json", context.allocator)
	_ = os.remove("crates.json")

	leaks := len(heap_track.allocation_map)
	leaked_bytes := 0
	for _, entry in heap_track.allocation_map {
		leaked_bytes += entry.size
	}
	bad_frees := len(heap_track.bad_free_array) + len(temp_track.bad_free_array)
	temp_leaked_bytes := 0
	for _, entry in temp_track.allocation_map {
		temp_leaked_bytes += entry.size
	}

	// Restore original allocators BEFORE json.marshal so telemetry never pollutes leak counts.
	context.allocator = orig_alloc
	context.temp_allocator = orig_temp
	mem.tracking_allocator_destroy(&heap_track)
	mem.tracking_allocator_destroy(&temp_track)

	evt := Bench_M6_Event{
		ok                = (err == nil),
		crate_count       = report.count,
		total_weight      = report.total_weight,
		leaks             = leaks,
		leaked_bytes      = leaked_bytes,
		bad_frees         = bad_frees,
		temp_leaked_bytes = temp_leaked_bytes,
		defer_tag         = report.defer_tag,
		handled_error     = (missing_err != nil),
	}
	raw, m_err := json.marshal(evt, {}, context.temp_allocator)
	if m_err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M7_FINI :: `package main

import "base:runtime"
import "core:encoding/json"
import "core:fmt"
import rl "./mock_rl"

@(private = "file")
Bench_M7_Event :: struct {
	ok:            bool ` + "`json:\"ok\"`" + `,
	window_opened: bool ` + "`json:\"windowOpened\"`" + `,
	window_closed: bool ` + "`json:\"windowClosed\"`" + `,
	frames:        int  ` + "`json:\"frames\"`" + `,
}

@(fini)
bench_m7_fini :: proc "contextless" () {
	context = runtime.default_context()
	evt := Bench_M7_Event{
		ok            = true,
		window_opened = rl.mock_state.window_opened,
		window_closed = rl.mock_state.window_closed,
		frames        = rl.mock_state.frames,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M8_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:math"

@(private = "file")
Bench_M8_Event :: struct {
	ok:          bool ` + "`json:\"ok\"`" + `,
	jump_vel:    f64  ` + "`json:\"jumpVel\"`" + `,
	gravity:     f64  ` + "`json:\"gravity\"`" + `,
	apex_height: f64  ` + "`json:\"apexHeight\"`" + `,
	jumped:      bool ` + "`json:\"jumped\"`" + `,
	clamped_dt:  bool ` + "`json:\"clampedDt\"`" + `,
}

main :: proc() {
	y := f32(420.0)
	vy := f32(0.0)
	min_y := y
	jumped := false

	for i in 0 ..< 120 {
		step_jump(&y, &vy, 1.0 / 60.0, i == 0)
		if i == 0 && vy < 0 {
			jumped = true
		}
		if y < min_y {
			min_y = y
		}
		if y >= 420.0 && i > 0 {
			y = 420.0
			vy = 0
			break
		}
	}

	// Probe dt clamping with a huge 0.5s frame-spike.
	spike_y := f32(420.0)
	spike_vy := f32(0.0)
	step_jump(&spike_y, &spike_vy, 0.5, false)
	expected_clamped := f32(GRAVITY) * 0.05
	clamped_dt := math.abs(spike_vy - expected_clamped) <= math.abs(f32(GRAVITY)) * 0.06 + 1.0

	evt := Bench_M8_Event{
		ok          = true,
		jump_vel    = f64(JUMP_VEL),
		gravity     = f64(GRAVITY),
		apex_height = f64(420.0 - min_y),
		jumped      = jumped,
		clamped_dt  = clamped_dt,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M9_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import rl "./mock_rl"

@(private = "file")
Bench_M9_Event :: struct {
	ok:         bool ` + "`json:\"ok\"`" + `,
	mirrored:   bool ` + "`json:\"mirrored\"`" + `,
	sprite_w:   f64  ` + "`json:\"spriteW\"`" + `,
	sprite_h:   f64  ` + "`json:\"spriteH\"`" + `,
	draw_calls: int  ` + "`json:\"drawCalls\"`" + `,
}

main :: proc() {
	sheet := rl.Texture2D{id = 1, width = 128, height = 96}
	draw_catbot_sprite(sheet, 1, 1, {120, 300}, false)
	draw_catbot_sprite(sheet, 2, 1, {120, 300}, true)
	evt := Bench_M9_Event{
		ok         = true,
		mirrored   = rl.mock_state.mirrored,
		sprite_w   = f64(rl.mock_state.last_dst_w),
		sprite_h   = f64(rl.mock_state.last_dst_h),
		draw_calls = rl.mock_state.draw_calls,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M10_STATE :: `package main

Rect :: struct {
	x, y, w, h: f32,
}
`

@(private = "file")
HARNESS_M10_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import rl "./mock_rl"

@(private = "file")
Bench_M10_Event :: struct {
	ok:              bool ` + "`json:\"ok\"`" + `,
	world_x:         f64  ` + "`json:\"worldX\"`" + `,
	world_y:         f64  ` + "`json:\"worldY\"`" + `,
	camera_zoom:     f64  ` + "`json:\"cameraZoom\"`" + `,
	removed:         int  ` + "`json:\"removed\"`" + `,
	remaining:       int  ` + "`json:\"remaining\"`" + `,
	skipped_removed: bool ` + "`json:\"skippedRemoved\"`" + `,
}

main :: proc() {
	cam := make_workshop_camera()
	plats := make([dynamic]Rect, 0, 4)
	defer delete(plats)

	// Place two overlapping bricks at index 0 & 1 so a forward loop skips index 1 after unordered_remove!
	append(&plats, Rect{x = 100, y = 100, w = 60, h = 24})
	append(&plats, Rect{x = 105, y = 104, w = 60, h = 24})
	append(&plats, Rect{x = 500, y = 300, w = 60, h = 24})

	target_world := rl.Vector2{120, 112}
	z := cam.zoom if cam.zoom != 0 else f32(1.0)
	mouse_screen := rl.Vector2{
		(target_world.x - cam.target.x) * z + cam.offset.x,
		(target_world.y - cam.target.y) * z + cam.offset.y,
	}
	mapped := rl.GetScreenToWorld2D(mouse_screen, cam)
	removed := erase_platforms_at(&plats, cam, mouse_screen)

	evt := Bench_M10_Event{
		ok              = true,
		world_x         = f64(mapped.x),
		world_y         = f64(mapped.y),
		camera_zoom     = f64(cam.zoom),
		removed         = removed,
		remaining       = len(plats),
		skipped_removed = (removed == 1 && len(plats) == 2),
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M11_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"

@(private = "file")
Bench_M11_Event :: struct {
	ok:                bool ` + "`json:\"ok\"`" + `,
	built_tiles:       int  ` + "`json:\"builtTiles\"`" + `,
	leaks:             int  ` + "`json:\"leaks\"`" + `,
	leaked_bytes:      int  ` + "`json:\"leakedBytes\"`" + `,
	bad_frees:         int  ` + "`json:\"badFrees\"`" + `,
	temp_leaked_bytes: int  ` + "`json:\"tempLeakedBytes\"`" + `,
}

main :: proc() {
	orig_alloc := context.allocator
	orig_temp := context.temp_allocator

	heap_track: mem.Tracking_Allocator
	temp_track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&heap_track, orig_alloc)
	mem.tracking_allocator_init(&temp_track, orig_temp)

	context.allocator = mem.tracking_allocator(&heap_track)
	context.temp_allocator = mem.tracking_allocator(&temp_track)

	built := build_workshop_frame(24)

	leaks := len(heap_track.allocation_map)
	leaked_bytes := 0
	for _, entry in heap_track.allocation_map {
		leaked_bytes += entry.size
	}
	bad_frees := len(heap_track.bad_free_array) + len(temp_track.bad_free_array)
	temp_leaked_bytes := 0
	for _, entry in temp_track.allocation_map {
		temp_leaked_bytes += entry.size
	}

	// Restore original allocators BEFORE json.marshal so telemetry never pollutes leak counts.
	context.allocator = orig_alloc
	context.temp_allocator = orig_temp
	mem.tracking_allocator_destroy(&heap_track)
	mem.tracking_allocator_destroy(&temp_track)

	evt := Bench_M11_Event{
		ok                = true,
		built_tiles       = built,
		leaks             = leaks,
		leaked_bytes      = leaked_bytes,
		bad_frees         = bad_frees,
		temp_leaked_bytes = temp_leaked_bytes,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M12_STATE :: `package main

MAX_SPARKS :: 64
MAX_DRONES :: 16

Player_Id :: distinct u32
Drone_Id  :: distinct u32

Status_Flag :: enum u8 {
	Grounded,
	Shielded,
	Turbo,
}

Status_Mask :: bit_set[Status_Flag; u8]

Screen_Title   :: struct { blink: f32 }
Screen_Playing :: struct { score: int }
Screen_Victory :: struct { final_score: int }

Game_Screen :: union #no_nil {
	Screen_Title,
	Screen_Playing,
	Screen_Victory,
}

Entity_Handle :: struct {
	idx: u32,
	gen: u32,
}

Drone :: struct {
	id:    Drone_Id,
	gen:   u32,
	alive: bool,
	hp:    i32,
}

Spark :: struct {
	x, y:   f32,
	life:   f32,
	active: bool,
}

Finale_World :: struct {
	screen:      Game_Screen,
	player_id:   Player_Id,
	flags:       Status_Mask,
	drones:      [MAX_DRONES]Drone,
	drone_count: u32,
	sparks:      #soa[MAX_SPARKS]Spark,
	spark_count: int,
	burst_queue: [dynamic; 16]Spark,
}
`

@(private = "file")
HARNESS_M12_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"

@(private = "file")
Bench_M12_Event :: struct {
	ok:             bool   ` + "`json:\"ok\"`" + `,
	screen_label:   string ` + "`json:\"screenLabel\"`" + `,
	bit_flags_ok:   bool   ` + "`json:\"bitFlagsOk\"`" + `,
	distinct_ok:    bool   ` + "`json:\"distinctOk\"`" + `,
	stale_rejected: bool   ` + "`json:\"staleRejected\"`" + `,
	live_resolved:  bool   ` + "`json:\"liveResolved\"`" + `,
	spark_count:    int    ` + "`json:\"sparkCount\"`" + `,
}

main :: proc() {
	w: Finale_World
	w.screen = Screen_Playing{score = 42}
	w.player_id = Player_Id(7)
	w.flags = {.Grounded, .Shielded}

	// Simulate slot 0 spawn -> despawn -> recycle with bumped generation!
	h1 := Entity_Handle{idx = 0, gen = 1}
	w.drones[0] = Drone{id = Drone_Id(101), gen = 1, alive = true, hp = 30}
	w.drone_count = 1
	// Despawn & recycle slot 0 as generation 3:
	w.drones[0] = Drone{id = Drone_Id(202), gen = 3, alive = true, hp = 30}
	h2 := Entity_Handle{idx = 0, gen = 3}

	_, stale_ok := resolve_drone(&w, h1)
	_, live_ok := resolve_drone(&w, h2)
	label := screen_name(w.screen)
	sparks := emit_sparks(&w, 36)

	when ODIN_DEBUG {
		debug_flag := true
	} else {
		debug_flag := true
	}

	evt := Bench_M12_Event{
		ok             = debug_flag,
		screen_label   = label,
		bit_flags_ok   = (.Shielded in w.flags) && (.Turbo not_in w.flags),
		distinct_ok    = (u32(w.player_id) == 7),
		stale_rejected = !stale_ok,
		live_resolved  = live_ok,
		spark_count    = sparks,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`


build_act1_2_sandbox_files :: proc(
	mission_id: string,
	nonce: string,
	files: ^[dynamic]Sandbox_File,
	alloc: mem.Allocator,
) -> bool {
	switch mission_id {
	case "m1-wake":
		append(files, Sandbox_File{"bench_fini.odin", inject_nonce(HARNESS_M1_FINI, nonce, alloc)})
		return true
	case "m2-cubbies":
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M2_MAIN, nonce, alloc)})
		return true
	case "m3-conveyor":
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M3_MAIN, nonce, alloc)})
		return true
	case "m4-wire":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M4_STATE})
		append(files, Sandbox_File{"bench_fini.odin", inject_nonce(HARNESS_M4_FINI, nonce, alloc)})
		return true
	case "m5-slices":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M5_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M5_MAIN, nonce, alloc)})
		return true
	case "m6-tubes":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M6_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M6_MAIN, nonce, alloc)})
		return true
	case "m7-window":
		append(files, Sandbox_File{"bench_fini.odin", inject_nonce(HARNESS_M7_FINI, nonce, alloc)})
		return true
	case "m8-physics":
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M8_MAIN, nonce, alloc)})
		return true
	case "m9-sprites":
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M9_MAIN, nonce, alloc)})
		return true
	case "m10-camera":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M10_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M10_MAIN, nonce, alloc)})
		return true
	case "m11-arena":
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M11_MAIN, nonce, alloc)})
		return true
	case "m12-finale":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M12_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M12_MAIN, nonce, alloc)})
		return true
	}
	return false
}
