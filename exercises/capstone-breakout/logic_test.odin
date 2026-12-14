package breakout

import "core:testing"

@(test)
test_capstone_init_and_prune :: proc(t: ^testing.T) {
	g: Game
	init_game(&g)
	defer destroy_game(&g)

	testing.expect_value(t, len(g.bricks), 40)
	testing.expect(t, g.paddle.w > 0, "paddle must have positive width")
	testing.expect(t, g.ball_radius > 0, "ball must have positive radius")

	// Paddle stays clamped inside [0, SCREEN_W - paddle.w] even on huge dt spikes.
	step_paddle(&g, 1.0, 2.0)
	testing.expect(t, g.paddle.x >= 0 && g.paddle.x + g.paddle.w <= SCREEN_W, "paddle must stay inside screen bounds")

	start_pos := g.ball_pos
	step_ball(&g, 0.016)
	testing.expect(t, g.ball_pos != start_pos, "step_ball must advance the ball")

	if len(g.bricks) >= 2 {
		g.bricks[0].alive = false
		g.bricks[1].alive = false
		removed := prune_dead_bricks(&g.bricks)
		testing.expect_value(t, removed, 2)
		testing.expect_value(t, len(g.bricks), 38)
	}
}
