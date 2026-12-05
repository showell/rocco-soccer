## How the pitch looks: the mown stripes and the run-off, the chalk lines,
## the goal and its net, the corner flag and the advertising boards, from
## the JavaScript scene's `pitch_ground`, `pitch_lines` and `still_draws`.
## The pitch is in metres: x runs along the goal line (the goal's middle at
## 0, the corner flag at x = 34), z out from it into the pitch, y up; the
## net is behind the line, at negative z.
import linalg.Quat
import mesh.Mesh
import pf.Draw
import pf.Vocabulary

PitchArt := [].{

	## Everything on the pitch that never moves, as Scene nodes.
	pitch_draws : List(Vocabulary.Node)
	pitch_draws = List.join([
		ground,
		chalk,
		goal,
		flag,
		boards,
	]).map_with_index(|piece, i| Draw(drawn(piece, i)))

	## The goal's half width and the crossbar's height, in metres.
	goal_half : F32
	goal_half = 3.66

	goal_high : F32
	goal_high = 2.44
}

## The pitch's draw ids start here, clear of the players' and the ball's.
first_id : U64
first_id = 100000

Vec3 : {
	x : F32,
	y : F32,
	z : F32,
}

## A place on the ground, x along the goal line and z out from it.
Spot : { x : F32, z : F32 }

## Two places on the ground, a line's ends or a box's corners.
Span : { from : Spot, to : Spot }

Rgb : {
	r : F32,
	g : F32,
	b : F32,
}

Piece : {
	shape : [Cube, Cylinder],
	pos : Vec3,
	size : Vec3,
	rot : Vocabulary.Quat,
	tint : Rgb,
	casts_shadow : Bool,
}

## How a rod looks: its shape, its width across and its colour.
RodLook : {
	shape : [Cube, Cylinder],
	width : F32,
	tint : Rgb,
}

drawn : Piece, U64 -> Vocabulary.Draw
drawn = |piece, i| {
	shape = match piece.shape {
		Cube => Cube
		Cylinder => Cylinder
	}
	{
		..Draw.default,
		id: first_id + i,
		mesh: Mesh.primitive(shape),
		pos: piece.pos,
		scale: piece.size,
		rot: piece.rot,
		tint: piece.tint,
		casts_shadow: piece.casts_shadow,
	}
}

grass_light : Rgb
grass_light = {
	r: 0.09,
	g: 0.24,
	b: 0.055,
}

grass_dark : Rgb
grass_dark = {
	r: 0.07,
	g: 0.2,
	b: 0.045,
}

run_off : Rgb
run_off = {
	r: 0.065,
	g: 0.17,
	b: 0.045,
}

chalk_white : Rgb
chalk_white = {
	r: 0.75,
	g: 0.75,
	b: 0.72,
}

post : RodLook
post = {
	shape: Cylinder,
	width: 0.12,
	tint: {
		r: 0.85,
		g: 0.85,
		b: 0.85,
	},
}

net_frame : RodLook
net_frame = {
	shape: Cube,
	width: 0.04,
	tint: net_grey,
}

net_cord : RodLook
net_cord = {
	shape: Cube,
	width: 0.012,
	tint: net_grey,
}

flag_pole : RodLook
flag_pole = {
	shape: Cylinder,
	width: 0.04,
	tint: {
		r: 0.8,
		g: 0.7,
		b: 0.05,
	},
}

net_grey : Rgb
net_grey = {
	r: 0.45,
	g: 0.45,
	b: 0.45,
}

board_colours : List(Rgb)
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

## A point `y` metres over a spot on the ground.
over : Spot, F32 -> Vec3
over = |spot, y| { x: spot.x, y, z: spot.z }

## A block resting on the ground, `high` tall, its corners at `span`.
standing : Span, { high : F32, tint : Rgb } -> Piece
standing = |span, look| {
	middle = { x: (span.from.x + span.to.x) / 2.0, z: (span.from.z + span.to.z) / 2.0 }
	size = {
		x: (span.to.x - span.from.x).abs(),
		y: look.high,
		z: (span.to.z - span.from.z).abs(),
	}
	{
		shape: Cube,
		pos: over(middle, look.high / 2.0),
		size,
		rot: Quat.identity,
		tint: look.tint,
		casts_shadow: Bool.True,
	}
}

## A flat sheet of grass 2 cm thick, its top `lift` over the ground.
grass : Span, { lift : F32, tint : Rgb } -> Piece
grass = |span, look| {
	sheet = standing(span, { high: 0.02, tint: look.tint })
	{
		..sheet,
		pos: { ..sheet.pos, y: look.lift - 0.01 },
		casts_shadow: Bool.False,
	}
}

