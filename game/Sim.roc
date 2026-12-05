## The players simulated: every 1/60 s of Written time (the story at a real
## corner's pace), each player perceives the ball and his three nearest as
## they were a reaction time ago, decides where he wants to go from his role
## and the play's phase, and moves within his body's limits (Body.Mobility);
## bodies that touch are kept apart. The awareness design's first slice, the
## rough cut: the ball still flies its keyed path, the story's paths are the
## places each man means to be, and the play's moments still come from the
## story. Everything is worked out once, when the game is built, into one
## flat list of floats, `tracks`, which the playback reads (Runs).
import Beats
import Body
import Ease
import Intent
import Pitch
import Play
import Steer
import Story
import Tracks
import Who
import Written
import linalg.Vec3

Sim := [].{

	## The steps simulated: from the story's start to the playback's last
	## Written time.
	step_count : U64
	step_count = {
		span = Beats.written_at(Beats.last_at).since(Story.start)
		(span / Tracks.step_seconds).to_u64_wrap() + 2
	}

	## Every player's track, step by step, laid out as Tracks says: a flat
	## list of floats, worked out when the game is built.
	tracks : List(F32)
	tracks = List.repeat({}, Sim.step_count - 1).fold(
		{ bodies: starting, tracks: starting.map(record).join() },
		|run, _| advanced(run),
	).tracks

	## A float of the tracks: `field` of player `who` at step `step`.
	sample : {
		step : U64,
		who : U64,
		field : U64,
	} -> F32
	sample = |at| Sim.tracks.get(Tracks.offset(at)) ?? 0.0

	## A player's place and velocity at Written time `t`, smooth between the
	## steps (a cubic through the two steps' places and velocities).
	motion_at : Who, Written -> { at : Vec3.Vec3, vel : Vec3.Vec3 }
	motion_at = |who, t| {
		into = (t.since(Story.start) / Tracks.step_seconds).max(0.0)
		last = (Sim.step_count - 2).to_f32()
		i = Ease.floor(into).min(last)
		u = (into - i).min(1.0)
		k = i.to_u64_wrap()
		w = Who.index(who)
		get = |step, field| Sim.sample({ step, who: w, field })
		h = Tracks.step_seconds
		hermite = |a, va, b, vb| {
			h00 = 2.0 * u * u * u - 3.0 * u * u + 1.0
			h10 = u * u * u - 2.0 * u * u + u
			h01 = -2.0 * u * u * u + 3.0 * u * u
			h11 = u * u * u - u * u
			h00 * a + h10 * h * va + h01 * b + h11 * h * vb
		}
		x = hermite(
			get(k, 0),
			get(k, 2),
			get(k + 1, 0),
			get(k + 1, 2),
		)
		z = hermite(
			get(k, 1),
			get(k, 3),
			get(k + 1, 1),
			get(k + 1, 3),
		)
		vx = get(k, 2) + (get(k + 1, 2) - get(k, 2)) * u
		vz = get(k, 3) + (get(k + 1, 3) - get(k, 3)) * u
		{
			at: { x, y: 0.0, z },
			vel: {
				x: vx,
				y: 0.0,
				z: vz,
			},
		}
	}
}

## Each player where the story starts him, moving as his path moves.
starting : List(Intent.Mover)
starting = Play.cast.players.map(
	|p| {
		w = Story.start
		{
			who: p.who,
			motion: { at: Steer.flat(Intent.path_place(p, w)), vel: Intent.path_velocity(p, w) },
			footing: Grounded,
			nudged: Own,
		}
	},
)

## A body's floats for the tracks.
record : Intent.Mover -> List(F32)
record = |b| [
	b.motion.at.x,
	b.motion.at.z,
	b.motion.vel.x,
	b.motion.vel.z,
	match b.footing {
		Airborne(_) => 1.0
		Grounded => 0.0
	},
	match b.nudged {
		Nudged => 1.0
		Own => 0.0
	},
]

