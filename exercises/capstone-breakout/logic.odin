package breakout

SCREEN_W   :: f32(640.0)
SCREEN_H   :: f32(360.0)
MAX_SPARKS :: 64

Vec2 :: [2]f32

Rect :: struct {
	x, y, w, h: f32,
}

Brick :: struct {
	rect:  Rect,
	alive: bool,
	pts:   int,
}

Spark :: struct {
	pos:    Vec2,
	vel:    Vec2,
	life:   f32,
	active: bool,
}

Game :: struct {
	paddle:      Rect,
	ball_pos:    Vec2,
	ball_vel:    Vec2,
	ball_radius: f32,
	bricks:      [dynamic]Brick,
	sparks:      #soa[MAX_SPARKS]Spark,
	spark_count: int,
	score:       int,
}

init_game :: proc(g: ^Game) {
	// TODO: initialize paddle, ball, and 40 alive bricks (5 rows x 8 cols)
	g^ = Game{}
}

destroy_game :: proc(g: ^Game) {
	delete(g.bricks)
}

step_paddle :: proc(g: ^Game, move_x: f32, raw_dt: f32) {
	// TODO: clamp dt to 0.05, move g.paddle.x, clamp inside [0, SCREEN_W - g.paddle.w]
	_ = g
	_ = move_x
	_ = raw_dt
}

step_ball :: proc(g: ^Game, raw_dt: f32) {
	// TODO: advance ball, bounce walls/paddle/bricks using for &brick in g.bricks, add score
	_ = g
	_ = raw_dt
}

prune_dead_bricks :: proc(bricks: ^[dynamic]Brick) -> int {
	// TODO: #reverse for + unordered_remove for dead bricks
	_ = bricks
	return 0
}
