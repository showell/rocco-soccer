## How the pitch looks: the mown stripes and the run-off, the chalk lines,
## the goal's frame, the corner flag and the advertising boards, from the
## JavaScript scene's `pitch_ground`, `pitch_lines`, `still_draws` and
## `emit_flag`. The net is NetArt's. The pitch is in metres: x runs along
## the goal line (the goal's middle at 0, the corner flag at x = 34), z out
## from it into the pitch, y up; the net is behind the line, at negative z.
import Parts
import Pitch
import StoryTime
import linalg.Quat
import linalg.Vec3

PitchArt := [].{

	## Everything on the pitch that never moves.
	still_parts : List(Parts.Part)
	still_parts = List.join([ground, chalk, goal_frame, boards, [flag_pole]])

	## The corner flag's cloth at story time `t`, waving.
	flag_cloth_at : StoryTime -> Parts.Part
	flag_cloth_at = |t| {
		wave = 0.12 * (5.0 * t.to_seconds()).sin()
		cloth = Parts.at(
			{
				shape: Cube,
				tint: {
					r: 0.85,
					g: 0.15,
					b: 0.05,
				},
			},
			{
				pos: {
					x: 33.82,
					y: 1.34,
					z: 0.07 + wave / 2.0,
				},
				size: {
					x: 0.36,
					y: 0.3,
					z: 0.01,
				},
			},
		)
		{ ..cloth, rot: Quat.from_yaw(-0.4 - 2.0 * wave) }
	}

	## The ball at `at`, turned `spin` about the upright.
	ball_part : Vec3.Vec3, F32 -> Parts.Part
	ball_part = |at, spin| {
		size = Pitch.ball_size
		ball = Parts.at(
			{
				shape: Sphere,
				tint: {
					r: 0.9,
					g: 0.9,
					b: 0.88,
				},
			},
			{
				pos: at,
				size: {
					x: size,
					y: size,
					z: size,
				},
			},
		)
		{ ..ball, rot: Quat.from_yaw(spin) }
	}
}

## A place on the ground, x along the goal line and z out from it.
Spot : { x : F32, z : F32 }

## Two places on the ground, a line's ends or a box's corners.
Span : { from : Spot, to : Spot }

grass_light : Parts.Rgb
grass_light = {
	r: 0.09,
	g: 0.24,
	b: 0.055,
}

grass_dark : Parts.Rgb
grass_dark = {
	r: 0.07,
	g: 0.2,
	b: 0.045,
}

run_off : Parts.Rgb
run_off = {
	r: 0.065,
	g: 0.17,
	b: 0.045,
}

chalk_white : Parts.Rgb
chalk_white = {
	r: 0.75,
	g: 0.75,
	b: 0.72,
}

post : {
	shape : [Cube, Cylinder],
	width : F32,
	tint : Parts.Rgb,
}
post = {
	shape: Cylinder,
	width: 0.12,
	tint: {
		r: 0.85,
		g: 0.85,
		b: 0.85,
	},
}

board_colours : List(Parts.Rgb)
board_colours = [
	{
		r: 0.7,
		g: 0.55,
		b: 0.03,
	},
	{
		r: 0.03,
		g: 0.12,
		b: 0.35,
	},
	{
		r: 0.6,
		g: 0.05,
		b: 0.05,
	},
	{
		r: 0.8,
		g: 0.8,
		b: 0.8,
	},
	{
		r: 0.05,
		g: 0.35,
		b: 0.15,
	},
]

## A block resting on the ground, `high` tall, its corners at `span`.
standing : Span, { high : F32, tint : Parts.Rgb } -> Parts.Part
standing = |span, look| {
	middle = {
		x: (span.from.x + span.to.x) / 2.0,
		y: look.high / 2.0,
		z: (span.from.z + span.to.z) / 2.0,
	}
	size = {
		x: (span.to.x - span.from.x).abs(),
		y: look.high,
		z: (span.to.z - span.from.z).abs(),
	}
	Parts.at({ shape: Cube, tint: look.tint }, { pos: middle, size })
}

## A flat sheet of grass 2 cm thick, its top `lift` over the ground.
grass : Span, { lift : F32, tint : Parts.Rgb } -> Parts.Part
grass = |span, look| {
	sheet = standing(span, { high: 0.02, tint: look.tint })
	{
		..sheet,
		pos: { ..sheet.pos, y: look.lift - 0.01 },
		casts_shadow: Bool.False,
	}
}

## The grass: the run-off all round, and mown stripes 5.5 m deep across the
## pitch from the goal line out.
ground : List(Parts.Part)
ground = {
	stripes = indices(11).map(
		|j| {
			z = 5.5 * j.to_f32()
			tint = if (j % 2 == 0) grass_dark else grass_light
			grass({ from: { x: -34.0, z }, to: { x: 34.0, z: z + 5.5 } }, { lift: 0.0, tint })
		},
	)
	everywhere = { from: { x: -200.0, z: -200.0 }, to: { x: 200.0, z: 200.0 } }
	List.prepend(stripes, grass(everywhere, { lift: -0.01, tint: run_off }))
}