## The run one step on.
advanced : Intent.Run -> Intent.Run
advanced = |run| {
	step = run.tracks.len() // (Tracks.players * Tracks.fields)
	now = Story.start.plus(step.to_f32() * Tracks.step_seconds)
	moved = run.bodies.map(|b| stepped(b, { run, step, now }))
	shoved = Play.cast.pushes.fold(moved, |bodies, push| shove(bodies, { push, now }))
	radius = Body.mobility_of(Who.Taker).radius
	touched = Steer.contact(shoved.map(|b| b.motion), radius)
	bodies = shoved.map_with_index(
		|b, i|
			match touched.get(i) {
				Ok(t) => {
					nudged = if (t.touch == Touched) Nudged else b.nudged
					{ ..b, motion: t.motion, nudged }
				}
				Err(_) => b
			},
	)
	{ bodies, tracks: List.concat(run.tracks, bodies.map(record).join()) }
}

## One body's step: a take-off if one is due, else a step on the ground
## toward what he wants, or a step in the air on his own momentum.
stepped : Intent.Mover, Intent.Moment -> Intent.Mover
stepped = |b, m| {
	p = Play.player(b.who)
	fresh = { ..b, nudged: Own }
	dt = Tracks.step_seconds
	match (b.footing, take_off(p, m)) {
		(Grounded, TakesOff(leap)) => {
			vel = { x: b.motion.vel.x + leap.push.x, z: b.motion.vel.z + leap.push.z }
			{
				..fresh,
				motion: { at: Steer.plus(b.motion.at, Steer.scaled(vel, dt)), vel },
				footing: Airborne(leap.until),
				nudged: Nudged,
			}
		}
		(Airborne(until), _) if m.step < until => {
			..fresh,
			motion: {
				at: Steer.plus(b.motion.at, Steer.scaled(b.motion.vel, dt)),
				vel: b.motion.vel,
			},
		}
		_ => {
			limits = Body.mobility_of(b.who)
			want = Intent.wanted(p, { body: b, moment: m })
			# Landing, the ground takes back what the legs can't: a landing is
			# recorded as from outside, as a take-off is.
			landed = match b.footing {
				Airborne(_) => Nudged
				Grounded => Own
			}
			# A keeper who has dived lies where he landed.
			is_down = p.role == Goalie and m.now >= Play.dive_from
			{
				..fresh,
				motion: if (is_down) {
					at: b.motion.at,
					vel: { x: 0.0, z: 0.0 },
				} else Steer.moved(b.motion, { want, limits, dt }),
				footing: Grounded,
				nudged: landed,
			}
		}
	}
}

## A take-off due this step: a header's or a defender's jump, or the
## keeper's dive, with the push it gives and the step it lands.
take_off : Play.Player, Intent.Moment -> [TakesOff({ push : Steer.Plane, until : U64 }), Stays]
take_off = |p, m| {
	match p.role {
		Goalie => {
			from = step_of(Play.dive_from)
			if m.step == from {
				air = steps_for(Body.dive_time).to_f32() * Tracks.step_seconds
				me = Intent.path_place(p, m.now)
				side = if (Story.aim.x < me.x) -1.0 else 1.0
				TakesOff({
					push: { x: side * dive_reach.across / air, z: -dive_reach.back / air },
					until: from + steps_for(Body.dive_time),
				})
			} else {
				Stays
			}
		}
		_ =>
			match Play.jump_of(p) {
				Jumps(when) if m.step == step_of(when) =>
					TakesOff({ push: { x: 0.0, z: 0.0 }, until: m.step + steps_for(Body.jump_air) })
				_ => Stays
			}
	}
}

## How many steps a span of Written seconds takes.
steps_for : F32 -> U64
steps_for = |seconds| (seconds / Tracks.step_seconds + 0.5).to_u64_wrap()

## How far the keeper's dive carries him: across the goal toward the
## header's side, and a little back.
dive_reach : { across : F32, back : F32 }
dive_reach = { across: 1.9, back: 0.25 }

## The step a Written time falls in.
step_of : Written -> U64
step_of = |t| (t.since(Story.start) / Tracks.step_seconds + 0.5).to_u64_wrap()

