## A player's mind in the simulation: what he wants to do at each step,
## from his role, the play's phase and what he perceived (the ball and his
## three nearest, as they were a reaction time ago). The awareness design's
## rough cut: the story's paths are the places each man means to be; the
## kicker goes to the ball for his kick; a marker keeps goal-side of the man
## he marks as he last saw him; while the ball is in the air the men near
## where it comes down go for it; and every man keeps out of the others'
## way. Sim moves him toward it within his body's limits.
import Beats
import Body
import Ease
import Path
import Play
import PlayersTime
import Steer
import Tracks
import Who
import Written
import linalg.Quat
import linalg.Vec3

Intent := [].{

	## A body in the simulation: where he is and how he moves, whether he is in
	## the air (and until which step), and whether something outside his legs
	## changed his velocity this step.
	Mover : {
		who : Who,
		motion : Steer.Motion,
		footing : [Grounded, Airborne(U64)],
		nudged : [Own, Nudged],
	}

	## A run so far: the bodies now, and the tracks to here.
	Run : { bodies : List(Mover), tracks : List(F32) }

	## What a body knows at a step: the run so far (his memory of what he saw),
	## the step and its Written time.
	Moment : {
		run : Run,
		step : U64,
		now : Written,
	}

	## The velocity a player wants at a step: his intent's, and a push out of
	## the way of the men nearest him.
	wanted : Play.Player, { body : Intent.Mover, moment : Intent.Moment } -> Steer.Plane
	wanted = |p, at| Steer.plus(intent_velocity(p, at), avoidance(at.body, at.moment))

	## Where a player's path puts him at Written time `t`.
	path_place : Play.Player, Written -> Vec3.Vec3
	path_place = |p, t| {
		pt = Beats.players_time(t)
		match p.line {
			InLine(line) if pt > line.jog_from => Path.point_at(line.jog, pt)
			_ => Path.point_at(p.path, pt)
		}
	}

	## How fast a player's path moves at Written time `t`, per Written second.
	path_velocity : Play.Player, Written -> Steer.Plane
	path_velocity = |p, t| {
		ahead = Intent.path_place(p, t.plus(0.02))
		behind = Intent.path_place(p, t.plus(-0.02))
		{ x: (ahead.x - behind.x) / 0.04, z: (ahead.z - behind.z) / 0.04 }
	}
}

## The velocity a player wants from his role and the play's phase: to be
## where his path says, the kicker at the ball for his kick, a marker
## goal-side of the man he marks as he last saw him, and, while the ball is
## in the air, the men near where it will come down going for it.
intent_velocity : Play.Player, { body : Intent.Mover, moment : Intent.Moment } -> Steer.Plane
intent_velocity = |p, at| {
	m = at.moment
	t = Beats.players_time(m.now)
	place = Intent.path_place(p, m.now)
	going = Intent.path_velocity(p, m.now)
	aimed = match p.role {
		Kicker(_) => {
			set_up = Vec3.sub(
				{ ..Play.cast.spot, y: 0.0 },
				Quat.rotate(kick_ball_from_root, Path.facing_turn(Play.cast.chord)),
			)
			near = Ease.window(
				t.since(Beats.kick.players),
				{
					from: -0.6,
					to: 0.12,
					fade_in: 0.45,
					fade_out: 0.3,
				},
			)
			{ place: Vec3.lerp(place, set_up, near), going: Steer.scaled(going, 1.0 - near) }
		}
		Defender(Marks(mark)) => marking(mark, { place, going, moment: m })
		_ => { place, going }
	}
	chased = going_for_the_ball(p, { aimed, body: at.body, t })
	limits = Body.mobility_of(p.who)
	match p.line {
		# From the celebration on, each man of the line makes for his slot at
		# his own pace and stops there, until he jogs off.
		InLine(line) if t >= Beats.celebrate.players and t < line.jog_from =>
			Steer.arriving(
				at.body.motion,
				{
					target: line.slot,
					cap: directed * limits.top,
					braking: limits.braking,
				},
			)
		# A target that stands still is arrived at, braking in time; a moving
		# one is tracked.
		_ if Steer.length(chased.going) < 0.05 => Steer.arriving(
			at.body.motion,
			{
				target: Steer.flat(chased.place),
				cap: limits.top,
				braking: limits.braking,
			},
		)
		_ => Steer.tracking(
			at.body.motion,
			{
				target: Steer.flat(chased.place),
				target_vel: chased.going,
				cap: limits.top,
			},
		)
	}
}

