## The director: which camera is on air, where it stands and what it looks
## at. Its shots before the kick are docs/BEHAVIOR.md's: in front of the
## goal on the jostle, then one corner camera on the taker that zooms out to
## every player and, from the kick, in on the goal mouth with the ball. From
## the celebration on it is the JavaScript scene's `camera_at` (its replay
## cameras are cut for now). The cuts land on docs/BEATS.md's times.
import Actions
import Ball
import Beats
import Broadcast
import Ease
import Framing
import Pitch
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
		shot = live_shot_at({ t: moment.players, story: moment.story }, Director.cut_at(moment))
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

	## The director's shot on air at a moment, and how long it has been on.
	cut_at : Broadcast.Moment -> { shot : LiveShot, into : F32 }
	cut_at = |moment| live_cut_at(moment.players)

	## The live director's shots: the two of Story.director before the
	## kick (the corner camera runs on through the flight and the
	## celebration), the low camera in front of the line-up, and the fans.
	LiveShot : [Goal, Corner, LineUp, Fans]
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
					Goal => Goal
					Corner => Corner
				}
				{ shot, into: t.since(cue.from) }
			}
			Err(_) => { shot: Goal, into: 0.0 }
		}
	}
}

## A camera at `eye` looking at `aim`, its vertical field `fov` radians.
Shot : {
	eye : Vec3.Vec3,
	aim : Vec3.Vec3,
	fov : F32,
}

## The live director on the players' clock: the goal camera, then the
## corner camera through the kick and the celebration, the low camera in
## front of the line-up, then the fans. The ball the corner camera follows
## is on the story's clock, which runs on through the disbelief beat.
live_shot_at : Now, { shot : Director.LiveShot, into : F32 } -> Shot
live_shot_at = |now, cut|
	match cut.shot {
		Fans => fans_shot_at(cut.into)
		LineUp => lineup_shot_at(now.t)
		Goal => goal_shot_at(cut.into)
		Corner => corner_shot_at(now)
	}

## A moment of the live play on the players' clock and the story's.
Now : { t : PlayersTime, story : StoryTime }

## In front of the goal, looking out at the box as the players jostle: high
## behind the net, over the crossbar, drifting a little across. The taker
## walks the ball to the corner off to the side, out of the frame.
goal_shot_at : F32 -> Shot
goal_shot_at = |into| {
	drift = Ease.smoothstep(into / 3.0)
	{
		eye: {
			x: -0.8 + 0.8 * drift,
			y: 5.0,
			z: -2.7,
		},
		aim: {
			x: 2.0 + 0.6 * drift,
			y: 0.6,
			z: 11.0,
		},
		fov: 0.8,
	}
}