## A rod from one end to the other.
rod : RodLook, { from : Vec3, to : Vec3 } -> Piece
rod = |look, ends| {
	a = ends.from
	b = ends.to
	span = {
		x: b.x - a.x,
		y: b.y - a.y,
		z: b.z - a.z,
	}
	length = (span.x * span.x + span.y * span.y + span.z * span.z).sqrt()
	along = {
		x: span.x / length,
		y: span.y / length,
		z: span.z / length,
	}
	middle = {
		x: (a.x + b.x) / 2.0,
		y: (a.y + b.y) / 2.0,
		z: (a.z + b.z) / 2.0,
	}
	size = {
		x: look.width,
		y: length,
		z: look.width,
	}
	rot = Quat.between(
		{
			x: 0.0,
			y: 1.0,
			z: 0.0,
		},
		along,
	)
	{
		shape: look.shape,
		pos: middle,
		size,
		rot,
		tint: look.tint,
		casts_shadow: Bool.True,
	}
}

## The grass: the run-off all round, and mown stripes 5.5 m deep across the
## pitch from the goal line out.
ground : List(Piece)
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
chalk_line : Span -> Piece
chalk_line = |span| {
	dx = span.to.x - span.from.x
	dz = span.to.z - span.from.z
	length = (dx * dx + dz * dz).sqrt()
	middle = { x: (span.from.x + span.to.x) / 2.0, z: (span.from.z + span.to.z) / 2.0 }
	yaw = F32.atan2({ x: dx, y: -dz })
	size = {
		x: length + 0.12,
		y: 0.006,
		z: 0.12,
	}
	{
		shape: Cube,
		pos: over(middle, 0.003),
		size,
		rot: Quat.from_yaw(yaw),
		tint: chalk_white,
		casts_shadow: Bool.False,
	}
}

## A chalk arc about `centre`, from angle `from` to `to`, in `pieces`.
chalk_arc : { centre : Spot, radius : F32 },
{
	from : F32,
	to : F32,
	pieces : U64,
} -> List(Piece)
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
chalk : List(Piece)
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

## The posts and the crossbar, the net's frame, and its mesh: cords every
## 25 cm down the back, and eight across it.
goal : List(Piece)
goal = {
	half = PitchArt.goal_half
	high = PitchArt.goal_high
	sides = [-half, half]
	posts = sides.map(
		|x| rod(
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
	roof = sides.map(
		|x| rod(net_frame, { from: { x, y: high, z: -0.05 }, to: { x, y: 2.25, z: -1.0 } }),
	)
	backs = sides.map(
		|x| rod(net_frame, { from: { x, y: 2.25, z: -1.0 }, to: { x, y: 0.0, z: -2.0 } }),
	)
	bar = rod(
		post,
		{
			from: over({ x: -half - 0.06, z: 0.0 }, high),
			to: over({ x: half + 0.06, z: 0.0 }, high),
		},
	)
	foot = rod(
		net_frame,
		{ from: over({ x: -half, z: -2.0 }, 0.02), to: over({ x: half, z: -2.0 }, 0.02) },
	)
	cords = indices(30).map(
		|i| {
			x = -half + 0.25 * i.to_f32() + 0.125
			rod(net_cord, { from: { x, y: 0.0, z: -2.0 }, to: { x, y: 2.25, z: -1.0 } })
		},
	)
	rows = indices(8).map(
		|n| {
			s = (n + 1).to_f32() / 9.0
			rod(
				net_cord,
				{
					from: over({ x: -half, z: s - 2.0 }, 2.25 * s),
					to: over({ x: half, z: s - 2.0 }, 2.25 * s),
				},
			)
		},
	)
	List.join([
		posts,
		roof,
		backs,
		[bar, foot],
		cords,
		rows,
	])
}

## The corner flag's pole and its flag. TODO step 3: the flag waves.
flag : List(Piece)
flag = {
	corner = { x: 34.0, z: 0.0 }
	pole = rod(flag_pole, { from: over(corner, 0.0), to: over(corner, 1.5) })
	cloth = standing(
		{ from: { x: 33.64, z: -0.005 }, to: { x: 34.0, z: 0.005 } },
		{
			high: 0.3,
			tint: {
				r: 0.85,
				g: 0.15,
				b: 0.05,
			},
		},
	)
	[pole, { ..cloth, pos: { ..cloth.pos, y: 1.34 } }]
}

## The advertising boards behind the goal line and down the far touchline.
boards : List(Piece)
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

colour_at : U64 -> Rgb
colour_at = |i| board_colours.get(i % board_colours.len()) ?? chalk_white

## The numbers 0 up to `n`, not counting `n`.
indices : U64 -> List(U64)
indices = |n| List.repeat({}, n).map_with_index(|_, i| i)

expect PitchArt.pitch_draws.len() == 100
