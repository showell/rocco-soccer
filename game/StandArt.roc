## How the stadium looks, kept simple as the JavaScript scene's
## `emit_stand` and `emit_fan_flags` keep it: two stands of concrete tiers,
## a block of crowd for every two seats, a back wall and a roof. After the
## goal ROC's fans jump and raise their flags.
import Beats
import Ease
import Parts
import StoryTime
import PlayerArt
import linalg.Quat
import linalg.Vec3

StandArt := [].{

	## The stands, their crowd and the fans' flags at story time `t`.
	stand_parts_at : StoryTime -> List(Parts.Part)
	stand_parts_at = |t| List.join([
		stand_parts(end_stand, t),
		stand_parts(side_stand, t),
		fan_flags_at(t),
	])
}

## A stand starting at `origin`, `length` metres along `along`, rising away
## from the pitch along `out`, its crowd picked by `seed`.
Stand : {
	origin : Vec3.Vec3,
	along : Vec3.Vec3,
	out : Vec3.Vec3,
	length : F32,
	seed : U64,
}

## The stand behind the goal line, where ROC's fans are.
end_stand : Stand
end_stand = {
	origin: {
		x: -46.0,
		y: 0.0,
		z: -7.0,
	},
	along: {
		x: 1.0,
		y: 0.0,
		z: 0.0,
	},
	out: {
		x: 0.0,
		y: 0.0,
		z: -1.0,
	},
	length: 74.0,
	seed: 100,
}

## The stand down the far touchline.
side_stand : Stand
side_stand = {
	origin: {
		x: -40.0,
		y: 0.0,
		z: -6.0,
	},
	along: {
		x: 0.0,
		y: 0.0,
		z: 1.0,
	},
	out: {
		x: -1.0,
		y: 0.0,
		z: 0.0,
	},
	length: 76.0,
	seed: 9000,
}

tiers : U64
tiers = 9

concrete : Parts.Rgb
concrete = {
	r: 0.32,
	g: 0.32,
	b: 0.34,
}

roof_grey : Parts.Rgb
roof_grey = {
	r: 0.12,
	g: 0.13,
	b: 0.15,
}

## The crowd's colours: ROC's fans in the two purples (they jump after the
## goal), neutral shirts, and CPP's red last.
crowd_colours : List({ tint : Parts.Rgb, is_roc_fan : Bool })
crowd_colours = [
	{ tint: PlayerArt.roc_purple, is_roc_fan: Bool.True },
	{ tint: PlayerArt.roc_light, is_roc_fan: Bool.True },
	{
		tint: {
			r: 0.7,
			g: 0.7,
			b: 0.7,
		},
		is_roc_fan: Bool.False,
	},
	{
		tint: {
			r: 0.08,
			g: 0.08,
			b: 0.1,
		},
		is_roc_fan: Bool.False,
	},
	{
		tint: {
			r: 0.5,
			g: 0.36,
			b: 0.25,
		},
		is_roc_fan: Bool.False,
	},
	{
		tint: {
			r: 0.3,
			g: 0.2,
			b: 0.12,
		},
		is_roc_fan: Bool.False,
	},
	{ tint: PlayerArt.roc_purple, is_roc_fan: Bool.True },
	{
		tint: {
			r: 0.5,
			g: 0.04,
			b: 0.04,
		},
		is_roc_fan: Bool.False,
	},
]

## A tread's top, tier `k` up: 1.3 m for the first, 0.7 m a tier more.
tread_top : F32 -> F32
tread_top = |k| 1.3 + 0.7 * k

## A place in a stand: `a` metres along it, `f` tiers out, `y` up.
stand_point : Stand,
{
	a : F32,
	f : F32,
	y : F32,
} -> Vec3.Vec3
stand_point = |stand, at| {
	o = stand.origin
	{
		x: o.x + stand.along.x * at.a + stand.out.x * at.f,
		y: at.y,
		z: o.z + stand.along.z * at.a + stand.out.z * at.f,
	}
}

## A box in a stand from (a0, f0, y0) to (a1, f1, y1), its sides along the
## stand.
stand_box : Stand,
{
	from : {
		a : F32,
		f : F32,
		y : F32,
	},
	to : {
		a : F32,
		f : F32,
		y : F32,
	},
	tint : Parts.Rgb,
} -> Parts.Part
stand_box = |stand, box| {
	middle = stand_point(
		stand,
		{
			a: (box.from.a + box.to.a) / 2.0,
			f: (box.from.f + box.to.f) / 2.0,
			y: (box.from.y + box.to.y) / 2.0,
		},
	)
	turn = Quat.between(
		{
			x: 1.0,
			y: 0.0,
			z: 0.0,
		},
		stand.along,
	)
	size = {
		x: (box.to.a - box.from.a).abs(),
		y: (box.to.y - box.from.y).abs(),
		z: (box.to.f - box.from.f).abs(),
	}
	{ ..Parts.at({ shape: Cube, tint: box.tint }, { pos: middle, size }), rot: turn }
}

## A stand's concrete (a block a tier, the back wall and the roof) and its
## crowd at story time `t`.
stand_parts : Stand, StoryTime -> List(Parts.Part)
stand_parts = |stand, t| {
	length = stand.length
	steps = indices(tiers).map(
		|k| stand_box(
			stand,
			{
				from: {
					a: 0.0,
					f: k.to_f32(),
					y: 0.0,
				},
				to: {
					a: length,
					f: k.to_f32() + 1.0,
					y: tread_top(k.to_f32()),
				},
				tint: concrete,
			},
		),
	)
	top = tread_top(tiers.to_f32()) + 2.5
	back = stand_box(
		stand,
		{
			from: {
				a: 0.0,
				f: tiers.to_f32(),
				y: 0.0,
			},
			to: {
				a: length,
				f: tiers.to_f32() + 0.4,
				y: top,
			},
			tint: concrete,
		},
	)
	roof = stand_box(
		stand,
		{
			from: {
				a: 0.0,
				f: 2.0,
				y: top - 0.4,
			},
			to: {
				a: length,
				f: tiers.to_f32() + 0.4,
				y: top - 0.2,
			},
			tint: roof_grey,
		},
	)
	List.join([
		steps,
		[back, roof],
		crowd_parts(stand, t),
	])
}