## A shove whose time falls in this step lands, if the pusher can reach the
## other man: he is knocked away at `shove_speed`.
shove : List(Intent.Mover), { push : Play.Push, now : Written } -> List(Intent.Mover)
shove = |bodies, at| {
	push = at.push
	lands = step_of(Beats.written_at(push.at)) == step_of(at.now)
	match (bodies.get(Who.index(push.from)), bodies.get(Who.index(push.to))) {
		(Ok(pusher), Ok(pushed)) if lands => {
			gap = {
				x: pushed.motion.at.x - pusher.motion.at.x,
				z: pushed.motion.at.z - pusher.motion.at.z,
			}
			d = Steer.length(gap)
			if d > shove_reach or d < 0.0001 {
				bodies
			} else {
				kick = Steer.scaled(gap, shove_speed / d)
				knocked = {
					..pushed,
					motion: { ..pushed.motion, vel: Steer.plus(pushed.motion.vel, kick) },
					nudged: Nudged,
				}
				bodies.map_with_index(|b, k| if (k == Who.index(push.to)) knocked else b)
			}
		}
		_ => bodies
	}
}

## How far apart two men can be for one to shove the other, centre to
## centre: arm's length and the two bodies.
shove_reach : F32
shove_reach = 1.3

## How hard a shove knocks a man, in m/s.
shove_speed : F32
shove_speed = 1.0

# The rough cut's plausibility, over every step of the tracks.

## A recorded float of the tracks.
float_at : U64, { who : U64, field : U64 } -> F32
float_at = |step, at| Sim.sample({ step, who: at.who, field: at.field })

## Every step but the first.
later_steps : List(U64)
later_steps = List.repeat({}, Sim.step_count - 1).map_with_index(|_, k| k + 1)

