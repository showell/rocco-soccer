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
import Mind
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

	## When a player took off for a jump, as his track says: the first step
	## he leaves the ground (the keeper's dive is the keeper's own).
	jump_of : Who -> [Jumps(Written), Stays]
	jump_of = |who| takeoffs.get(Who.index(who)) ?? Stays

	## Which way a player's body faces at Written time `t` and his look off
	## it (Mind.Mover), as yaws, turned the short way between the steps.
	bearing_at : Who, Written -> { facing : F32, look : F32 }
	bearing_at = |who, t| {
		into = (t.since(Story.start) / Tracks.step_seconds).max(0.0)
		last = (Sim.step_count - 2).to_f32()
		i = Ease.floor(into).min(last)
		u = (into - i).min(1.0)
		k = i.to_u64_wrap()
		get = |step, field| Sim.sample({ step, who: Who.index(who), field })
		between = |field| {
			a = get(k, field)
			a + u * Steer.turn_between(a, get(k + 1, field))
		}
		{ facing: between(Tracks.facing), look: between(Tracks.look) }
	}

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
			get(k, Tracks.place_x),
			get(k, Tracks.vel_x),
			get(k + 1, Tracks.place_x),
			get(k + 1, Tracks.vel_x),
		)
		z = hermite(
			get(k, Tracks.place_z),
			get(k, Tracks.vel_z),
			get(k + 1, Tracks.place_z),
			get(k + 1, Tracks.vel_z),
		)
		vx = get(k, Tracks.vel_x) + (get(k + 1, Tracks.vel_x) - get(k, Tracks.vel_x)) * u
		vz = get(k, Tracks.vel_z) + (get(k + 1, Tracks.vel_z) - get(k, Tracks.vel_z)) * u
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
starting : List(Mind.Mover)
starting = Play.cast.players.map(
	|p| {
		w = Story.start
		at = Steer.flat(Mind.path_place(p, w))
		{
			who: p.who,
			motion: { at, vel: Mind.path_velocity(p, w) },
			facing: Steer.yaw_of(Steer.minus(Steer.flat(Play.cast.spot), at)),
			look: 0.0,
			footing: Grounded,
			nudged: Own,
			plan: Unplanned,
			push: Saved,
			jump: Saved,
			consoled: Waits,
		}
	},
)

## A body's floats for the tracks.
record : Mind.Mover -> List(F32)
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
	b.facing,
	b.look,
]