## The crowd on a stand's treads, one block every 2 m, its colour and height
## picked by the stand's seed. After the goal ROC's fans hop.
crowd_parts : Stand, StoryTime -> List(Parts.Part)
crowd_parts = |stand, t| {
	cheer = Ease.smoothstep((t.since(Beats.goal.story) - 0.2) / 0.3)
	per_tier = ((stand.length - 1.9) / 2.0).to_u64_wrap() + 1
	indices(tiers * per_tier).map(
		|n| {
			k = (n // per_tier).to_f32()
			c = 0.2 + 2.0 * (n % per_tier).to_f32()
			h = hash01(stand.seed + n + 1)
			pick = match crowd_colours.get((h * 8.0).to_u64_wrap() % crowd_colours.len()) {
				Ok(colour) => colour
				Err(_) => crash "StandArt.crowd_parts: a pick past the crowd's colours"
			}
			bounce = (11.0 * t.to_seconds() + 7.0 * h).sin().max(0.0)
			hop = if (pick.is_roc_fan) cheer * 0.3 * bounce else 0.0
			tall = 0.6 + 0.3 * hash01(stand.seed + n + 5001)
			y = tread_top(k) + hop
			stand_box(
				stand,
				{
					from: {
						a: c,
						f: k + 0.3,
						y,
					},
					to: {
						a: c + 1.8,
						f: k + 0.6,
						y: y + tall,
					},
					tint: pick.tint,
				},
			)
		},
	)
}

## ROC's fans' flags in the end stand, raised once the ball is in and
## waved: a pole and a cloth of two stripes, each on its own beat. Each is
## (x along the stand, tier).
fan_flags : List((F32, F32))
fan_flags = [
	(12.5, 2.0),
	(15.8, 4.0),
	(18.4, 1.0),
	(20.9, 5.0),
	(23.6, 3.0),
	(26.2, 6.0),
	(9.6, 3.0),
]

fan_flags_at : StoryTime -> List(Parts.Part)
fan_flags_at = |t| {
	up = Ease.smoothstep((t.since(Beats.goal.story) - 0.6) / 0.8)
	if up <= 0.0 {
		[]
	} else {
		fan_flags.map_with_index(
			|(x, tier), i| fan_flag({
				x,
				tier,
				i: i.to_f32(),
				t: t.to_seconds(),
				up,
			}),
		).join()
	}
}

## One flag: its pole leaning on its beat, its cloth swinging.
fan_flag : {
	x : F32,
	tier : F32,
	i : F32,
	t : F32,
	up : F32,
} -> List(Parts.Part)
fan_flag = |flag| {
	up = flag.up
	foot = {
		x: flag.x,
		y: tread_top(flag.tier) + 0.6,
		z: -7.0 - flag.tier - 0.5,
	}
	lean = 0.5 * (2.3 * flag.t + 1.7 * flag.i).sin()
	top = Vec3.add(
		foot,
		{
			x: lean * up,
			y: 2.4 * up,
			z: 0.25 * up,
		},
	)
	swing = 1.3 * (2.3 * flag.t + 1.7 * flag.i + 0.6).cos()
	tip = Vec3.add(
		top,
		{
			x: 2.0 * up,
			y: -0.2 * up + 0.25 * swing * up,
			z: 0.5 * swing * up,
		},
	)
	second = if (Ease.cycle_time(flag.i, 2.0) < 1.0) {
		r: 0.85,
		g: 0.85,
		b: 0.85,
	} else PlayerArt.roc_light
	stripe = |dy, tint| {
		rod = Parts.rod(
			{
				shape: Cube,
				width: 0.6 * up,
				tint,
			},
			{
				from: Vec3.add(
					top,
					{
						x: 0.0,
						y: dy,
						z: 0.0,
					},
				),
				to: Vec3.add(
					tip,
					{
						x: 0.0,
						y: dy,
						z: 0.0,
					},
				),
			},
		)
		# Thin cloth with the sun behind it: it glows a little with the light
		# coming through, so it reads as cloth from the pitch.
		through = {
			r: 0.35 * tint.r,
			g: 0.35 * tint.g,
			b: 0.35 * tint.b,
		}
		{
			..rod,
			size: { ..rod.size, z: 0.02 },
			glow: through,
			casts_shadow: Bool.False,
		}
	}
	[
		Parts.rod(
			{
				shape: Cylinder,
				width: 0.06,
				tint: {
					r: 0.15,
					g: 0.15,
					b: 0.15,
				},
			},
			{ from: foot, to: top },
		),
		stripe(-0.3 * up, PlayerArt.roc_purple),
		stripe(-0.9 * up, second),
	]
}

## A fixed pseudo-random number from 0 to 1 for the integer `seed`.
hash01 : U64 -> F32
hash01 = |seed| {
	a = (seed * 2654435761 + 12345) % 4294967296
	b = ((a // 4096) * 1103515245 + 12345) % 2147483648
	b.to_f32() / 2147483648.0
}

## The numbers 0 up to `n`, not counting `n`.
indices : U64 -> List(U64)
indices = |n| List.repeat({}, n).map_with_index(|_, i| i)

expect hash01(7) >= 0.0 and hash01(7) < 1.0
