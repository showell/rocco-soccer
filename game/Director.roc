## The director: which camera is on air, where it stands and what it looks
## at, from the JavaScript scene's `camera_at`, its live shots and its
## replay cameras. The cuts land on docs/BEATS.md's times.
import Ball
import Beats
import Broadcast
import Ease
import Play
import PlayersTime
import Runs
import Story
import StoryTime
import WallTime
import Who
import linalg.Vec3
import pf.Vocabulary

Director := [].{

	## The camera on air at a moment of the broadcast.
	camera_at : Broadcast.Moment -> Vocabulary.Camera
	camera_at = |moment| {
		shot = match Director.cut_at(moment) {
			Live(cut) => live_shot_at({ t: moment.players, story: moment.story }, cut)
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

	## Which camera is on air at a moment: in the live play, the shot of
	## the director's that it is in and how long it has been on; in a replay,
	## its camera.
	cut_at : Broadcast.Moment -> [
		Live({ shot : LiveShot, into : F32 }),
		FarSide,
		BehindNet,
	]
	cut_at = |moment|
		match moment.shot {
			Live => Live(live_cut_at(moment.players))
			FarSide => FarSide
			BehindNet => BehindNet
		}

	## The live director's shots: the four of Story.director before the
	## kick, the low camera in front of the line-up, and the fans.
	LiveShot : [OnTaker, Box, OverShoulder, Wide, LineUp, Fans]
}

## The live shot on air at `t` on the players' clock, and how long it has
## been on.
live_cut_at : PlayersTime -> { shot : Director.LiveShot, into : F32 }
live_cut_at = |t| {
	lineup_cut = Beats.lineup_at.plus(-Story.lineup.cut_before)
	if t >= Beats.crowd_at {
		{ shot: Fans, into: t.since(Beats.crowd_at) }
	} else if t >= lineup_cut {
		{ shot: LineUp, into: t.since(lineup_cut) }
	} else {
		cues = Story.director.map(|c| { from: Beats.players_time(c.from), shot: c.shot })
		match cues.keep_if(|c| t >= c.from).last() {
			Ok(cue) => {
				shot = match cue.shot {
					OnTaker => OnTaker
					Box => Box
					OverShoulder => OverShoulder
					Wide => Wide
				}
				{ shot, into: t.since(cue.from) }
			}
			Err(_) => { shot: OnTaker, into: 0.0 }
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
## low camera in front of the line-up, then the fans. The ball it follows
## is on the story's clock, which runs on through the disbelief beat.
live_shot_at : Now, { shot : Director.LiveShot, into : F32 } -> Shot
live_shot_at = |now, cut| {
	t = now.t
	into = cut.into
	match cut.shot {
		Fans => fans_shot_at(into)
		LineUp => lineup_shot_at(t)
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
			at = Runs.place_at(Play.player(Who.Taker), t)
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
		Wide => wide_shot_at(now, into)
	}
}

## A moment of the live play on the players' clock and the story's.
Now : { t : PlayersTime, story : StoryTime }

## Close on the taker as he walks the ball to the flag, from low by the
## boards behind him, easing after him.
taker_shot_at : { t : PlayersTime, into : F32 } -> Shot
taker_shot_at = |now| {
	him = Runs.place_at(Play.player(Who.Taker), now.t.plus(-0.25))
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
wide_shot_at : Now, F32 -> Shot
wide_shot_at = |now, into| {
	t = now.t
	out = Ease.smootherstep(into / 1.1)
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
	followed = if (t > Beats.kick.players) following_ball(settled, now) else settled
	party = Ease.smootherstep(t.since(Beats.celebrate.players) / 1.8)
	if party > 0.0 {
		scorer = Runs.place_at(Play.player(Who.Scorer), t.plus(-0.3))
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
following_ball : Shot, Now -> Shot
following_ball = |shot, now| {
	t = now.t
	until = now.story.earlier(Beats.goal.story.plus(0.3))
	trail = [0.0, 1.0, 2.0, 3.0, 4.0].map(|k| Ball.ball_at(until.plus(-0.07 * k)))
	chase = Vec3.scale(trail.fold(Vec3.zero, Vec3.add), 0.2)
	flight = Beats.header.players.since(Beats.kick.players)
	zoom = Ease.smootherstep(Ease.clamp01(t.since(Beats.kick.players) / flight))
	mouth = Vec3.lerp(Ball.contact, Story.aim, 0.45)
	target = Vec3.lerp(chase, mouth, 0.45 * zoom)
	follow = Ease.smoothstep(t.since(Beats.kick.players) / 0.35)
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
lineup_shot_at : PlayersTime -> Shot
lineup_shot_at = |t| {
	count = Story.line.order.len().to_f32()
	middle = Story.line.start.x + Story.line.gap * (count - 1.0) / 2.0
	before = Story.lineup.cut_before
	settle = Ease.smootherstep((t.since(Beats.lineup_at) + before) / (before + 0.6))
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
	away = Ease.smootherstep(t.since(Beats.banner_at) / 3.5)
	lead = Runs.place_at(Play.player(Who.Scorer), t)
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
replay_share : StoryTime -> F32
replay_share = |t| {
	length = Beats.goal.story.plus(Story.replay.past_goal).since(Broadcast.replay_from)
	Ease.smoothstep(t.since(Broadcast.replay_from) / length)
}

## The first replay, from the far side of the box, high enough to hold every
## player: the ball comes from the flag toward us.
far_side_shot_at : StoryTime -> Shot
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
behind_net_shot_at : StoryTime -> Shot
behind_net_shot_at = |t| {
	u = replay_share(t)
	between = Vec3.lerp(
		Ball.contact,
		Ball.ball_at(t),
		0.4 * Ease.smoothstep(t.since(Beats.kick.story) / 0.6),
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

expect Director.camera_at(Broadcast.moment_at(WallTime.from_seconds(0.0))).fov_y == 0.3
expect Director.camera_at(Broadcast.moment_at(WallTime.from_seconds(4.0))).fov_y == 0.13