## Every pair of players, once.
pairs : List({ i : U64, j : U64 })
pairs = List.repeat({}, Tracks.players * Tracks.players).map_with_index(
	|_, k| { i: k // Tracks.players, j: k % Tracks.players },
).keep_if(|p| p.i < p.j)

# Nobody overlaps: every two men at least their two radii apart, less 2 cm.
expect {
	reach = 2.0 * Body.mobility_of(Who.Taker).radius - 0.02
	List.repeat({}, Sim.step_count).map_with_index(|_, k| k).all(
		|k|
			pairs.all(
				|p| {
					dx = float_at(k, { who: p.i, field: 0 }) - float_at(k, { who: p.j, field: 0 })
					dz = float_at(k, { who: p.i, field: 1 }) - float_at(k, { who: p.j, field: 1 })
					(dx * dx + dz * dz).sqrt() >= reach
				},
			),
	)
}

## Each player's steps on the ground that nothing outside his legs changed.
own_steps : List({ step : U64, who : U64 })
own_steps = later_steps.map(
	|k| List.repeat({}, Tracks.players).map_with_index(|_, w| { step: k, who: w }),
).join().keep_if(|at| float_at(at.step, { who: at.who, field: 5 }) == 0.0)

## A player's speed and his change of velocity since the step before.
change_at : { step : U64, who : U64 } -> {
	speed : F32,
	accel : F32,
	air : F32,
	was_air : F32,
}
change_at = |at| {
	f = |step, field| float_at(step, { who: at.who, field })
	vx = f(at.step, 2)
	vz = f(at.step, 3)
	dvx = vx - f(at.step - 1, 2)
	dvz = vz - f(at.step - 1, 3)
	{
		speed: (vx * vx + vz * vz).sqrt(),
		accel: (dvx * dvx + dvz * dvz).sqrt() / Tracks.step_seconds,
		air: f(at.step, 4),
		was_air: f(at.step - 1, 4),
	}
}

# Nobody on the ground exceeds his limits on his own: his top speed, and
# his drive or braking with his sideways acceleration at once (touches,
# shoves and take-offs are recorded apart; a man in the air keeps the speed
# he took off with).
expect {
	own_steps.all(
		|at| {
			c = change_at(at)
			lim = Body.mobility_of(Who.all.get(at.who) ?? Who.Taker)
			lengthwise = lim.drive.max(lim.braking)
			most = (lengthwise * lengthwise + lim.lateral * lim.lateral).sqrt()
			c.air == 1.0 or (c.speed <= lim.top + 0.01 and c.accel <= most + 0.01)
		},
	)
}

# Nobody is steered in the air: on his own, his velocity holds.
expect own_steps.all(
	|at| {
		c = change_at(at)
		c.air == 0.0 or c.was_air == 0.0 or c.accel < 0.001
	},
)

## Every step.
all_steps : List(U64)
all_steps = List.repeat({}, Sim.step_count).map_with_index(|_, k| k)

# The keeper stays in his goal: within a stride of the posts and the line
# all the way through, dive and all.
expect {
	keeper = Who.index(Who.Keeper)
	all_steps.all(
		|k| {
			x = float_at(k, { who: keeper, field: 0 })
			z = float_at(k, { who: keeper, field: 1 })
			x.abs() <= Pitch.goal_half + 1.0 and z >= -0.6 and z <= 3.0
		},
	)
}

# He lands where his dive says: across and back by its reach (and what he
# was already moving), and lies there.
expect {
	keeper = Who.index(Who.Keeper)
	from = step_of(Play.dive_from)
	until = from + steps_for(Body.dive_time)
	place = |k| {
		x: float_at(k, { who: keeper, field: 0 }),
		z: float_at(k, { who: keeper, field: 1 }),
	}
	moved = Steer.length({ x: place(until).x - place(from).x, z: place(until).z - place(from).z })
	reach = Steer.length({ x: dive_reach.across, z: dive_reach.back })
	still = Steer.length({
		x: place(until + 60).x - place(until).x,
		z: place(until + 60).z - place(until).z,
	})
	(moved - reach).abs() < 0.3 and still < 0.05
}

# Nobody leaves the ground faster than he can run.
expect all_steps.all(
	|k|
		List.repeat({}, Tracks.players).map_with_index(|_, w| w).all(
			|w| {
				air = float_at(k, { who: w, field: 4 })
				vx = float_at(k, { who: w, field: 2 })
				vz = float_at(k, { who: w, field: 3 })
				top = Body.mobility_of(Who.all.get(w) ?? Who.Keeper).top
				air == 0.0 or (vx * vx + vz * vz).sqrt() <= top
			},
		),
)

# The line has formed by GOAL: just before the first man jogs off, the six
# are within half a metre of their slots and nearly still.
expect {
	k = step_of(Beats.written_at(Beats.banner_at)) - 1
	Play.cast.players.all(
		|p|
			match p.line {
				InLine(line) => {
					w = Who.index(p.who)
					dx = float_at(k, { who: w, field: 0 }) - line.slot.x
					dz = float_at(k, { who: w, field: 1 }) - line.slot.z
					vx = float_at(k, { who: w, field: 2 })
					vz = float_at(k, { who: w, field: 3 })
					(dx * dx + dz * dz).sqrt() < 0.5 and (vx * vx + vz * vz).sqrt() < 0.3
				}
				Out => Bool.True
			},
	)
}

# The taker places the ball from close in front of it, standing: as it goes
# down he is half a metre from its spot, give or take, and nearly still.
expect {
	taker = Play.player(Who.Taker)
	w = Who.index(Who.Taker)
	placed_at = match taker.role {
		Kicker(kicker) => Ok(kicker.places)
		_ => Err(NoKicker)
	}
	match placed_at {
		Ok(places) => {
			k = step_of(Beats.written_at(places))
			dx = float_at(k, { who: w, field: 0 }) - Play.cast.spot.x
			dz = float_at(k, { who: w, field: 1 }) - Play.cast.spot.z
			vx = float_at(k, { who: w, field: 2 })
			vz = float_at(k, { who: w, field: 3 })
			d = (dx * dx + dz * dz).sqrt()
			d > 0.3 and d < 0.8 and (vx * vx + vz * vz).sqrt() < 0.3
		}
		Err(_) => Bool.False
	}
}