## A directed run's share of a man's top speed (facts.md: match peaks are
## about 0.85 to 0.9 of a sprint test's).
directed : F32
directed = 0.85

## A marker's aim: goal-side of the man he marks, as he saw him a reaction
## ago and `lag` more, blended in over the mark's span.
marking : Play.Mark,
{
	place : Vec3.Vec3,
	going : Steer.Plane,
	moment : Intent.Moment,
} -> { place : Vec3.Vec3, going : Steer.Plane }
marking = |mark, near| {
	t = Beats.players_time(near.moment.now)
	is_on_from_start = mark.from <= PlayersTime.from_seconds(0.0)
	coming = if (is_on_from_start) 1.0 else Ease.smoothstep(t.since(mark.from) / 0.4)
	weight = coming * Ease.smoothstep(mark.to.since(t) / 0.5)
	flight = Beats.header.players.since(Beats.kick.players)
	lag = mark.lag + mark.slips * Ease.smoothstep(t.since(Beats.kick.players) / flight)
	reaction = Body.mobility_of(Who.Marker).reaction
	seen = seen_place(near.moment, { who: mark.who, ago: reaction + lag })
	target = {
		x: seen.x + mark.offset.x,
		y: 0.0,
		z: seen.z + mark.offset.z,
	}
	{ place: Vec3.lerp(near.place, target, weight), going: Steer.scaled(near.going, 1.0 - weight) }
}

## While the ball is in the air, the men within reach of where it will come
## down go half way toward it, more as it nears; the kicker and the keeper
## keep to their own.
going_for_the_ball : Play.Player,
{
	aimed : { place : Vec3.Vec3, going : Steer.Plane },
	body : Intent.Mover,
	t : PlayersTime,
} -> { place : Vec3.Vec3, going : Steer.Plane }
going_for_the_ball = |p, near| {
	meet = Play.guess_contact
	flight = Beats.header.players.since(Beats.kick.players)
	into = Ease.smoothstep(near.t.since(Beats.kick.players) / flight)
	over = Ease.smoothstep(Beats.goal.players.since(near.t) / 0.3)
	reach = Steer.length({ x: near.body.motion.at.x - meet.x, z: near.body.motion.at.z - meet.z })
	is_chaser = match p.role {
		Kicker(_) | Goalie => Bool.False
		_ => reach < chase_reach
	}
	if is_chaser and into > 0.0 {
		weight = 0.5 * into * over
		{
			place: Vec3.lerp(near.aimed.place, { ..meet, y: 0.0 }, weight),
			going: Steer.scaled(near.aimed.going, 1.0 - weight),
		}
	} else {
		near.aimed
	}
}

## How near where the ball comes down a man must be to go for it.
chase_reach : F32
chase_reach = 6.0

## A push away from the three nearest men as he saw them a reaction ago,
## when they are inside his personal space.
avoidance : Intent.Mover, Intent.Moment -> Steer.Plane
avoidance = |b, m| {
	reaction = Body.mobility_of(b.who).reaction
	others = Who.all.keep_if(|w| w != b.who).map(|w| seen_place(m, { who: w, ago: reaction }))
	me = b.motion.at
	nearest = others.sort_with(
		|a, c| (
			distance(
				me,
				a,
			) - distance(me, c)
		)
			|> compare_floats,
	).take_first(3)
	Steer.separation(me, { others: nearest, space: personal_space })
}

## The room a player keeps round him, in metres.
personal_space : F32
personal_space = 0.9

## Where `who` was `ago` seconds before this step, as the tracks recorded
## him (his start before the tracks begin).
seen_place : Intent.Moment, { who : Who, ago : F32 } -> Steer.Plane
seen_place = |m, look| {
	back = (look.ago / Tracks.step_seconds + 0.5).to_u64_wrap()
	step = if (m.step > back) m.step - back else 0
	i = Who.index(look.who)
	tracks = m.run.tracks
	base = Tracks.offset({ step, who: i, field: 0 })
	{ x: tracks.get(base) ?? 0.0, z: tracks.get(base + 1) ?? 0.0 }
}

## Where the ball sits from the taker's root as he strikes it, in his frame.
kick_ball_from_root : Vec3.Vec3
kick_ball_from_root = {
	x: -0.1,
	y: 0.0,
	z: 0.56,
}

distance : Steer.Plane, Steer.Plane -> F32
distance = |a, b| Steer.length({ x: a.x - b.x, z: a.z - b.z })

compare_floats : F32 -> [Before, Same, After]
compare_floats = |d| if (d < 0.0) Before else if (d > 0.0) After else Same
