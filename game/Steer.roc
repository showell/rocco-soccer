## The steering pieces and the move step, on the ground (x and z, in metres
## and seconds): how a player turns what he wants into where he goes, held
## to his body's limits, and how bodies that touch are kept apart. Pure
## maths on small values; the simulation (Sim) puts them together.
import Body
import Ease

Steer := [].{

	## A place, a velocity or an offset on the ground.
	Plane : { x : F32, z : F32 }

	## Where a body is and how it is moving.
	Motion : { at : Plane, vel : Plane }

	## The velocity that follows a moving target: its own velocity, plus a
	## pull toward it that closes the gap in about half a second, no faster
	## than `cap`.
	tracking : Motion,
	{
		target : Plane,
		target_vel : Plane,
		cap : F32,
	} -> Plane
	tracking = |me, aim| {
		gap = Steer.minus(aim.target, me.at)
		want = Steer.plus(aim.target_vel, Steer.scaled(gap, pull))
		Steer.capped(want, aim.cap)
	}

	## The velocity that arrives at a still target and stops there: straight
	## at it, no faster than `cap`, and no faster than his braking can stop
	## in the distance left (at 0.8 of it, for a margin), slowing to a stop
	## over the last stretch.
	arriving : Motion,
	{
		target : Plane,
		cap : F32,
		braking : F32,
	} -> Plane
	arriving = |me, aim| {
		gap = Steer.minus(aim.target, me.at)
		d = Steer.length(gap)
		if d < 0.000001 {
			{ x: 0.0, z: 0.0 }
		} else {
			speed = aim.cap.min((2.0 * 0.8 * aim.braking * d).sqrt()).min(settle * d)
			Steer.scaled(gap, speed / d)
		}
	}

	## A push away from every man nearer than `space`, stronger the nearer.
	separation : Plane, { others : List(Plane), space : F32 } -> Plane
	separation = |at, near|
		near.others.fold(
			{ x: 0.0, z: 0.0 },
			|push, other| {
				away = Steer.minus(at, other)
				d = length(away)
				if d >= near.space or d < 0.0001 {
					push
				} else {
					Steer.plus(
						push,
						Steer.scaled(away, push_speed * (near.space - d) / (near.space * d)),
					)
				}
			},
		)

	## One step of `dt` seconds toward the velocity he wants, held to his
	## limits: speeding up by his drive (none left at top speed), slowing by
	## his braking, turning by his sideways acceleration, never past his top
	## speed.
	moved : Motion,
	{
		want : Plane,
		limits : Body.Mobility,
		dt : F32,
	} -> Motion
	moved = |me, step| {
		lim = step.limits
		speed = length(me.vel)
		change = Steer.minus(step.want, me.vel)
		along = if (speed > 0.1) Steer.scaled(me.vel, 1.0 / speed) else Steer.unit_or(
			change,
			{ x: 1.0, z: 0.0 },
		)
		across = { x: -along.z, z: along.x }
		dt = step.dt
		ahead = Steer.dot(change, along) / dt
		side = Steer.dot(change, across) / dt
		push = (lim.drive * (1.0 - speed / lim.top)).max(0.0)
		ahead_held = if (ahead > 0.0) ahead.min(push) else ahead.max(-lim.braking)
		side_held = side.max(-lim.lateral).min(lim.lateral)
		vel = Steer.capped(
			Steer.plus(
				me.vel,
				Steer.plus(
					Steer.scaled(along, ahead_held * dt),
					Steer.scaled(across, side_held * dt),
				),
			),
			lim.top,
		)
		{ at: Steer.plus(me.at, Steer.scaled(vel, dt)), vel }
	}

	## Bodies that touch pushed apart: each pair nearer than their two radii
	## is moved apart along the line between them, each half the overlap,
	## and loses the velocity with which the two were closing. A few passes
	## in order settle a pile. Each body says whether it was touched.
	contact : List({ motion : Motion, radius : F32 }) -> List({ motion : Motion, touch : [Untouched, Touched] })
	contact = |bodies| {
		radii = bodies.map(|b| b.radius)
		start = bodies.map(|b| { motion: b.motion, touch: Untouched })
		List.repeat({}, contact_passes).fold(start, |now, _| contact_pass(now, radii))
	}

	## The sum of two plane vectors.
	plus : Plane, Plane -> Plane
	plus = |a, b| { x: a.x + b.x, z: a.z + b.z }

	## A plane vector scaled by `k`.
	scaled : Plane, F32 -> Plane
	scaled = |v, k| { x: v.x * k, z: v.z * k }

	## A point on the ground under `v`.
	flat : {
		x : F32,
		y : F32,
		z : F32,
	} -> Plane
	flat = |v| { x: v.x, z: v.z }

	## The difference of two plane vectors.
	minus : Plane, Plane -> Plane
	minus = |a, b| { x: a.x - b.x, z: a.z - b.z }

	## The dot product of two plane vectors.
	dot : Plane, Plane -> F32
	dot = |a, b| a.x * b.x + a.z * b.z

	## `v` made unit length, or `otherwise` when it has none.
	unit_or : Plane, Plane -> Plane
	unit_or = |v, otherwise| {
		n = Steer.length(v)
		if (n < 0.000001) otherwise else Steer.scaled(v, 1.0 / n)
	}

	## `v` no longer than `cap`.
	capped : Plane, F32 -> Plane
	capped = |v, cap| {
		n = Steer.length(v)
		if (n > cap) Steer.scaled(v, cap / n) else v
	}

	## The length of a plane vector.
	length : Plane -> F32
	length = |v| (v.x * v.x + v.z * v.z).sqrt()

	## A direction on the ground as a yaw: radians from +z toward +x, the
	## turn Quat.from_yaw makes.
	yaw_of : Plane -> F32
	yaw_of = |v| F32.atan2({ x: v.z, y: v.x })

	## The unit direction a yaw points along.
	direction_of : F32 -> Plane
	direction_of = |yaw| { x: yaw.sin(), z: yaw.cos() }

	## The turn from yaw `from` to yaw `to`, the short way round: -π to π.
	turn_between : F32, F32 -> F32
	turn_between = |from, to| {
		d = to - from
		two_pi = 2.0 * F32.pi
		d - two_pi * Ease.floor((d + F32.pi) / two_pi)
	}

	## A yaw turned toward `to`, the short way, by no more than `most`.
	turned_toward : F32, { to : F32, most : F32 } -> F32
	turned_toward = |from, aim| {
		d = Steer.turn_between(from, aim.to).max(-aim.most).min(aim.most)
		from + d
	}
}