## A chalk line on the grass, 12 cm wide.
chalk_line : Span -> Parts.Part
chalk_line = |span| {
	dx = span.to.x - span.from.x
	dz = span.to.z - span.from.z
	length = (dx * dx + dz * dz).sqrt()
	middle = {
		x: (span.from.x + span.to.x) / 2.0,
		y: 0.003,
		z: (span.from.z + span.to.z) / 2.0,
	}
	line = Parts.at(
		{ shape: Cube, tint: chalk_white },
		{
			pos: middle,
			size: {
				x: length + 0.12,
				y: 0.006,
				z: 0.12,
			},
		},
	)
	{
		..line,
		rot: Quat.from_yaw(F32.atan2({ x: dx, y: -dz })),
		casts_shadow: Bool.False,
	}
}

## A chalk arc about `centre`, from angle `from` to `to`, in `pieces`.
chalk_arc : { centre : Spot, radius : F32 },
{
	from : F32,
	to : F32,
	pieces : U64,
} -> List(Parts.Part)
chalk_arc = |circle, sweep| {
	on_circle = |k| {
		angle = sweep.from + (sweep.to - sweep.from) * k.to_f32() / sweep.pieces.to_f32()
		{
			x: circle.centre.x + circle.radius * angle.cos(),
			z: circle.centre.z + circle.radius * angle.sin(),
		}
	}
	indices(sweep.pieces).map(|i| chalk_line({ from: on_circle(i), to: on_circle(i + 1) }))
}

## The goal line and touchlines, the penalty area, the six-yard box, the
## penalty spot, the arc and the corner's quarter circle.
chalk : List(Parts.Part)
chalk = {
	lines = [
		{ from: { x: -34.0, z: 0.0 }, to: { x: 34.0, z: 0.0 } },
		{ from: { x: 34.0, z: 0.0 }, to: { x: 34.0, z: 60.0 } },
		{ from: { x: -34.0, z: 0.0 }, to: { x: -34.0, z: 60.0 } },
		{ from: { x: -20.16, z: 0.0 }, to: { x: -20.16, z: 16.5 } },
		{ from: { x: -20.16, z: 16.5 }, to: { x: 20.16, z: 16.5 } },
		{ from: { x: 20.16, z: 16.5 }, to: { x: 20.16, z: 0.0 } },
		{ from: { x: -9.16, z: 0.0 }, to: { x: -9.16, z: 5.5 } },
		{ from: { x: -9.16, z: 5.5 }, to: { x: 9.16, z: 5.5 } },
		{ from: { x: 9.16, z: 5.5 }, to: { x: 9.16, z: 0.0 } },
		{ from: { x: -0.07, z: 11.0 }, to: { x: 0.07, z: 11.0 } },
	]
	box_arc = chalk_arc(
		{ centre: { x: 0.0, z: 11.0 }, radius: 9.15 },
		{
			from: 0.6435,
			to: 2.4981,
			pieces: 10,
		},
	)
	corner_arc = chalk_arc(
		{ centre: { x: 34.0, z: 0.0 }, radius: 1.0 },
		{
			from: 1.5708,
			to: 3.1416,
			pieces: 5,
		},
	)
	List.join([lines.map(chalk_line), box_arc, corner_arc])
}

## The posts and the crossbar.
goal_frame : List(Parts.Part)
goal_frame = {
	half = Pitch.goal_half
	high = Pitch.goal_high
	posts = [-half, half].map(
		|x| Parts.rod(
			post,
			{
				from: { x, y: 0.0, z: 0.0 },
				to: {
					x,
					y: high + 0.06,
					z: 0.0,
				},
			},
		),
	)
	bar = Parts.rod(
		post,
		{
			from: {
				x: -half - 0.06,
				y: high,
				z: 0.0,
			},
			to: {
				x: half + 0.06,
				y: high,
				z: 0.0,
			},
		},
	)
	List.append(posts, bar)
}

## The corner flag's pole.
flag_pole : Parts.Part
flag_pole = Parts.rod(
	{
		shape: Cylinder,
		width: 0.04,
		tint: {
			r: 0.8,
			g: 0.7,
			b: 0.05,
		},
	},
	{
		from: {
			x: 34.0,
			y: 0.0,
			z: 0.0,
		},
		to: {
			x: 34.0,
			y: 1.5,
			z: 0.0,
		},
	},
)

## The advertising boards behind the goal line and down the far touchline.
boards : List(Parts.Part)
boards = {
	behind = indices(9).map(
		|b| {
			x = -36.0 + 8.0 * b.to_f32()
			standing(
				{ from: { x: x + 0.05, z: -4.56 }, to: { x: x + 7.95, z: -4.44 } },
				{ high: 0.9, tint: colour_at(b) },
			)
		},
	)
	along = indices(6).map(
		|c| {
			z = 8.0 * c.to_f32() - 1.95
			standing(
				{ from: { x: -37.56, z }, to: { x: -37.44, z: z + 7.9 } },
				{ high: 0.9, tint: colour_at(c + 2) },
			)
		},
	)
	List.concat(behind, along)
}

colour_at : U64 -> Parts.Rgb
colour_at = |i|
	match board_colours.get(i % board_colours.len()) {
		Ok(colour) => colour
		Err(_) => crash "PitchArt.colour_at: a place past the boards' colours"
	}

## The numbers 0 up to `n`, not counting `n`.
indices : U64 -> List(U64)
indices = |n| List.repeat({}, n).map_with_index(|_, i| i)

expect PitchArt.still_parts.len() == 56
