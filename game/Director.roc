## The director: which camera is on air, where it stands and what it
## looks at, from the JavaScript scene's `camera_at` and its replay
## cameras. For now the cameras that follow a player or the ball look at
## where that player or the ball will be (marked TODO step 3); the cuts
## land on docs/BEATS.md's times.
import Broadcast
import Story
import pf.Vocabulary

Director := [].{

	## The camera on air at a moment of the broadcast.
	camera_at : Broadcast.Moment -> Vocabulary.Camera
	camera_at = |moment| {
		shot = match moment.shot {
			Live => live_shot_at(moment.players)
			FarSide => far_side_shot_at(moment.story)
			BehindNet => behind_net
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

Vec3 : {
	x : F32,
	y : F32,
	z : F32,
}

## A camera at `eye` looking at `aim`, its vertical field `fov` radians.
Shot : {
	eye : Vec3,
	aim : Vec3,
	fov : F32,
}

## The point `s` of the way from one end to the other.
lerp : { from : Vec3, to : Vec3 }, F32 -> Vec3
lerp = |ends, s| {
	a = ends.from
	b = ends.to
	{
		x: a.x + (b.x - a.x) * s,
		y: a.y + (b.y - a.y) * s,
		z: a.z + (b.z - a.z) * s,
	}
}

smoothstep : F32 -> F32
smoothstep = |t| {
	c = t.max(0.0).min(1.0)
	c * c * (3.0 - 2.0 * c)
}

## The broadcast camera high behind the corner flag.
live_eye : Vec3
live_eye = {
	x: 44.0,
	y: 4.2,
	z: -1.6,
}

## The live director on the players' clock: the shots before the kick from
## Story.director, the wide shot through the kick and the celebration, the
## low camera in front of the line-up, then the fans.
live_shot_at : F32 -> Shot
live_shot_at = |t| {
	lineup_cut = Broadcast.stretched(Story.lineup.at) - Story.lineup.cut_before
	announced = Story.announce.grow + Story.announce.hold + Story.announce.fade
	crowd_at = Broadcast.banner_at + announced + Story.announce.breathe
	if t >= crowd_at {
		fans_shot_at(t - crowd_at)
	} else if t >= lineup_cut {
		lineup_shot
	} else {
		cue = Story.director.keep_if(|c| t >= c.from).last() ?? { from: Story.start, shot: OnTaker }
		into = t - cue.from
		match cue.shot {
			OnTaker => taker_shot_at(t)
			Box => {
				eye: live_eye,
				aim: {
					x: 0.4 - 0.9 * smoothstep(into / 2.2),
					y: 1.1,
					z: 7.5,
				},
				fov: 0.13,
			}
			OverShoulder => {
				eye: {
					x: 40.7,
					y: 2.0,
					z: 4.55 - 0.15 * into,
				},
				aim: {
					x: 28.3,
					y: 1.1,
					z: 5.0,
				},
				fov: 0.36,
			}
			Wide => wide_shot_at(into)
		}
	}
}

## Close on the taker as he walks the ball to the flag, from low by the
## boards behind him. TODO step 3: ease after the taker himself.
taker_shot_at : F32 -> Shot
taker_shot_at = |t| {
	walk = {
		from: {
			x: 27.6,
			y: 0.95,
			z: 7.3,
		},
		to: {
			x: 33.29,
			y: 0.95,
			z: 0.75,
		},
	}
	into = t - Story.start
	{
		eye: {
			x: 42.5,
			y: 2.0,
			z: -3.2,
		},
		aim: lerp(walk, smoothstep(into / 1.9)),
		fov: 0.3 - 0.06 * smoothstep(into / 3.0),
	}
}

## The wide shot, settling from a little tighter on the taker as he runs.
## TODO step 3: follow the ball from the kick, zooming to the header.
wide_shot_at : F32 -> Shot
wide_shot_at = |into| {
	out = smoothstep(into / 1.1)
	settle = {
		from: {
			x: 29.0,
			y: 0.6,
			z: 3.6,
		},
		to: {
			x: 17.0,
			y: 0.2,
			z: 5.2,
		},
	}
	{
		eye: live_eye,
		aim: lerp(settle, out),
		fov: 0.46 + 0.2 * out,
	}
}

## Low by the boards behind the goal line, in front of the fans, so the line
## faces it. TODO step 3: drift in as it forms, then follow the jog back.
lineup_shot : Shot
lineup_shot = {
	eye: {
		x: 31.9,
		y: 2.4,
		z: -3.9,
	},
	aim: {
		x: 23.5,
		y: 1.0,
		z: 3.1,
	},
	fov: 0.56,
}

## The fans in the end stand, from out on the pitch, creeping along the tiers.
fans_shot_at : F32 -> Shot
fans_shot_at = |into| {
	drift = 3.0 * smoothstep(into / Story.announce.crowd)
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

## The first replay, from the far side of the box, high enough to hold every
## player: the ball comes from the flag toward us.
far_side_shot_at : F32 -> Shot
far_side_shot_at = |t| {
	length = Broadcast.goal_in + Story.replay.past_goal - Story.replay.from
	u = smoothstep((t - Story.replay.from) / length)
	sweep = {
		from: {
			x: 8.0,
			y: -1.2,
			z: 4.5,
		},
		to: {
			x: 1.0,
			y: 0.6,
			z: 6.0,
		},
	}
	{
		eye: {
			x: -25.0,
			y: 12.0 - 1.2 * u,
			z: 13.0 - 1.5 * u,
		},
		aim: lerp(sweep, u),
		fov: 0.62,
	}
}

## The second replay, low behind the net off the far post. TODO step 3: drift
## across, between the scorer's head and the ball.
behind_net : Shot
behind_net = {
	eye: {
		x: -2.6,
		y: 2.1,
		z: -5.8,
	},
	aim: {
		x: -0.4,
		y: 1.4,
		z: 4.0,
	},
	fov: 0.5,
}

expect Director.camera_at(Broadcast.moment_at(0.0)).fov_y == 0.3
expect Director.camera_at(Broadcast.moment_at(4.0)).fov_y == 0.13