## The corner camera, one shot from the taker's placing to the celebration.
## Close on the taker from low behind the corner flag, his whole body in the
## frame as he places the ball, backs off and surveys (the field widens as
## he comes nearer, so he stays the same size); a breath into his survey it
## rises, pulls back and zooms out to the wide frame that holds every
## player, the taker in the foreground and the box beyond him, and holds it
## through the run-up; from the kick it follows the ball and zooms in on
## the goal mouth; at the celebration it eases onto the scorer.
corner_shot_at : Now -> Shot
corner_shot_at = |now| {
	t = now.t
	him = seen_at(Who.Taker, t, 0.1)
	close = {
		eye: ritual_eye,
		aim: { ..him, y: 0.85 },
		fov: ritual_height / Vec3.length(Vec3.sub({ ..him, y: ritual_eye.y }, ritual_eye)),
	}
	out = Ease.smootherstep(t.since(Beats.players_time(Story.zoom_out.from)) / Story.zoom_out.takes)
	settled = {
		eye: Vec3.lerp(close.eye, live_eye, out),
		aim: Vec3.lerp(close.aim, wide_aim, out),
		fov: close.fov + (wide_fov - close.fov) * out,
	}
	followed = if (t > Beats.kick.players) following_ball(settled, now) else settled
	party = Ease.smootherstep(t.since(Beats.celebrate.players) / 4.0)
	if party > 0.0 {
		scorer = seen_at(Who.Scorer, t.plus(-0.3), 0.2)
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
			0.35 * party,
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

## Where the corner camera sees a player at `t`: the average of five
## places he has been at, `every` seconds apart before it, so the camera
## eases after him and never jerks with his steps.
seen_at : Who, PlayersTime, F32 -> Vec3.Vec3
seen_at = |who, t, every| {
	player = Play.player(who)
	trail = [1.0, 2.0, 3.0, 4.0, 5.0].map(|k| Runs.place_at(player, t.plus(-every * k)))
	Vec3.scale(trail.fold(Vec3.zero, Vec3.add), 0.2)
}

## The corner camera close on the taker: low behind the corner flag, out
## past the touchline, so as he surveys he is in front of it with the box
## beyond him; the frame `ritual_height` metres tall where he stands.
ritual_eye : Vec3.Vec3
ritual_eye = {
	x: 42.5,
	y: 1.9,
	z: 3.4,
}

ritual_height : F32
ritual_height = 3.4

## The corner camera pulled out: high behind the corner flag, looking
## across the box, every player in the frame.
live_eye : Vec3.Vec3
live_eye = {
	x: 46.0,
	y: 3.6,
	z: 1.0,
}

wide_aim : Vec3.Vec3
wide_aim = {
	x: 16.0,
	y: 0.4,
	z: 5.8,
}

wide_fov : F32
wide_fov = 0.68

## The corner camera, pulled out, following the ball and zooming toward
## the goal mouth: it turns onto the ball over 0.9 s from the kick, so the
## pan starts gently.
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
	follow = Ease.smoothstep(t.since(Beats.kick.players) / 0.9)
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

## The corner camera's field at its tightest, at the header.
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


# The director's tests: the frames of the loop, through the camera on air.

## The camera on air at wall second `s`, and its shot.
camera_at_wall : F32 -> Vocabulary.Camera
camera_at_wall = |s| Director.camera_at(Broadcast.moment_at(WallTime.from_seconds(s)))

shot_at_wall : F32 -> Director.LiveShot
shot_at_wall = |s| Director.cut_at(Broadcast.moment_at(WallTime.from_seconds(s))).shot

## The wall second a time on the players' clock is on air at.
wall_of : PlayersTime -> F32
wall_of = |t| Beats.story_when(t).since(Beats.start.story)

## Wall seconds from `from` up to `to`, `every` apart.
frames : { from : F32, to : F32, every : F32 } -> List(F32)
frames = |span| {
	count = Ease.floor((span.to - span.from) / span.every).to_u64_wrap() + 1
	List.repeat({}, count).map_with_index(|_, i| span.from + span.every * i.to_f32())
}

## Every frame of the loop, at 60 a second.
loop_frames : List(F32)
loop_frames = List.repeat({}, Broadcast.frame_count).map_with_index(|_, i| i.to_f32() / Broadcast.frame_rate)

## A player's feet and the top of his head at wall second `s`.
body_at : Who, F32 -> List(Vec3.Vec3)
body_at = |who, s| {
	at = Runs.place_at(Play.player(who), Broadcast.moment_at(WallTime.from_seconds(s)).players)
	[{ ..at, y: 0.0 }, { ..at, y: 1.9 }]
}

## Whether the whole of `who` is in the frame at wall second `s`.
whole_in_frame : Who, F32, F32 -> Bool
whole_in_frame = |who, s, margin| {
	camera = camera_at_wall(s)
	body_at(who, s).all(|p| Framing.in_frame(camera, p, margin))
}

## The cut to the corner camera, on the players' clock.
corner_cut : PlayersTime
corner_cut =
	match Story.director.get(1) {
		Ok(cue) => Beats.players_time(cue.from)
		Err(_) => crash "Director's tests: Story.director has no second shot"
	}

## When the taker places the ball, on the players' clock.
taker_places : PlayersTime
taker_places =
	match (Play.player(Who.Taker)).role {
		Kicker(kicker) => kicker.places
		_ => crash "Director's tests: Who.Taker is no Kicker in Squads"
	}

shot_name : Director.LiveShot -> Str
shot_name = |shot|
	match shot {
		Goal => "Goal"
		Corner => "Corner"
		LineUp => "LineUp"
		Fans => "Fans"
	}

## The shots in the order they come on air over the loop, a cut between each.
shot_list : List(Str)
shot_list = loop_frames.map(|s| shot_name(shot_at_wall(s))).fold(
	[],
	|list, name|
		match list.last() {
			Ok(previous) if previous == name => list
			_ => list.append(name)
		},
)

# BEHAVIOR.md's shot list: four shots, each on once, so nothing else cuts;
# the corner camera is one shot from before the taker bends to place the
# ball until the line-up.
expect shot_list == ["Goal", "Corner", "LineUp", "Fans"]
expect shot_at_wall(wall_of(taker_places.plus(Actions.placing.bends - 0.1))) == Corner
expect shot_at_wall(wall_of(Beats.celebrate.players.plus(3.0))) == Corner

# Check 1: the scene opens in front of the goal, behind its line and between
# its posts, looking out at the box, and every man more than 4 m out is
# whole in the frame while the players jostle.
expect {
	camera = camera_at_wall(0.0)
	camera.eye.z < 0.0 and camera.eye.x.abs() < Pitch.goal_half and camera.target.z > 8.0
}
expect frames({ from: 0.0, to: wall_of(corner_cut) - 0.05, every: 0.25 }).all(
	|s| Who.all.all(
		|who| {
			at = Runs.place_at(Play.player(who), Broadcast.moment_at(WallTime.from_seconds(s)).players)
			at.z <= 4.0 or whole_in_frame(who, s, 0.02)
		},
	),
)

# Check 2: the corner camera holds the whole taker from the cut, through
# his placing, step back and survey, and the zoom out, to the kick.
expect frames({ from: wall_of(corner_cut), to: wall_of(Beats.kick.players), every: 1.0 / 60.0 }).all(
	|s| whole_in_frame(Who.Taker, s, 0.05),
)

# Check 2: when the zoom out is done every player is whole in the frame, and
# stays so through the run-up to the kick.
expect {
	done = Beats.players_time(Story.zoom_out.from).plus(Story.zoom_out.takes)
	frames({ from: wall_of(done), to: wall_of(Beats.kick.players), every: 0.1 }).all(
		|s| Who.all.all(|who| whole_in_frame(who, s, 0.03)),
	)
}

# Check 10: from the kick until it is in the net the ball is in every frame,
# kept out of the outer tenth of the picture.
expect frames({ from: wall_of(Beats.kick.players), to: Beats.goal.story.since(Beats.start.story), every: 1.0 / 60.0 }).all(
	|s| Framing.in_frame(camera_at_wall(s), Ball.ball_at(Beats.start.story.plus(s)), 0.1),
)

# Check 10: the camera zooms in on the goal mouth: at the header its field
# is under half what it was at the kick, and the mouth is in the frame.
expect {
	kick = camera_at_wall(wall_of(Beats.kick.players))
	header = camera_at_wall(wall_of(Beats.header.players))
	mouth = { x: 0.0, y: 1.2, z: 0.0 }
	header.fov_y < 0.5 * kick.fov_y and Framing.in_frame(header, mouth, 0.05)
}

## The camera's moves between two frames `dt` apart: the eye's speed (m/s),
## the line of sight's turn (rad/s) and the field's change (rad/s).
Rates : { eye : F32, turn : F32, fov : F32 }

rates_between : Vocabulary.Camera, Vocabulary.Camera, F32 -> Rates
rates_between = |a, b, dt| {
	sight = |c| Vec3.normalize(Vec3.sub(c.target, c.eye))
	{
		eye: Vec3.length(Vec3.sub(b.eye, a.eye)) / dt,
		turn: Vec3.length(Vec3.sub(sight(b), sight(a))) / dt,
		fov: (b.fov_y - a.fov_y).abs() / dt,
	}
}

## A frame's camera reduced to what moves: its eye, its line of sight (a
## unit vector) and its field.
Pose : { eye : Vec3.Vec3, sight : Vec3.Vec3, fov : F32 }

pose_at : F32 -> { shot : Str, pose : Pose }
pose_at = |s| {
	c = camera_at_wall(s)
	{ shot: shot_name(shot_at_wall(s)), pose: { eye: c.eye, sight: Vec3.normalize(Vec3.sub(c.target, c.eye)), fov: c.fov_y } }
}

## The most each of the camera's rates reaches over the loop, from frames
## `dt` apart, never across a cut: `speed` from two frames (the eye in m/s,
## the line of sight's turn and the field's change in rad/s) and `accel`
## from three (their changes a second).
worst : F32, { from : F32, to : F32 } -> { speed : Rates, accel : Rates }
worst = |dt, span| {
	poses = frames({ from: span.from, to: span.to - dt, every: dt }).map(pose_at)
	zero = { eye: 0.0, turn: 0.0, fov: 0.0 }
	most = |m, r| { eye: m.eye.max(r.eye), turn: m.turn.max(r.turn), fov: m.fov.max(r.fov) }
	poses.map_with_index(|p, i| (p, i)).fold(
		{ speed: zero, accel: zero },
		|acc, (c, i)| {
			back = |k| if (i >= k) poses.get(i - k) else Err(OutOfBounds)
			match (back(1), back(2)) {
				(Ok(b), Ok(a)) if a.shot == c.shot and b.shot == c.shot => {
					speed = {
						eye: Vec3.length(Vec3.sub(c.pose.eye, b.pose.eye)) / dt,
						turn: Vec3.length(Vec3.sub(c.pose.sight, b.pose.sight)) / dt,
						fov: (c.pose.fov - b.pose.fov).abs() / dt,
					}
					bend = |x, y, z| Vec3.length(Vec3.add(Vec3.sub(z, Vec3.scale(y, 2.0)), x)) / (dt * dt)
					accel = {
						eye: bend(a.pose.eye, b.pose.eye, c.pose.eye),
						turn: bend(a.pose.sight, b.pose.sight, c.pose.sight),
						fov: (c.pose.fov - 2.0 * b.pose.fov + a.pose.fov).abs() / (dt * dt),
					}
					{ speed: most(acc.speed, speed), accel: most(acc.accel, accel) }
				}
				_ => acc
			}
		},
	)
}

## The camera's limits, so nothing jerks: the eye's speed (m/s) and
## acceleration (m/s²), the line of sight's turn (rad/s) and its change a
## second, and the field's.
limits : { speed : Rates, accel : Rates }
limits = {
	speed: { eye: 5.0, turn: 0.6, fov: 0.5 },
	accel: { eye: 6.0, turn: 2.0, fov: 1.0 },
}

within : Rates, Rates -> Bool
within = |r, limit| r.eye <= limit.eye and r.turn <= limit.turn and r.fov <= limit.fov

## The whole loop, its last frame left out.
whole_loop : { from : F32, to : F32 }
whole_loop = { from: 0.0, to: Broadcast.cycle }

# Smooth moves: every frame to the next inside a shot keeps to the speed
# limits (so no shot hides a cut), and every three frames a twentieth of a
# second apart keep to the acceleration limits.
expect within(worst(1.0 / 60.0, whole_loop).speed, limits.speed)
expect within(worst(0.05, whole_loop).accel, limits.accel)