## The run one step on.
advanced : Mind.Run -> Mind.Run
advanced = |run| {
	step = run.tracks.len() // (Tracks.players * Tracks.fields)
	now = Story.start.plus(step.to_f32() * Tracks.step_seconds)
	moment = { run, step, now }
	moved = run.bodies.map(|b| stepped(b, moment))
	cued = Play.cast.pushes.fold(moved, |bodies, push| shove(bodies, { push, now }))
	before = run.bodies
	shoved = before.fold(cued, |bodies, b| pushed_aside(bodies, { pusher: b, before, now }))
	touched = Steer.contact(shoved.map(|b| { motion: b.motion, radius: Body.mobility_of(b.who).radius }))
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
## toward what he wants, or a step in the air on his own momentum; and his
## body and eyes turned toward his bearing.
stepped : Mind.Mover, Mind.Moment -> Mind.Mover
stepped = |before, m| {
	p = Play.player(before.who)
	# His plan for the ball in the air, made once, when he first sees it.
	consoled = if (before.consoled == Done or Mind.is_consoled(m)) Done else Waits
	b = { ..before, plan: Mind.planned(p, { body: before, moment: m }), consoled }
	intent = Mind.decided(p, { body: b, moment: m })
	want = Mind.wanted(p, { intent, body: b, moment: m })
	moved = moved_body(p, { body: b, moment: m, want })
	turned(moved, Mind.bearing(p, { intent, want, body: b, moment: m }))
}

## His body and eyes turned toward his bearing for one step, no faster
## than his body's rates: his eyes as far off his body as his head and
## shoulders reach, and no farther.
turned : Mind.Mover, Mind.Bearing -> Mind.Mover
turned = |b, bearing| {
	lim = Body.mobility_of(b.who)
	dt = Tracks.step_seconds
	gaze = match bearing.eyes {
		On(place) if Steer.length(Steer.minus(place, b.motion.at)) > 0.01 => Steer.yaw_of(Steer.minus(place, b.motion.at))
		_ => b.facing
	}
	facing = match bearing.face {
		Toward(way) if Steer.length(way) > 0.001 => {
			# He turns the way round that keeps what he watches in front of
			# him: never the short way if it swings his back across it.
			short = Steer.turn_between(b.facing, Steer.yaw_of(way))
			back = Steer.turn_between(0.0, Steer.turn_between(b.facing, gaze) + F32.pi)
			crosses = (short > 0.0 and back > 0.0 and back < short) or (short < 0.0 and back < 0.0 and back > short)
			turn = if (crosses) short - (if (short > 0.0) 2.0 * F32.pi else -2.0 * F32.pi) else short
			b.facing + turn.max(-lim.turn * dt).min(lim.turn * dt)
		}
		_ => b.facing
	}
	most = Mind.look_most
	# A ball past his reach stays on the side his eyes are already on: the
	# body turns to bring it round, and the head never swings across.
	off = Steer.turn_between(facing, gaze)
	wanted_look = if (off.abs() <= most) off else if (b.look < 0.0) -most else most
	# The look is a turn off the body, not a way round the circle: it turns
	# straight across, never round behind his back.
	look = b.look + (wanted_look - b.look).max(-lim.glance * dt).min(lim.glance * dt)
	{ ..b, facing: Steer.turn_between(0.0, facing), look }
}

## His motion for one step: a take-off if one is due, else a step on the
## ground toward what he wants, or a step in the air on his own momentum.
moved_body : Play.Player, { body : Mind.Mover, moment : Mind.Moment, want : Steer.Plane } -> Mind.Mover
moved_body = |p, at| {
	b = at.body
	m = at.moment
	fresh = { ..b, nudged: Own }
	dt = Tracks.step_seconds
	match (b.footing, take_off(p, { body: b, moment: m })) {
		(Grounded, TakesOff(leap)) => {
			vel = { x: b.motion.vel.x + leap.push.x, z: b.motion.vel.z + leap.push.z }
			{
				..fresh,
				motion: { at: Steer.plus(b.motion.at, Steer.scaled(vel, dt)), vel },
				footing: Airborne(leap.until),
				nudged: Nudged,
				jump: Spent,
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
			want = at.want
			# Landing, the ground takes back what the legs can't: a landing is
			# recorded as from outside, as a take-off is.
			landed = match b.footing {
				Airborne(_) => Nudged
				Grounded => Own
			}
			# A keeper who has dived lies where he landed until he is up.
			is_down = p.role == Goalie and m.now >= Play.dive_from and Mind.keeper_rise(m.now) < 1.0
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

## A take-off due this step, with the push it gives and the step it lands:
## the keeper's dive, at the story's time; or a jump for the ball, by a man
## going for it, timed so his head tops out as the ball arrives, and only if
## he is under the ball and it will be within his reach.
take_off : Play.Player, { body : Mind.Mover, moment : Mind.Moment } -> [TakesOff({ push : Steer.Plane, until : U64 }), Stays]
take_off = |p, at| {
	m = at.moment
	match p.role {
		Goalie => {
			from = step_of(Play.dive_from)
			if m.step == from {
				air = steps_for(Body.dive_time).to_f32() * Tracks.step_seconds
				me = Mind.path_place(p, m.now)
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
			if Mind.jumps_now(p, at) {
				TakesOff({ push: { x: 0.0, z: 0.0 }, until: m.step + steps_for(Body.jump_air) })
			} else {
				Stays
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
shove : List(Mind.Mover), { push : Play.Push, now : Written } -> List(Mind.Mover)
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

## A push in the air, if the pusher decides on one (Mind.pushes): the
## man in his way is knocked aside, and the pusher's push is spent.
pushed_aside : List(Mind.Mover), { pusher : Mind.Mover, before : List(Mind.Mover), now : Written } -> List(Mind.Mover)
pushed_aside = |bodies, at| {
	p = Play.player(at.pusher.who)
	match Mind.pushes(p, { body: at.pusher, bodies: at.before, now: at.now }) {
		Pushes(push) =>
			bodies.map(
				|b|
					if b.who == push.who {
						{ ..b, motion: { ..b.motion, vel: Steer.plus(b.motion.vel, push.kick) }, nudged: Nudged }
					} else if b.who == at.pusher.who {
						{ ..b, push: Spent }
					} else {
						b
					},
			)
		Holds => bodies
	}
}

## How far apart two men can be for one to shove the other, centre to
## centre: arm's length and the two bodies.
shove_reach : F32
shove_reach = Mind.touch_reach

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

# Nobody overlaps: every two men at least their own two radii apart, less
# 2 cm.
expect {
	radius = |w| Body.mobility_of(Who.all.get(w) ?? Who.Taker).radius
	List.repeat({}, Sim.step_count).map_with_index(|_, k| k).all(
		|k|
			pairs.all(
				|p| {
					dx = float_at(k, { who: p.i, field: Tracks.place_x }) - float_at(k, { who: p.j, field: Tracks.place_x })
					dz = float_at(k, { who: p.i, field: Tracks.place_z }) - float_at(k, { who: p.j, field: Tracks.place_z })
					(dx * dx + dz * dz).sqrt() >= radius(p.i) + radius(p.j) - 0.02
				},
			),
	)
}

## Each player's steps on the ground that nothing outside his legs changed.
own_steps : List({ step : U64, who : U64 })
own_steps = later_steps.map(
	|k| List.repeat({}, Tracks.players).map_with_index(|_, w| { step: k, who: w }),
).join().keep_if(|at| float_at(at.step, { who: at.who, field: Tracks.nudged }) == 0.0)

## A player's speed and his change of velocity since the step before.
change_at : { step : U64, who : U64 } -> {
	speed : F32,
	accel : F32,
	air : F32,
	was_air : F32,
}
change_at = |at| {
	f = |step, field| float_at(step, { who: at.who, field })
	vx = f(at.step, Tracks.vel_x)
	vz = f(at.step, Tracks.vel_z)
	dvx = vx - f(at.step - 1, Tracks.vel_x)
	dvz = vz - f(at.step - 1, Tracks.vel_z)
	{
		speed: (vx * vx + vz * vz).sqrt(),
		accel: (dvx * dvx + dvz * dvz).sqrt() / Tracks.step_seconds,
		air: f(at.step, Tracks.air),
		was_air: f(at.step - 1, Tracks.air),
	}
}

# Nobody on the ground exceeds his limits on his own (touches, pushes and
# take-offs are recorded apart; a man in the air keeps the speed he took
# off with): his top speed; speeding up, his drive, which falls to nothing
# at top speed; slowing, his braking; turning, his sideways acceleration.
expect own_steps.all(
	|at| {
		f = |step, field| float_at(step, { who: at.who, field })
		lim = Body.mobility_of(Who.all.get(at.who) ?? Who.Taker)
		before = { x: f(at.step - 1, Tracks.vel_x), z: f(at.step - 1, Tracks.vel_z) }
		after = { x: f(at.step, Tracks.vel_x), z: f(at.step, Tracks.vel_z) }
		change = Steer.minus(after, before)
		speed = Steer.length(before)
		along = if (speed > 0.1) Steer.scaled(before, 1.0 / speed) else Steer.unit_or(change, { x: 1.0, z: 0.0 })
		ahead = Steer.dot(change, along) / Tracks.step_seconds
		side = Steer.dot(change, { x: -along.z, z: along.x }) / Tracks.step_seconds
		drive = (lim.drive * (1.0 - speed / lim.top)).max(0.0)
		on_ground = f(at.step, Tracks.air) == 0.0
		!on_ground or (Steer.length(after) <= lim.top + 0.01 and ahead <= drive + 0.05 and ahead >= -lim.braking - 0.05 and side.abs() <= lim.lateral + 0.05)
	},
)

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
# all the way through, dive and all, until he is up after it.
expect {
	keeper = Who.index(Who.Keeper)
	all_steps.keep_if(|k| Mind.keeper_rise(Story.start.plus(k.to_f32() * Tracks.step_seconds)) < 1.0).all(
		|k| {
			x = float_at(k, { who: keeper, field: Tracks.place_x })
			z = float_at(k, { who: keeper, field: Tracks.place_z })
			x.abs() <= Pitch.goal_half + 1.0 and z >= -0.6 and z <= 3.0
		},
	)
}

# He lands where his dive says: across and back by its reach, and on by
# what he was already moving (the old test held the reach alone, 1.9 m,
# which holds only for a keeper standing still as he pushes off), and lies
# there.
expect {
	keeper = Who.index(Who.Keeper)
	from = step_of(Play.dive_from)
	until = from + steps_for(Body.dive_time)
	place = |k| {
		x: float_at(k, { who: keeper, field: Tracks.place_x }),
		z: float_at(k, { who: keeper, field: Tracks.place_z }),
	}
	moved = Steer.minus(place(until), place(from))
	air = (until - from).to_f32() * Tracks.step_seconds
	side = if (Story.aim.x < place(from).x) -1.0 else 1.0
	carried = { x: float_at(from - 1, { who: keeper, field: Tracks.vel_x }), z: float_at(from - 1, { who: keeper, field: Tracks.vel_z }) }
	says = Steer.plus({ x: side * dive_reach.across, z: -dive_reach.back }, Steer.scaled(carried, air))
	still = Steer.length({
		x: place(until + 60).x - place(until).x,
		z: place(until + 60).z - place(until).z,
	})
	Steer.length(Steer.minus(moved, says)) < 0.3 and still < 0.05
}

# Nobody leaves the ground faster than he can run.
expect all_steps.all(
	|k|
		List.repeat({}, Tracks.players).map_with_index(|_, w| w).all(
			|w| {
				air = float_at(k, { who: w, field: Tracks.air })
				vx = float_at(k, { who: w, field: Tracks.vel_x })
				vz = float_at(k, { who: w, field: Tracks.vel_z })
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
					dx = float_at(k, { who: w, field: Tracks.place_x }) - line.slot.x
					dz = float_at(k, { who: w, field: Tracks.place_z }) - line.slot.z
					vx = float_at(k, { who: w, field: Tracks.vel_x })
					vz = float_at(k, { who: w, field: Tracks.vel_z })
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
			dx = float_at(k, { who: w, field: Tracks.place_x }) - Play.cast.spot.x
			dz = float_at(k, { who: w, field: Tracks.place_z }) - Play.cast.spot.z
			vx = float_at(k, { who: w, field: Tracks.vel_x })
			vz = float_at(k, { who: w, field: Tracks.vel_z })
			d = (dx * dx + dz * dz).sqrt()
			d > 0.3 and d < 0.8 and (vx * vx + vz * vz).sqrt() < 0.3
		}
		Err(_) => Bool.False
	}
}

## The steps of the corner's flight: from the kick to the header.
flight_steps : { from : U64, to : U64 }
flight_steps = {
	from: step_of(Beats.written_at(Beats.kick.players)),
	to: step_of(Beats.written_at(Beats.header.players)),
}

## Where a player is at a step, on the ground.
place_at : U64, U64 -> Steer.Plane
place_at = |k, w| { x: float_at(k, { who: w, field: Tracks.place_x }), z: float_at(k, { who: w, field: Tracks.place_z }) }

## How far a player runs from one step to another.
ran : U64, { from : U64, to : U64 } -> F32
ran = |w, span| List.repeat({}, span.to - span.from).map_with_index(|_, i| span.from + i).fold(
	0.0,
	|sum, k| sum + Steer.length(Steer.minus(place_at(k + 1, w), place_at(k, w))),
)

# The box comes alive in the air: between the kick and the header, eight
# men or more run two metres or more.
expect Who.all.keep_if(|who| ran(Who.index(who), flight_steps) >= 2.0).len() >= 8

# The attackers jostle before the kick: in the two seconds before it, every
# attacker in the box runs a metre or more.
expect Play.cast.players.keep_if(|p| p.role == Attacker(Runs) or p.role == Attacker(HeadsTheBall)).all(
	|p| ran(p.index, { from: flight_steps.from - 120, to: flight_steps.from }) >= 1.0,
)

## The men who jostle in the box before the kick (Mind.is_in_the_box).
in_the_box : List(Play.Player)
in_the_box = Play.cast.players.keep_if(Mind.is_in_the_box)

# The jostle has pace: in the three seconds before the kick, most of the
# men in the box (seven or more) reach 3 m/s, working for position.
expect {
	kick = flight_steps.from
	fastest = |p| List.repeat({}, 180).map_with_index(|_, i| kick - 180 + i).fold(
		Steer.length({ x: 0.0, z: 0.0 }),
		|most, k| most.max(Steer.length({ x: float_at(k, { who: p.index, field: Tracks.vel_x }), z: float_at(k, { who: p.index, field: Tracks.vel_z }) })),
	)
	in_the_box.keep_if(|p| fastest(p) >= 3.0).len() >= 7
}

# The box is spread out: half a second before the kick, its men stand 6.25
# m from their middle on average (the story's places, 5.5).
expect {
	k = flight_steps.from - 30
	n = in_the_box.len().to_f32()
	add = |a, b| a + b
	zero = Steer.length({ x: 0.0, z: 0.0 })
	middle = { x: in_the_box.map(|p| place_at(k, p.index).x).fold(zero, add) / n, z: in_the_box.map(|p| place_at(k, p.index).z).fold(zero, add) / n }
	in_the_box.map(|p| Steer.length(Steer.minus(place_at(k, p.index), middle))).fold(zero, add) / n >= 6.25
}

# The header is contested: as the ball arrives, an attacker is at it and a
# defender is within two metres, a step behind at most.
expect {
	meet = Steer.flat(Play.guess_contact)
	off = |p| Steer.length(Steer.minus(place_at(flight_steps.to, p.index), meet))
	Play.cast.players.any(|p| p.side == Roc and off(p) <= 1.0) and Play.cast.players.any(|p| p.side == Cpp and off(p) <= 2.0)
}

# Nobody jumps for a ball he can't reach, and the scorer jumps: at the top
# of every jump, the ball as the players read it is within a metre of him
# and no higher than he can head.
expect {
	is_within = |who|
		match Sim.jump_of(who) {
			Jumps(at) => {
				top = at.plus(Body.jump_air / 2.0)
				ball = Mind.ball_at(top)
				me = Steer.flat(Sim.motion_at(who, top).at)
				Steer.length(Steer.minus(Steer.flat(ball), me)) <= 1.0 and ball.y <= Mind.reach_height((Play.player(who)).body)
			}
			Stays => Bool.True
		}
	scorer_jumps = match Sim.jump_of(Who.Scorer) {
		Jumps(_) => Bool.True
		Stays => Bool.False
	}
	scorer_jumps and Who.all.all(is_within)
}

## Every player's jump, found once in the tracks.
takeoffs : List([Jumps(Written), Stays])
takeoffs = Who.all.map(
	|who| {
		w = Who.index(who)
		air = |k| Sim.sample({ step: k, who: w, field: Tracks.air })
		rising = List.repeat({}, Sim.step_count - 1).map_with_index(|_, k| k + 1).keep_if(|k| air(k) == 1.0 and air(k - 1) == 0.0).first()
		match rising {
			Ok(k) if who != Who.Keeper => Jumps(Story.start.plus(k.to_f32() * Tracks.step_seconds))
			_ => Stays
		}
	},
)

# The scoring side leaves the front of the goal after it: from two and a
# half seconds into the celebration (time to get out of it) to GOAL, no
# attacker is in front of it.
expect {
	from = step_of(Beats.written_at(Beats.celebrate.players.plus(2.5)))
	to = step_of(Beats.written_at(Beats.banner_at))
	steps = List.repeat({}, to - from).map_with_index(|_, i| from + i)
	Play.cast.players.keep_if(|p| p.side == Roc).all(|p| steps.all(|k| !Mind.is_in_front(place_at(k, p.index))))
}

## The step at `seconds` on the broadcast's clock after the goal.
after_goal : F32 -> U64
after_goal = |seconds| step_of(Beats.written_at(Beats.players_at(Beats.goal.story.plus(seconds))))

## How long after the goal, on the broadcast's clock, the scoring side has
## all left the penalty area for good (to GOAL, when the line breaks).
out_of_the_area_by : F32
out_of_the_area_by = 6.0

# The run to the taker (BEHAVIOR.md rules 23 and 24), from the goal to GOAL:
# the scoring side leaves the penalty area for good by `out_of_the_area_by`
# after it, and from 1.5 s after it no man of it moves away from the taker
# (his place in the line at the near corner), over any half second, by
# more than a quarter metre, but for a man settling into his own slot in
# the line, within 1.5 m of it.
expect {
	to = step_of(Beats.written_at(Beats.banner_at))
	from = after_goal(out_of_the_area_by)
	roc = Play.cast.players.keep_if(|p| p.side == Roc)
	List.repeat({}, to - from).map_with_index(|_, i| from + i).all(|k| roc.all(|p| !Pitch.is_in_the_area(place_at(k, p.index))))
}
expect {
	to = step_of(Beats.written_at(Beats.banner_at))
	from = after_goal(1.5)
	half = (0.5 / Tracks.step_seconds).to_u64_wrap()
	corner = match (Play.player(Who.Taker)).line {
		InLine(line) => { x: line.slot.x, z: line.slot.z }
		Out => { x: 34.0, z: 0.0 }
	}
	gap = |k, w| Steer.length(Steer.minus(place_at(k, w), corner))
	roc = Play.cast.players.keep_if(|p| p.side == Roc and p.who != Who.Taker)
	settling = |k, p|
		match p.line {
			InLine(line) => Steer.length(Steer.minus(place_at(k, p.index), { x: line.slot.x, z: line.slot.z })) <= 1.5
			Out => Bool.False
		}
	List.repeat({}, to - from - half).map_with_index(|_, i| from + i).all(|k| roc.all(|p| gap(k + half, p.index) <= gap(k, p.index) + 0.25 or settling(k + half, p)))
}
# The line forms by the corner flag: every slot outside the penalty area,
# within 11.5 m of the flag, and each man in his slot (within a metre) when
# the line is set.
expect {
	set = step_of(Beats.written_at(Beats.lineup_at))
	flag = { x: 34.0, z: 0.0 }
	Play.cast.players.all(
		|p|
			match p.line {
				InLine(line) => {
					slot = { x: line.slot.x, z: line.slot.z }
					!Pitch.is_in_the_area(slot) and Steer.length(Steer.minus(slot, flag)) <= 11.5 and Steer.length(Steer.minus(place_at(set, p.index), slot)) <= 1.0
				}
				Out => Bool.True
			},
	)
}

# The area is enemy territory (the owner: "the scorer doesn't celebrate
# inside the penalty box"): from the goal to the cut, once an attacker is
# out of the penalty area (or the goal behind it), he never goes back in,
# not on the run to the taker nor on the jog back after GOAL.
expect {
	goal = step_of(Beats.written_at(Beats.goal.players))
	last = step_of(Beats.written_at(Beats.cut_at))
	span = List.repeat({}, last - goal).map_with_index(|_, i| goal + i)
	first_out = List.repeat({}, Tracks.players).map_with_index(|_, w| span.keep_if(|k| !Pitch.is_in_the_area(place_at(k, w))).first() ?? last)
	bad = breaking(
		{ from: goal, to: last },
		|k, w| {
			side = (Play.player(Who.all.get(w) ?? Who.Keeper)).side
			side != Roc or k <= (first_out.get(w) ?? last) or !Pitch.is_in_the_area(place_at(k, w))
		},
	)
	bad.is_empty()
}

# The line is set before GOAL: from the moment it is set (the silence
# before GOAL, more than a second) every man in it stands still, under 0.3
# m/s, side by side and not mid-stride.
expect {
	set = step_of(Beats.written_at(Beats.lineup_at))
	banner = step_of(Beats.written_at(Beats.banner_at))
	bad = breaking(
		{ from: set, to: banner },
		|k, w|
			match (Play.player(Who.all.get(w) ?? Who.Keeper)).line {
				InLine(_) => Steer.length({ x: float_at(k, { who: w, field: Tracks.vel_x }), z: float_at(k, { who: w, field: Tracks.vel_z }) }) < 0.3
				Out => Bool.True
			},
	)
	bad.is_empty()
}

# The beaten defence turns away after the goal: the consoler comes beside
# his keeper once he is up, and every other defender walks back out, two
# metres or more, by GOAL.
expect {
	goal = step_of(Beats.written_at(Beats.goal.players))
	banner = step_of(Beats.written_at(Beats.banner_at))
	up = List.repeat({}, banner - goal).map_with_index(|_, i| goal + i).keep_if(|k| Mind.keeper_rise(Story.start.plus(k.to_f32() * Tracks.step_seconds)) >= 1.0)
	consoled = up.any(|k| Steer.length(Steer.minus(place_at(k, Who.index(Who.PostMan)), place_at(k, Who.index(Who.Keeper)))) < 1.2)
	walked = Play.cast.players.keep_if(|p| p.side == Cpp and p.role != Goalie and p.who != Who.PostMan).all(
		|p| place_at(banner, p.index).z - place_at(goal, p.index).z >= 2.0,
	)
	consoled and walked
}

## The steps from one Written time to another.
steps_between : Written, Written -> List(U64)
steps_between = |from, to| {
	a = step_of(from)
	List.repeat({}, step_of(to) - a).map_with_index(|_, i| a + i)
}

## A man's speed at a step, over the tenth of a second before it.
speed_at : U64, U64 -> F32
speed_at = |k, w| Steer.length(Steer.minus(place_at(k, w), place_at(k - 6, w))) / (6.0 * Tracks.step_seconds)

## The jostle, from the cut to the box until the scorer sets off on his
## run, 1.2 s before the kick (Written), when his marker is beaten by design.
jostle_steps : List(U64)
jostle_steps = steps_between(Written.from_seconds(-6.6), Story.kick_at.plus(-1.2))

# The markers move with their men in the jostle (Mind.mirrored): each is
# within 3 m of where his man was a reaction ago, and his speed follows
# his man's then, 0.8 m/s apart or less on average.
expect Play.cast.players.all(
	|p|
		match p.role {
			Defender(Marks(mark)) => {
				man = Who.index(mark.who)
				lag = (Body.mobility_of(p.who).reaction / Tracks.step_seconds).to_u64_wrap()
				near = jostle_steps.all(|k| Steer.length(Steer.minus(place_at(k, p.index), place_at(k - lag, man))) <= 3.0)
				apart = jostle_steps.map(|k| (speed_at(k, p.index) - speed_at(k - lag, man)).abs()).fold(0.0, |a, b| a + b) / jostle_steps.len().to_f32()
				near and apart <= 0.8
			}
			_ => Bool.True
		},
)

# Nobody on CPP stands still in the jostle (BEHAVIOR.md rule 6): every
# marker and zonal man moves at 0.3 m/s or more in every second of it.
expect {
	seconds = jostle_steps.len() // 60
	Play.cast.players.keep_if(|p| p.side == Cpp and Mind.is_in_the_box(p)).all(
		|p| List.repeat({}, seconds).map_with_index(|_, i| i).all(
			|i| jostle_steps.drop_first(60 * i).take_first(60).any(|k| speed_at(k, p.index) >= 0.3),
		),
	)
}

## The beaten defenders, less the consoler.
beaten_men : List(Play.Player)
beaten_men = Play.cast.players.keep_if(|p| p.side == Cpp and p.role != Goalie and p.who != Who.PostMan)

## A beaten defender's steps in a phase after the goal (Mind.beaten_phase).
phase_steps : Play.Player, [Stares, Looks, Jogs] -> List(U64)
phase_steps = |p, phase|
	steps_between(Story.goal_at, Story.goal_at.plus(20.0)).keep_if(|k| k < Sim.step_count).keep_if(|k| Mind.beaten_phase(p, Story.start.plus(k.to_f32() * Tracks.step_seconds)) == phase)

## Whether a man's eyes are within `within` radians of the way to `at`.
eyes_on : U64, { who : U64, at : Steer.Plane, within : F32 } -> Bool
eyes_on = |k, look| Steer.turn_between((yaw_at(k, look.who)).gaze, Steer.yaw_of(Steer.minus(look.at, place_at(k, look.who)))).abs() <= look.within

# After the goal each beaten defender stares at the ball in the net (once
# he knows it is dead, his eyes within 20 degrees of it); then, hands on
# hips, looks at a teammate (by the end of the look his eyes within 30
# degrees of one), standing still; then jogs, at 2 to 3.5 m/s at his
# fastest.
expect beaten_men.all(
	|p| {
		net = Steer.flat(Story.aim)
		dead = step_of(Story.goal_at.plus(Body.mobility_of(p.who).reaction + 0.15))
		stares = phase_steps(p, Stares)
		looks = phase_steps(p, Looks)
		jogs = phase_steps(p, Jogs)
		stared = stares.keep_if(|k| k >= dead + 20).all(|k| eyes_on(k, { who: p.index, at: net, within: 20.0 * F32.pi / 180.0 }))
		still = looks.all(|k| speed_at(k, p.index) < 0.8)
		mates = Play.cast.players.keep_if(|o| o.side == Cpp and o.role != Goalie and o.who != p.who)
		looked = match looks.last() {
			Ok(k) => mates.any(|o| eyes_on(k, { who: p.index, at: place_at(k, o.index), within: 30.0 * F32.pi / 180.0 }))
			Err(_) => Bool.False
		}
		fastest = jogs.map(|k| speed_at(k, p.index)).fold(0.0, |a, b| b.max(a))
		stared and still and looked and fastest >= 2.0 and fastest <= 3.5
	},
)

# Nothing at once: the beaten defenders start to jog at times at least a
# tenth of a second apart, and look up from the ball likewise.
expect {
	firsts = |phase| beaten_men.map(|p| phase_steps(p, phase).first() ?? 0)
	apart = |ks| ks.map_with_index(|a, i| ks.drop_first(i + 1).all(|b| (if (a > b) a - b else b - a) >= 6)).all(|is_apart| is_apart)
	apart(firsts(Jogs)) and apart(firsts(Looks))
}

# The kick-off places (Story.kick_off): every defender, the consoler too,
# ends within 1.5 m of his; and they cover the half, the outside men within
# 10 m of the touchlines and the men from 30 m out or nearer to the centre
# spot, none past halfway.
expect {
	men = Play.cast.players.keep_if(|p| p.side == Cpp and p.role != Goalie)
	last = Sim.step_count - 1
	arrived = men.all(|p| Steer.length(Steer.minus(place_at(last, p.index), Story.kick_off(p.who))) <= 1.5)
	spots = men.map(|p| Story.kick_off(p.who))
	xs = spots.map(|s| s.x)
	zs = spots.map(|s| s.z)
	wide = xs.fold(0.0, |a, b| b.min(a)) <= -24.0 and xs.fold(0.0, |a, b| b.max(a)) >= 24.0
	deep = zs.fold(100.0, |a, b| b.min(a)) <= 30.0 and zs.fold(0.0, |a, b| b.max(a)) >= 50.0 and zs.all(|z| z <= 52.5)
	arrived and wide and deep
}

# Nobody runs through the advertising boards behind the goal line.
expect all_steps.all(|k| List.repeat({}, Tracks.players).map_with_index(|_, w| w).all(|w| place_at(k, w).z >= -4.3))

# BEHAVIOR.md's rules for every body, over every step of the tracks.

## A man's yaw at a step: his body's facing, or where his eyes look.
yaw_at : U64, U64 -> { facing : F32, gaze : F32 }
yaw_at = |k, w| {
	facing = float_at(k, { who: w, field: Tracks.facing })
	{ facing, gaze: facing + float_at(k, { who: w, field: Tracks.look }) }
}

## Whether a velocity goes backward against a facing: more than 115 degrees
## off it (Mind's `backward`, 110, and a margin), at more than a walk's
## start (1.2 m/s).
goes_backward : { vel : Steer.Plane, facing : F32 } -> Bool
goes_backward = |at|
	Steer.length(at.vel) > 1.2 and Steer.turn_between(at.facing, Steer.yaw_of(at.vel)).abs() > 115.0 * F32.pi / 180.0

expect !goes_backward({ vel: { x: 0.0, z: -2.0 }, facing: 66.0 * F32.pi / 180.0 })
expect goes_backward({ vel: { x: 0.0, z: -2.0 }, facing: 64.0 * F32.pi / 180.0 })
expect !goes_backward({ vel: { x: 0.0, z: -1.1 }, facing: 0.0 })

## Whether a body turns more than about 90 degrees from one yaw to another.
turns_too_fast : F32, F32 -> Bool
turns_too_fast = |from, to| Steer.turn_between(from, to).abs() > 0.5 * F32.pi

expect !turns_too_fast(3.0, 3.0 + 1.55 - 2.0 * F32.pi)
expect turns_too_fast(3.0, 3.0 + 1.6 - 2.0 * F32.pi)

## Whether eyes looking along `gaze` are more than 70 degrees off the way
## to the ball.
loses_the_ball : F32, Steer.Plane -> Bool
loses_the_ball = |gaze, to_ball| Steer.turn_between(gaze, Steer.yaw_of(to_ball)).abs() > 70.0 * F32.pi / 180.0

expect !loses_the_ball(0.0, Steer.direction_of(-69.0 * F32.pi / 180.0))
expect loses_the_ball(0.0, Steer.direction_of(-71.0 * F32.pi / 180.0))

## Whether a man may move backward at a step: the keeper, and the taker
## about his ritual (Mind.may_back_off).
may_back_off : U64, U64 -> Bool
may_back_off = |k, w| Mind.may_back_off(Play.player(Who.all.get(w) ?? Who.Keeper), Story.start.plus(k.to_f32() * Tracks.step_seconds))

## Whether a man is watching the ball come in at a step: it is in the air
## and his eyes are on it.
watches_it_come : U64, U64 -> Bool
watches_it_come = |k, w| {
	now = Story.start.plus(k.to_f32() * Tracks.step_seconds)
	ball = Steer.flat(Mind.ball_at(now))
	now >= Story.kick_at and now < Story.goal_at and !loses_the_ball((yaw_at(k, w)).gaze, Steer.minus(ball, place_at(k, w)))
}

# Rules 1 and 2, face first: no man going somewhere (2 m or more between
# half a second before a step and half a second after) moves backward from
# it for a tenth of a second, on the ground and on his own; except the keeper, the taker backing
# off the ball, and, while the ball is in the air, a man backing up with
# his eyes on it.
expect List.repeat({}, Sim.step_count - 61).map_with_index(|_, i| i + 30).all(
	|k|
		List.repeat({}, Tracks.players).map_with_index(|_, w| w).all(
			|w| {
				going = Steer.length(Steer.minus(place_at(k + 30, w), place_at(k - 30, w))) >= 2.0
				on_own = float_at(k, { who: w, field: Tracks.air }) == 0.0 and float_at(k, { who: w, field: Tracks.nudged }) == 0.0
				vel = { x: float_at(k, { who: w, field: Tracks.vel_x }), z: float_at(k, { who: w, field: Tracks.vel_z }) }
				# Backward for a tenth of a second at least: a frame's slip as he
				# turns is not a walk.
				later = { x: float_at(k + 6, { who: w, field: Tracks.vel_x }), z: float_at(k + 6, { who: w, field: Tracks.vel_z }) }
				!going or !on_own or may_back_off(k, w) or watches_it_come(k, w) or !goes_backward({ vel, facing: (yaw_at(k, w)).facing }) or !goes_backward({ vel: later, facing: (yaw_at(k + 6, w)).facing })
			},
		),
)

# Rule 3: nobody on the ground turns more than about 90 degrees in a tenth
# of a second.
expect List.repeat({}, Sim.step_count - 6).map_with_index(|_, i| i + 6).all(
	|k|
		List.repeat({}, Tracks.players).map_with_index(|_, w| w).all(
			|w| {
				grounded = float_at(k, { who: w, field: Tracks.air }) == 0.0 and float_at(k - 6, { who: w, field: Tracks.air }) == 0.0
				!grounded or !turns_too_fast((yaw_at(k - 6, w)).facing, (yaw_at(k, w)).facing)
			},
		),
)

# Rule 4: while the ball is live (from a reaction after the kick until it
# is in the net), every man's eyes are within 70 degrees of it, unless it
# is over his head (within a metre on the ground), where its way is up, or
# he is a marker or a zonal man glancing at a man (Mind.is_glancing), or
# he is the keeper on the ground after his dive.
expect {
	from = step_of(Story.kick_at.plus(0.3))
	to = step_of(Story.goal_at)
	List.repeat({}, to - from).map_with_index(|_, i| from + i).all(
		|k|
			List.repeat({}, Tracks.players).map_with_index(|_, w| w).all(
				|w| {
					ball = Steer.flat(Mind.ball_at(Story.start.plus(k.to_f32() * Tracks.step_seconds)))
					to_ball = Steer.minus(ball, place_at(k, w))
					now = Story.start.plus(k.to_f32() * Tracks.step_seconds)
					glancing = Mind.is_glancing(Play.player(Who.all.get(w) ?? Who.Keeper), now)
					dived = w == Who.index(Who.Keeper) and now >= Play.dive_from
					Steer.length(to_ball) < 1.0 or glancing or dived or !loses_the_ball((yaw_at(k, w)).gaze, to_ball)
				},
			),
	)
}

## Whether a man stands flat-footed through a span of steps: never faster
## than 0.3 m/s, and his body and his eyes each turn less than 0.1 rad.
stands_flat_footed : U64, { from : U64, to : U64 } -> Bool
stands_flat_footed = |w, span| {
	steps = List.repeat({}, span.to - span.from + 1).map_with_index(|_, i| span.from + i)
	still = steps.all(|k| Steer.length({ x: float_at(k, { who: w, field: Tracks.vel_x }), z: float_at(k, { who: w, field: Tracks.vel_z }) }) < 0.3)
	none : F32
	none = 0.0
	swung = |field| steps.fold(none, |most, k| most.max(Steer.turn_between(float_at(span.from, { who: w, field }), float_at(k, { who: w, field })).abs()))
	still and swung(Tracks.facing) < 0.1 and swung(Tracks.look) < 0.1
}

# Rule 5: while the ball is live, nobody near the box (within 20 m of the
# goal's middle) stands flat-footed for a second; the keeper lying after
# his dive is down, not standing.
expect {
	from = step_of(Story.kick_at)
	to = step_of(Story.goal_at)
	List.repeat({}, to - from - 60 + 1).map_with_index(|_, i| from + i).all(
		|k|
			List.repeat({}, Tracks.players).map_with_index(|_, w| w).all(
				|w| {
					near = Steer.length(place_at(k, w)) <= 20.0
					down = w == Who.index(Who.Keeper) and Story.start.plus((k + 60).to_f32() * Tracks.step_seconds) >= Play.dive_from
					!near or down or !stands_flat_footed(w, { from: k, to: k + 60 })
				},
			),
	)
}

# The scorer on his run is not flat-footed.
expect !stands_flat_footed(Who.index(Who.Scorer), flight_steps)

## Which players break a rule over a span of steps, and where: for each man
## who breaks it, the first and last steps of `span` at which `holds(step,
## man)` is false, and how many. A debugging aid: `dbg breaking(...)` in a
## failing rule's test names who breaks it and when.
breaking : { from : U64, to : U64 }, (U64, U64 -> Bool) -> List({ who : Who, first : U64, last : U64, count : U64 })
breaking = |span, holds|
	Who.all.map(
		|who| {
			w = Who.index(who)
			steps = List.repeat({}, span.to - span.from).map_with_index(|_, i| span.from + i).keep_if(|k| !holds(k, w))
			{ who, first: steps.first() ?? 0, last: steps.last() ?? 0, count: steps.len() }
		},
	).keep_if(|b| b.count > 0)

expect breaking({ from: 0, to: 10 }, |k, w| k < 5 or w != 2) == [{ who: Who.Decoy, first: 5, last: 9, count: 5 }]
expect breaking({ from: 0, to: 10 }, |_, _| Bool.True) == []

# The header beat: from a reaction after the header until the ball is in
# the net, every man on the ground has his eyes within 70 degrees of the
# ball and his body turned no more than 90 degrees off it (the head
# follows it in, the body leans after it), unless it is over his head or
# he is the keeper; and at the goal nobody on the ground moves away from
# it faster than a walk.
expect {
	from = step_of(Story.header_at.plus(0.3))
	to = step_of(Story.goal_at) + 1
	bad = breaking(
		{ from, to },
		|k, w| {
			now = Story.start.plus(k.to_f32() * Tracks.step_seconds)
			to_ball = Steer.minus(Steer.flat(Mind.ball_at(now)), place_at(k, w))
			grounded = float_at(k, { who: w, field: Tracks.air }) == 0.0
			y = yaw_at(k, w)
			body_off = Steer.turn_between(y.facing, Steer.yaw_of(to_ball)).abs()
			!grounded or w == Who.index(Who.Keeper) or Steer.length(to_ball) < 1.0 or (!loses_the_ball(y.gaze, to_ball) and body_off <= 0.5 * F32.pi)
		},
	)
	goal = step_of(Story.goal_at)
	away = breaking(
		{ from: goal, to: goal + 1 },
		|k, w| {
			vel = { x: float_at(k, { who: w, field: Tracks.vel_x }), z: float_at(k, { who: w, field: Tracks.vel_z }) }
			to_ball = Steer.minus(Steer.flat(Story.aim), place_at(k, w))
			w == Who.index(Who.Keeper) or Steer.length(vel) <= 1.5 or Steer.dot(vel, to_ball) >= 0.0
		},
	)
	bad.is_empty() and away.is_empty()
}

# The jostle: from a second in until the kick, teammates stand at least 2 m
# apart (BEHAVIOR.md: no two players within 2 m but for a marker and his
# man and the screener and the keeper, who are on opposite sides).
expect {
	bad = breaking(
		{ from: 60, to: step_of(Story.kick_at) },
		|k, w| {
			me = Play.player(Who.all.get(w) ?? Who.Keeper)
			Play.cast.players.all(|o| o.who == me.who or o.side != me.side or Steer.length(Steer.minus(place_at(k, o.index), place_at(k, w))) >= 2.0)
		},
	)
	bad.is_empty()
}

# The taker's step back and survey: for the last 1.5 s before he walks in he
# stands still, about six steps (4 to 5 m) back from the ball.
expect {
	match (Play.player(Who.Taker)).role {
		Kicker(taker) => {
			to = step_of(Beats.written_at(taker.walks_in))
			from = to - steps_for(1.5)
			bad = breaking(
				{ from, to },
				|k, w| {
					back = Steer.length(Steer.minus(place_at(k, w), Steer.flat(Play.cast.spot)))
					speed = Steer.length({ x: float_at(k, { who: w, field: Tracks.vel_x }), z: float_at(k, { who: w, field: Tracks.vel_z }) })
					w != Who.index(Who.Taker) or (speed < 0.1 and back >= 4.0 and back <= 5.0)
				},
			)
			bad.is_empty()
		}
		_ => Bool.False
	}
}

# The keeper after the goal: still down a second after it, on his feet
# within 3 s of it.
expect Mind.keeper_rise(Story.goal_at.plus(1.0)) == 0.0
expect Mind.keeper_rise(Story.goal_at.plus(3.0)) == 1.0

# By GOAL nobody is in the goal mouth: between the posts, a stride either
# side, from the net to 2 m out.
expect {
	banner = step_of(Beats.written_at(Beats.banner_at))
	Who.all.all(
		|who| {
			at = place_at(banner, Who.index(who))
			at.x.abs() > Pitch.goal_half + 0.5 or at.z > 2.0
		},
	)
}
