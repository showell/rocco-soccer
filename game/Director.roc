## The director: which camera is on air, where it stands and what it looks
## at, from the JavaScript scene's `camera_at`, its live shots and its
## replay cameras. The cuts land on docs/BEATS.md's times.
import Ball
import Beats
import Broadcast
import Ease
import Play
import Runs
import Story
import linalg.Vec3
import pf.Vocabulary

Director := [].{

	## The camera on air at a moment of the broadcast.
	camera_at : Broadcast.Moment -> Vocabulary.Camera
	camera_at = |moment| {
		shot = match moment.shot {
			Live => live_shot_at(moment.players)
			FarSide => far_side_shot_at(moment.story)
			BehindNet => behind_net_shot_at(moment.story)
		}
		{
			eye: shot.eye,
			target: shot.aim,
			up: {
				x: 0.0,
				y: 1.0,
				z: 0.0,
			},
			fov_y: shot.fov,
		}
	}
}

## A camera at `eye` looking at `aim`, its vertical field `fov` radians.
Shot : {
	eye : Vec3.Vec3,
	aim : Vec3.Vec3,
	fov : F32,
}

## The broadcast camera high behind the corner flag.
live_eye : Vec3.Vec3
live_eye = {
	x: 44.0,
	y: 4.2,
	z: -1.6,
}

## The live director on the players' clock: the shots before the kick from
## Story.director, the wide shot through the kick and the celebration, the
## low camera in front of the line-up, then the fans.
live_shot_at : F32 -> Shot
live_shot_at = |t|
	if t >= Beats.crowd_at {
		fans_shot_at(t - Beats.crowd_at)
	} else if t >= Beats.lineup_at - Story.lineup.cut_before {
		lineup_shot_at(t)
	} else {
		cue = Story.director.keep_if(|c| t >= c.from).last() ?? { from: Story.start, shot: OnTaker }
		into = t - cue.from
		match cue.shot {
			OnTaker => taker_shot_at({ t, into })
			Box => {
				eye: live_eye,
				aim: {
					x: 0.4 - 0.9 * Ease.smoothstep(into / 2.2),
					y: 1.1,
					z: 7.5,
				},
				fov: 0.13,
			}
			OverShoulder => {
				at = Runs.place_at(Play.player_at(Play.cast.taker), t)
				{
					eye: {
						x: at.x + 3.4,
						y: 2.0,
						z: at.z + 0.45 - 0.15 * into,
					},
					aim: {
						x: at.x - 9.0,
						y: 1.1,
						z: at.z + 0.9,
					},
					fov: 0.36,
				}
			}
			Wide => wide_shot_at({ t, into })
		}
	}

## Close on the taker as he walks the ball to the flag, from low by the
## boards behind him, easing after him.
taker_shot_at : { t : F32, into : F32 } -> Shot
taker_shot_at = |now| {
	him = Runs.place_at(Play.player_at(Play.cast.taker), now.t - 0.25)
	{
		eye: {
			x: 42.5,
			y: 2.0,
			z: -3.2,
		},
		aim: {
			x: him.x,
			y: 0.95,
			z: him.z,
		},
		fov: 0.3 - 0.06 * Ease.smoothstep(now.into / 3.0),
	}
}

## The wide shot. It settles from a little tighter on the taker as he runs;
## from the kick it follows the ball through its flight (a short average of
## where it has just been, so the pan is smooth), leaning toward the goal
## mouth and zooming in as the ball nears the box, tightest at the header;
## at the celebration it eases onto the scorer.
wide_shot_at : { t : F32, into : F32 } -> Shot
wide_shot_at = |now| {
	t = now.t
	out = Ease.smootherstep(now.into / 1.1)
	settled = {
		eye: live_eye,
		aim: Vec3.lerp(
			{
				x: 29.0,
				y: 0.6,
				z: 3.6,
			},
			{
				x: 17.0,
				y: 0.2,
				z: 5.2,
			},
			out,
		),
		fov: 0.46 + 0.2 * out,
	}
	followed = if (t > Beats.kick_at) following_ball(settled, t) else settled
	party = Ease.smootherstep((t - Beats.celebrate_at) / 1.8)
	if party > 0.0 {
		scorer = Runs.place_at(Play.player_at(Play.cast.scorer), t - 0.3)
		at = {
			x: scorer.x,
			y: 1.0,
			z: scorer.z,
		}
		eye = Vec3.lerp(
			followed.eye,
			Vec3.add(
				at,
				{
					x: 14.0,
					y: 5.0,
					z: -4.0,
				},
			),
			0.6 * party,
		)
		{
			eye,
			aim: Vec3.lerp(followed.aim, at, party),
			fov: followed.fov + (0.45 - followed.fov) * party,
		}
	} else {
		followed
	}
}

