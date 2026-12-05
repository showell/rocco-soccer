## A piece of the picture: one of Rocco's primitives set down, sized, turned
## and tinted, as the JavaScript scene's Draws are, with the builders every
## `*Art` module draws with.
import linalg.Quat
import linalg.Vec3
import mesh.Mesh
import pf.Draw
import pf.Vocabulary

Parts := [].{

	## A primitive at `pos` sized `size` (a cube of side 1, a sphere of
	## diameter 1, a cylinder of diameter 1 and height 1 along y), turned
	## `rot`, its colour `tint` (linear), plus light of its own, `glow`.
	Part : {
		shape : [Cube, Sphere, Cylinder],
		pos : Vec3.Vec3,
		size : Vec3.Vec3,
		rot : Quat.Quat,
		tint : Rgb,
		casts_shadow : Bool,
		glow : Rgb,
	}

	Rgb : {
		r : F32,
		g : F32,
		b : F32,
	}

	## A shape at `pos`, sized `size`, unturned.
	at : {
		shape : [Cube, Sphere, Cylinder],
		tint : Rgb,
	},
	{ pos : Vec3.Vec3, size : Vec3.Vec3 } -> Part
	at = |look, place| {
		shape: look.shape,
		pos: place.pos,
		size: place.size,
		rot: Quat.identity,
		tint: look.tint,
		casts_shadow: Bool.True,
		glow: no_glow,
	}

	## A rod of `look.shape` from one end to the other, `look.width` across.
	rod : {
		shape : [Cube, Cylinder],
		width : F32,
		tint : Rgb,
	},
	{ from : Vec3.Vec3, to : Vec3.Vec3 } -> Part
	rod = |look, ends| {
		span = Vec3.sub(ends.to, ends.from)
		length = Vec3.length(span)
		along = if (length > 0.0) Vec3.scale(span, 1.0 / length) else {
			x: 0.0,
			y: 1.0,
			z: 0.0,
		}
		shape = match look.shape {
			Cube => Cube
			Cylinder => Cylinder
		}
		{
			shape,
			pos: Vec3.lerp(ends.from, ends.to, 0.5),
			size: {
				x: look.width,
				y: length,
				z: look.width,
			},
			rot: Quat.between(
				{
					x: 0.0,
					y: 1.0,
					z: 0.0,
				},
				along,
			),
			tint: look.tint,
			casts_shadow: Bool.True,
			glow: no_glow,
		}
	}

	## Pieces given in a frame placed in the world: turned by `turn` and set
	## at `root`.
	placed : List(Part), { root : Vec3.Vec3, turn : Quat.Quat } -> List(Part)
	placed = |pieces, frame|
		pieces.map(
			|p| {
				..p,
				pos: Vec3.add(frame.root, Quat.rotate(p.pos, frame.turn)),
				rot: Quat.mul(frame.turn, p.rot),
			},
		)

	## Pieces turned by `turn` about `pivot`.
	turned_about : List(Part), { pivot : Vec3.Vec3, turn : Quat.Quat } -> List(Part)
	turned_about = |pieces, frame|
		pieces.map(
			|p| {
				..p,
				pos: Vec3.add(frame.pivot, Quat.rotate(Vec3.sub(p.pos, frame.pivot), frame.turn)),
				rot: Quat.mul(frame.turn, p.rot),
			},
		)

	## A piece as a Scene node, with its draw id.
	node : Part, U64 -> Vocabulary.Node
	node = |p, id| {
		mesh = Mesh.primitive(
			match p.shape {
				Cube => Cube
				Sphere => Sphere
				Cylinder => Cylinder
			},
		)
		Draw({
			..Draw.default,
			id,
			mesh,
			pos: p.pos,
			scale: p.size,
			rot: p.rot,
			tint: p.tint,
			casts_shadow: p.casts_shadow,
			glow: p.glow,
		})
	}

	## Pieces as Scene nodes, their draw ids counting up from `first_id`.
	nodes : List(Part), U64 -> List(Vocabulary.Node)
	nodes = |pieces, first_id| pieces.map_with_index(|p, i| Parts.node(p, first_id + i))

	## A colour given as the sRGB hex it should show as, made linear.
	from_hex : U64 -> Rgb
	from_hex = |hex| {
		channel = |shift| linear(((hex // shift) % 256).to_f32() / 255.0)
		{
			r: channel(65536),
			g: channel(256),
			b: channel(1),
		}
	}
}

## An sRGB channel made linear, as near as 2.2's power has it.
linear : F32 -> F32
linear = |v| v.pow(2.2)

expect (Parts.from_hex(0xFFFFFF).g - 1.0).abs() < 0.001

## No light of its own.
no_glow : Parts.Rgb
no_glow = {
	r: 0.0,
	g: 0.0,
	b: 0.0,
}