## How hard tracking pulls toward its target, per second.
pull : F32
pull = 2.0

## How fast an arrival closes its last stretch, per metre left.
settle : F32
settle = 4.0

## How fast separation pushes a man away at the closest.
push_speed : F32
push_speed = 2.0

## The passes contact makes over the pairs.
contact_passes : U64
contact_passes = 4




## One pass over every pair, in order.
contact_pass : List(
	{ motion : Steer.Motion, touch : [Untouched, Touched] },
),
List(F32) -> List({ motion : Steer.Motion, touch : [Untouched, Touched] })
contact_pass = |bodies, radii| {
	count = bodies.len()
	pairs = List.repeat({}, count * count).map_with_index(
		|_, k| { i: k // count, j: k % count },
	).keep_if(|p| p.i < p.j)
	pairs.fold(bodies, |now, pair| separated(now, { pair, reach: (radii.get(pair.i) ?? 0.0) + (radii.get(pair.j) ?? 0.0) }))
}

## One pair pushed apart, if it overlaps.
separated : List({ motion : Steer.Motion, touch : [Untouched, Touched] }),
{
	pair : { i : U64, j : U64 },
	reach : F32,
} -> List({ motion : Steer.Motion, touch : [Untouched, Touched] })
separated = |bodies, which| {
	match (bodies.get(which.pair.i), bodies.get(which.pair.j)) {
		(Ok(a), Ok(b)) => {
			gap = Steer.minus(b.motion.at, a.motion.at)
			d = Steer.length(gap)
			reach = which.reach
			if d >= reach {
				bodies
			} else {
				normal = Steer.unit_or(gap, { x: 1.0, z: 0.0 })
				half = 0.5 * (reach - d)
				closing = Steer.dot(Steer.minus(a.motion.vel, b.motion.vel), normal)
				stop = if (closing > 0.0) 0.5 * closing else 0.0
				a_after = {
					at: Steer.minus(a.motion.at, Steer.scaled(normal, half)),
					vel: Steer.minus(a.motion.vel, Steer.scaled(normal, stop)),
				}
				b_after = {
					at: Steer.plus(b.motion.at, Steer.scaled(normal, half)),
					vel: Steer.plus(b.motion.vel, Steer.scaled(normal, stop)),
				}
				bodies.map_with_index(
					|body, k|
						if k == which.pair.i {
							{ motion: a_after, touch: Touched }
						} else if k == which.pair.j {
							{ motion: b_after, touch: Touched }
						} else {
							body
						},
				)
			}
		}
		_ => bodies
	}
}

limits : Body.Mobility
limits = {
	top: 8.0,
	drive: 7.5,
	braking: 5.0,
	lateral: 6.0,
	radius: 0.25,
	reaction: 0.25,
	turn: 7.5,
	glance: 12.0,
}

# From standstill he speeds up by his drive, no faster.
expect {
	after = Steer.moved(
		{ at: { x: 0.0, z: 0.0 }, vel: { x: 0.0, z: 0.0 } },
		{
			want: { x: 8.0, z: 0.0 },
			limits,
			dt: 0.1,
		},
	)
	(after.vel.x - 0.75).abs() < 0.001
}
# He brakes no harder than his braking.
expect {
	after = Steer.moved(
		{ at: { x: 0.0, z: 0.0 }, vel: { x: 6.0, z: 0.0 } },
		{
			want: { x: 0.0, z: 0.0 },
			limits,
			dt: 0.1,
		},
	)
	(after.vel.x - 5.5).abs() < 0.001
}
# Two overlapping bodies end apart, by their own two radii.
expect {
	touched = Steer.contact(
		[
			{ motion: { at: { x: 0.0, z: 0.0 }, vel: { x: 1.0, z: 0.0 } }, radius: 0.25 },
			{ motion: { at: { x: 0.2, z: 0.0 }, vel: { x: 0.0, z: 0.0 } }, radius: 0.3 },
		],
	)
	match (touched.get(0), touched.get(1)) {
		(Ok(a), Ok(b)) => (
			Steer.length(
				Steer.minus(b.motion.at, a.motion.at),
			) - 0.55
		).abs() < 0.001 and a.touch == Touched
		_ => Bool.False
	}
}