## The wide shot following the ball and zooming toward the goal mouth.
following_ball : Shot, F32 -> Shot
following_ball = |shot, t| {
	until = t.min(Beats.goal_at + 0.3)
	trail = [0.0, 1.0, 2.0, 3.0, 4.0].map(|k| Ball.ball_at(until - 0.07 * k))
	chase = Vec3.scale(trail.fold(Vec3.zero, Vec3.add), 0.2)
	zoom = Ease.smootherstep(Ease.clamp01((t - Beats.kick_at) / (Beats.header_at - Beats.kick_at)))
	mouth = Vec3.lerp(Ball.contact, Story.aim, 0.45)
	target = Vec3.lerp(chase, mouth, 0.45 * zoom)
	follow = Ease.smoothstep((t - Beats.kick_at) / 0.35)
	aim = Vec3.lerp(
		shot.aim,
		{ ..target, y: 0.5 * target.y + 0.45 },
		follow,
	)
	{
		..shot,
		aim,
		fov: shot.fov + (follow_tight - shot.fov) * zoom * follow,
	}
}

## The wide shot's field at its tightest, at the header.
follow_tight : F32
follow_tight = 0.15

## Low by the boards behind the goal line, in front of the fans, so the line
## faces it. It drifts in as the line forms, and once the players jog off
## it rises a little and follows them.
lineup_shot_at : F32 -> Shot
lineup_shot_at = |t| {
	count = Story.line.order.len().to_f32()
	middle = Story.line.start.x + Story.line.gap * (count - 1.0) / 2.0
	cut = Beats.lineup_at - Story.lineup.cut_before
	settle = Ease.smootherstep((t - cut) / (Story.lineup.cut_before + 0.6))
	eye = {
		x: middle + 7.6 - 0.8 * settle,
		y: 2.4,
		z: -3.9 + 0.3 * settle,
	}
	aim = {
		x: middle - 0.6,
		y: 1.0,
		z: Story.line.start.z + 1.2,
	}
	away = Ease.smootherstep((t - Beats.banner_at) / 3.5)
	lead = Runs.place_at(Play.player_at(Play.cast.scorer), t)
	{
		eye: { ..eye, y: eye.y + 2.4 * away },
		aim: Vec3.lerp(
			aim,
			{
				x: lead.x - 2.0,
				y: 0.9,
				z: lead.z,
			},
			away,
		),
		fov: 0.56 + 0.04 * away,
	}
}

## The fans in the end stand, from out on the pitch, creeping along the tiers.
fans_shot_at : F32 -> Shot
fans_shot_at = |into| {
	drift = 3.0 * Ease.smoothstep(into / Story.announce.crowd)
	{
		eye: {
			x: 34.0 - drift,
			y: 5.5,
			z: 26.0,
		},
		aim: {
			x: 12.0 - drift,
			y: 2.6,
			z: 0.0,
		},
		fov: 0.6,
	}
}

## How far through a replay's run the story is at `t`, eased.
replay_share : F32 -> F32
replay_share = |t| {
	length = Beats.goal_at + Story.replay.past_goal - Story.replay.from
	Ease.smoothstep((t - Story.replay.from) / length)
}

## The first replay, from the far side of the box, high enough to hold every
## player: the ball comes from the flag toward us.
far_side_shot_at : F32 -> Shot
far_side_shot_at = |t| {
	u = replay_share(t)
	sweep = Vec3.lerp(
		{
			x: 8.0,
			y: -1.2,
			z: 4.5,
		},
		{
			x: 1.0,
			y: 0.6,
			z: 6.0,
		},
		u,
	)
	{
		eye: {
			x: -25.0,
			y: 12.0 - 1.2 * u,
			z: 13.0 - 1.5 * u,
		},
		aim: sweep,
		fov: 0.62,
	}
}

## The second replay, low behind the net off the far post, drifting across
## as it watches between the scorer's head and the ball.
behind_net_shot_at : F32 -> Shot
behind_net_shot_at = |t| {
	u = replay_share(t)
	between = Vec3.lerp(
		Ball.contact,
		Ball.ball_at(t),
		0.4 * Ease.smoothstep((t - Beats.kick_at) / 0.6),
	)
	{
		eye: {
			x: -2.6 + 2.2 * u,
			y: 2.1 + 0.3 * u,
			z: -5.8,
		},
		aim: { ..between, y: 0.6 * between.y + 0.5 },
		fov: 0.5,
	}
}

expect Director.camera_at(Broadcast.moment_at(0.0)).fov_y == 0.3
expect Director.camera_at(Broadcast.moment_at(4.0)).fov_y == 0.13
