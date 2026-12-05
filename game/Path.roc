## Paths of keys on the ground, and directions along it, as the JavaScript
## scene's `path_at` and `flat_dir` give them. Paths run on the players'
## clock.
import PlayersTime
import linalg.Quat
import linalg.Vec3

Path := [].{

	## A key of a path: a place on the ground at a time.
	Key : {
		at : PlayersTime,
		x : F32,
		z : F32,
	}

	## The point on a path at `t`: a cubic Hermite through the keys, its
	## slopes from the neighbours, still at both ends and before the first
	## key and after the last. A path has at least one key.
	point_at : List(Key), PlayersTime -> Vec3.Vec3
	point_at = |keys, t|
		match (keys.first(), keys.last()) {
			(Ok(first), Ok(final)) =>
				if t <= first.at {
					{
						x: first.x,
						y: 0.0,
						z: first.z,
					}
				} else if t >= final.at {
					{
						x: final.x,
						y: 0.0,
						z: final.z,
					}
				} else {
					i = keys.keep_if(|k| k.at < t).len() - 1
					a = keys.get(i) ?? first
					b = keys.get(i + 1) ?? final
					h = b.at.since(a.at)
					u = t.since(a.at) / h
					ma = slope_at(keys, i)
					mb = slope_at(keys, i + 1)
					h00 = 2.0 * u * u * u - 3.0 * u * u + 1.0
					h10 = u * u * u - 2.0 * u * u + u
					h01 = -2.0 * u * u * u + 3.0 * u * u
					h11 = u * u * u - u * u
					x = h00 * a.x + h10 * h * ma.x + h01 * b.x + h11 * h * mb.x
					z = h00 * a.z + h10 * h * ma.z + h01 * b.z + h11 * h * mb.z
					{ x, y: 0.0, z }
				}
			_ => crash "Path.point_at: a path has no keys"
		}

	## The turn that faces a player along `facing` on the ground, +z his front.
	facing_turn : Vec3.Vec3 -> Quat.Quat
	facing_turn = |facing| Quat.between(
		{
			x: 0.0,
			y: 0.0,
			z: 1.0,
		},
		Vec3.normalize({
			x: facing.x,
			y: 0.0,
			z: facing.z,
		}),
	)

	## The unit direction of `v` on the ground, or `otherwise` when it has
	## none.
	flat_dir : Vec3.Vec3, Vec3.Vec3 -> Vec3.Vec3
	flat_dir = |v, otherwise| {
		n = (v.x * v.x + v.z * v.z).sqrt()
		if (n < 0.000001) otherwise else {
			x: v.x / n,
			y: 0.0,
			z: v.z / n,
		}
	}
}

## The path's slope at key `i`, from its neighbours; still at the ends, and
## still where he waits (a key at the same place as the one before or after
## it), so a wait doesn't drift past its place and back.
slope_at : List(Path.Key), U64 -> { x : F32, z : F32 }
slope_at = |keys, i| {
	still = { x: 0.0, z: 0.0 }
	if i == 0 or i + 1 >= keys.len() {
		still
	} else {
		match (
			keys.get(i - 1),
			keys.get(i),
			keys.get(i + 1),
		) {
			(
				Ok(a),
				Ok(here),
				Ok(b),
			) if is_same_place(a, here) or is_same_place(here, b) => still
			(Ok(a), _, Ok(b)) => {
				dt = b.at.since(a.at)
				{ x: (b.x - a.x) / dt, z: (b.z - a.z) / dt }
			}
			_ => still
		}
	}
}

is_same_place : Path.Key, Path.Key -> Bool
is_same_place = |a, b| a.x == b.x and a.z == b.z

# Halfway between two keys, and still after the last.

expect Path.point_at(two_keys, PlayersTime.from_seconds(0.5)) == {
	x: 2.0,
	y: 0.0,
	z: 2.0,
}
expect Path.point_at(two_keys, PlayersTime.from_seconds(5.0)) == {
	x: 3.0,
	y: 0.0,
	z: 2.0,
}

two_keys : List(Path.Key)
two_keys = [
	{
		at: PlayersTime.from_seconds(0.0),
		x: 1.0,
		z: 2.0,
	},
	{
		at: PlayersTime.from_seconds(1.0),
		x: 3.0,
		z: 2.0,
	},
]
