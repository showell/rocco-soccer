## The net, from the JavaScript scene's `emit_net`: cords across and down
## its profile from the crossbar over the top and down the back to the
## grass, and the side nets, bulging where the ball strikes it.
import Ball
import Beats
import Ease
import Parts
import StoryTime
import Pitch
import linalg.Vec3

NetArt := [].{

	## The net's cords at story time `t`.
	net_parts_at : StoryTime -> List(Parts.Part)
	net_parts_at = |t| {
		ball = Ball.ball_at(t)
		bulge = 0.4 * Ease.window(
			t.since(Beats.goal.story),
			{
				from: 0.05,
				to: 0.7,
				fade_in: 0.12,
				fade_out: 0.7,
			},
		)
		point = |i, j| net_point(
			{ u: i.to_f32() / across.to_f32(), v: j.to_f32() / down.to_f32() },
			{ ball, bulge },
		)
		rows = indices((across + 1) * (down + 1)).map(
			|n| {
				i = n // (down + 1)
				j = n % (down + 1)
				sideways = if (i < across) [cord(point(i, j), point(i + 1, j))] else []
				downward = if (j < down) [cord(point(i, j), point(i, j + 1))] else []
				List.concat(sideways, downward)
			},
		)
		List.concat(rows.join(), side_nets)
	}
}

## The net's cords: 12 across and 6 down.
across : U64
across = 12

down : U64
down = 6

## A cord between two points of the net.
cord : Vec3.Vec3, Vec3.Vec3 -> Parts.Part
cord = |a, b| {
	c = Parts.rod(
		{
			shape: Cube,
			width: 0.018,
			tint: {
				r: 0.8,
				g: 0.8,
				b: 0.8,
			},
		},
		{ from: a, to: b },
	)
	{ ..c, casts_shadow: Bool.False }
}

## The net's profile from the crossbar (`v` 0) over the top and down the
## back to the grass (`v` 1), at `u` across the goal, bulged where the
## ball has struck it.
net_point : { u : F32, v : F32 }, { ball : Vec3.Vec3, bulge : F32 } -> Vec3.Vec3
net_point = |at, struck| {
	half = Pitch.goal_half
	x = -half + 2.0 * half * at.u
	profile = Pitch.net_profile(at.v)
	ball = struck.ball
	d = ((x - ball.x) * (x - ball.x) + (profile.y - ball.y) * (profile.y - ball.y)).sqrt()
	push =
		if struck.bulge > 0.0 and at.v > 0.3 and d < 1.4 {
			k = 1.0 - (d / 1.4) * (d / 1.4)
			struck.bulge * k * k
		} else {
			0.0
		}
	{
		x,
		y: profile.y,
		z: profile.z - push,
	}
}

## The side nets: uprights back from each post, rows out to the profile.
side_nets : List(Parts.Part)
side_nets = {
	high = Pitch.goal_high
	net = Pitch.net
	back_fall = net.back_depth - net.roof_depth
	[-1.0, 1.0].map(
		|side| {
			x = side * Pitch.goal_half
			[1.0, 2.0, 3.0].map(
				|k| {
					z = -0.5 * k
					roof = high + (net.roof_high - high) * -z / net.roof_depth
					back = net.roof_high * (z + net.back_depth) / (net.back_depth - net.roof_depth)
					top = if (z >= -net.roof_depth) roof else back
					y = 0.6 * k
					[
						cord({ x, y: 0.0, z }, { x, y: top, z }),
						cord(
							{ x, y, z: 0.0 },
							{
								x,
								y,
								z: -net.back_depth + y / net.roof_high * back_fall,
							},
						),
					]
				},
			).join()
		},
	).join()
}

## The numbers 0 up to `n`, not counting `n`.
indices : U64 -> List(U64)
indices = |n| List.repeat({}, n).map_with_index(|_, i| i)

expect NetArt.net_parts_at(StoryTime.from_seconds(0.0)).len() == 12 * 7 + 13 * 6 + 12
