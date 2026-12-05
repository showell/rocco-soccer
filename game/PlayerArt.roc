## How the players look, from the JavaScript scene's `human_*` and
## `player_draws`: shorts, a shirt over a waist and chest, a neck, a round
## head, arms and legs on the Rig's joints, in each side's kit. ROC wear the
## Roc logo's purple, CPP red, the keeper his own kit with gloves. Each man's
## skin, hair, height and shirt number are his in Looks: the hair a crop, an
## afro, or the scorer's red crop with a beard; the number on the shirt's back.
import Beats
import Body
import Pose
import Play
import Parts
import Rig
import Squads
import Teams
import Who
import Looks
import linalg.Quat
import linalg.Vec3

PlayerArt := [].{

	## A player's pieces at a moment, in the world.
	player_pieces : Play.Player, Pose.Posed -> List(Parts.Part)
	player_pieces = |p, posed| {
		pose = posed.pose
		kit = kit_for(p.side, p.kit)
		body = body_pieces({ kit, skin: Looks.skin_of(p.look.shade) }, pose)
		with_hair = List.join([body, hair_pieces(p.look.hair, pose), number_pieces(p.look.number, { kit, pose })])
		tilted =
			if pose.tilt == 0.0 {
				with_hair
			} else {
				Parts.turned_about(
					with_hair,
					{
						pivot: pose.pelvis,
						turn: Quat.from_axis_angle(
							{
								x: 0.0,
								y: 0.0,
								z: 1.0,
							},
							pose.tilt,
						),
					},
				)
			}
		Parts.placed(tilted, { root: posed.state.root, turn: posed.state.turn })
	}

}

Kit : {
	shirt : Parts.Rgb,
	shorts : Parts.Rgb,
	socks : Parts.Rgb,
	gloves : [Bare, Gloves(Parts.Rgb)],
	number : Parts.Rgb,
}

## A side's kit, or its keeper's.
kit_for : [Roc, Cpp], [Outfield, Goalkeeper] -> Kit
kit_for = |side, kit|
	match (side, kit) {
		(Roc, Outfield) => {
			shirt: Teams.roc_kit,
			shorts: {
				r: 0.8,
				g: 0.8,
				b: 0.78,
			},
			socks: Teams.roc_kit,
			gloves: Bare,
			number: shirt_white,
		}
		(Cpp, Outfield) => {
			shirt: Teams.cpp_kit,
			shorts: {
				r: 0.03,
				g: 0.03,
				b: 0.04,
			},
			socks: Teams.cpp_kit,
			gloves: Bare,
			number: shirt_white,
		}
		(_, Goalkeeper) => {
			green = {
				r: 0.5,
				g: 0.68,
				b: 0.03,
			}
			{
				shirt: green,
				shorts: {
					r: 0.04,
					g: 0.04,
					b: 0.04,
				},
				socks: green,
				gloves: Gloves({
					r: 0.85,
					g: 0.85,
					b: 0.85,
				}),
				number: {
					r: 0.03,
					g: 0.03,
					b: 0.04,
				},
			}
		}
	}

boot : Parts.Rgb
boot = {
	r: 0.03,
	g: 0.03,
	b: 0.03,
}

Dressed : { kit : Kit, skin : Parts.Rgb }

## The body in `pose`, in the player's own frame.
body_pieces : Dressed, Rig.Pose -> List(Parts.Part)
body_pieces = |dressed, pose| {
	kit = dressed.kit
	# The torso's pieces are the average man's, stretched up to his neck.
	up = torso_height(pose)
	shirt = |pos, size| Parts.at({ shape: Sphere, tint: kit.shirt }, { pos: { ..pos, y: pos.y * up }, size: { ..size, y: size.y * up } })
	hips = Parts.placed(
		[
			Parts.at(
				{ shape: Sphere, tint: kit.shorts },
				{
					pos: Vec3.zero,
					size: {
						x: 0.33,
						y: 0.24,
						z: 0.23,
					},
				},
			),
		],
		{ root: pose.pelvis, turn: Rig.hips_turn(pose) },
	)
	torso = [
		shirt(
			{
				x: 0.0,
				y: 0.17,
				z: 0.0,
			},
			{
				x: 0.3,
				y: 0.24,
				z: 0.2,
			},
		),
		shirt(
			{
				x: 0.0,
				y: 0.37,
				z: 0.005,
			},
			{
				x: 0.4,
				y: 0.32,
				z: 0.25,
			},
		),
		shirt(
			{
				x: 0.0,
				y: 0.48,
				z: -0.01,
			},
			{
				x: 0.45,
				y: 0.13,
				z: 0.21,
			},
		),
		Parts.at(
			{ shape: Cylinder, tint: dressed.skin },
			{
				pos: {
					x: 0.0,
					y: 0.575 * up,
					z: 0.0,
				},
				size: {
					x: 0.09,
					y: 0.1 * up,
					z: 0.09,
				},
			},
		),
	]
	head = [
		Parts.at(
			{ shape: Sphere, tint: dressed.skin },
			{
				pos: pose.body.head_middle,
				size: {
					x: 0.2,
					y: 0.245,
					z: 0.225,
				},
			},
		),
	]
	limb_pieces = |side| List.concat(
		arm_pieces(dressed, { pose, side }),
		leg_pieces(dressed, { pose, side }),
	)
	limbs = [1.0, -1.0].map(limb_pieces).join()
	List.join([
		hips,
		Parts.placed(torso, { root: pose.pelvis, turn: Rig.torso_turn(pose) }),
		Parts.placed(head, { root: Rig.neck(pose), turn: Rig.head_turn(pose) }),
		limbs,
	])
}

## How far up the torso's pieces are stretched: his neck's height over the
## average man's.
torso_height : Rig.Pose -> F32
torso_height = |pose| pose.body.neck / Body.average.neck

## His hair, as Looks says: a crop, a cap over the top and back of his head;
## an afro, rounder and higher; or the scorer's crop with a beard round the
## jaw and chin.
hair_pieces : Looks.Hair, Rig.Pose -> List(Parts.Part)
hair_pieces = |hair, pose|
	match hair {
		Hair(h) => {
			look = { shape: Sphere, tint: Looks.hair_of(h.colour) }
			on_head = |off, size| Parts.at(look, { pos: Vec3.add(pose.body.head_middle, off), size })
			crop = on_head(
				{
					x: 0.0,
					y: 0.06,
					z: -0.018,
				},
				{
					x: 0.218,
					y: 0.17,
					z: 0.238,
				},
			)
			pieces = match h.style {
				Crop => [crop]
				Afro => [
					on_head(
						{
							x: 0.0,
							y: 0.075,
							z: -0.022,
						},
						{
							x: 0.265,
							y: 0.215,
							z: 0.275,
						},
					),
				]
				CropAndBeard => [
					crop,
					on_head(
						{
							x: 0.0,
							y: -0.072,
							z: 0.038,
						},
						{
							x: 0.172,
							y: 0.14,
							z: 0.17,
						},
					),
				]
			}
			Parts.placed(pieces, { root: Rig.neck(pose), turn: Rig.head_turn(pose) })
		}
		Bald => []
	}

## His shirt number on its back, readable from behind: each digit drawn as
## the bars of a seven-segment figure, 16 cm tall, lying on the shirt's curve
## at the chest (the chest piece's ellipsoid), in the kit's number colour.
number_pieces : U64, { kit : Kit, pose : Rig.Pose } -> List(Parts.Part)
number_pieces = |number, on| {
	up = torso_height(on.pose)
	digits = if (number >= 10) [number // 10 % 10, number % 10] else [number]
	# Seen from behind, the player's +x is on the viewer's left: the first
	# digit at +x, each figure's right bars at -x.
	middles = if (digits.len() == 2) [0.058, -0.058] else [0.0]
	high = 0.16
	wide = 0.085
	bar = 0.022
	centre_y = 0.37 * up
	# A point on the shirt's back at (x, y), 4 mm out from the cloth.
	on_back = |x, y| {
		across = x / 0.2
		upward = (y - 0.37 * up) / (0.16 * up)
		inside = (1.0 - across * across - upward * upward).max(0.0)
		{ x, y, z: 0.005 - 0.125 * inside.sqrt() - 0.004 }
	}
	figure = |digit, middle|
		segments_of(digit).map(
			|(u0, v0, u1, v1)| Parts.rod(
				{ shape: Cube, width: bar, tint: on.kit.number },
				{
					from: on_back(middle - u0 * wide, centre_y + v0 * high),
					to: on_back(middle - u1 * wide, centre_y + v1 * high),
				},
			),
		)
	pieces = digits.map_with_index(|d, i| figure(d, middles.get(i) ?? 0.0)).join()
	Parts.placed(pieces, { root: on.pose.pelvis, turn: Rig.torso_turn(on.pose) })
}

## A digit's bars in a seven-segment figure one unit tall and wide, centred
## at (0, 0): each bar's ends as (u, v), u to the figure's right, v up.
segments_of : U64 -> List((F32, F32, F32, F32))
segments_of = |digit| {
	top = (-0.5, 0.5, 0.5, 0.5)
	middle = (-0.5, 0.0, 0.5, 0.0)
	bottom = (-0.5, -0.5, 0.5, -0.5)
	upper_right = (0.5, 0.5, 0.5, 0.0)
	lower_right = (0.5, 0.0, 0.5, -0.5)
	upper_left = (-0.5, 0.5, -0.5, 0.0)
	lower_left = (-0.5, 0.0, -0.5, -0.5)
	match digit {
		0 => [top, upper_right, lower_right, bottom, lower_left, upper_left]
		1 => [upper_right, lower_right]
		2 => [top, upper_right, middle, lower_left, bottom]
		3 => [top, upper_right, middle, lower_right, bottom]
		4 => [upper_left, middle, upper_right, lower_right]
		5 => [top, upper_left, middle, lower_right, bottom]
		6 => [top, upper_left, middle, lower_left, lower_right, bottom]
		7 => [top, upper_right, lower_right]
		8 => [top, upper_right, lower_right, bottom, lower_left, upper_left, middle]
		_ => [top, upper_right, lower_right, bottom, upper_left, middle]
	}
}

## The outfield kits' numbers.
shirt_white : Parts.Rgb
shirt_white = {
	r: 0.92,
	g: 0.92,
	b: 0.9,
}

## An arm from the shoulder to the hand: a sleeve, the bare arm, the hand
## or the keeper's glove.
arm_pieces : Dressed, { pose : Rig.Pose, side : F32 } -> List(Parts.Part)
arm_pieces = |dressed, limb| {
	kit = dressed.kit
	skin = dressed.skin
	from = Rig.shoulder(limb.pose, limb.side)
	bent = Rig.limb_bend(
		{ from, to: Rig.hand(limb.pose, limb.side) },
		{
			bone: limb.pose.body.arm_bone,
			pole: {
				x: 0.5 * limb.side,
				y: -0.3,
				z: -1.0,
			},
		},
	)
	elbow = bent.joint
	wrist = bent.end
	sleeve = Vec3.lerp(from, elbow, 0.5)
	toward = Vec3.normalize(Vec3.sub(wrist, elbow))
	hand = match kit.gloves {
		Gloves(glove) => {
			tint: glove,
			size: {
				x: 0.1,
				y: 0.13,
				z: 0.06,
			},
		}
		Bare => {
			tint: skin,
			size: {
				x: 0.06,
				y: 0.1,
				z: 0.04,
			},
		}
	}
	[
		Parts.at(
			{ shape: Sphere, tint: kit.shirt },
			{
				pos: from,
				size: {
					x: 0.12,
					y: 0.12,
					z: 0.12,
				},
			},
		),
		Parts.rod(
			{
				shape: Cylinder,
				width: 0.105 * limb.pose.body.girth,
				tint: kit.shirt,
			},
			{ from, to: sleeve },
		),
		Parts.rod(
			{
				shape: Cylinder,
				width: 0.075 * limb.pose.body.girth,
				tint: skin,
			},
			{ from: sleeve, to: elbow },
		),
		Parts.rod(
			{
				shape: Cylinder,
				width: 0.065 * limb.pose.body.girth,
				tint: skin,
			},
			{ from: elbow, to: wrist },
		),
		{
			..Parts.at(
				{ shape: Cube, tint: hand.tint },
				{ pos: Vec3.add(wrist, Vec3.scale(toward, 0.05)), size: hand.size },
			),
			rot: Quat.between(
				{
					x: 0.0,
					y: 1.0,
					z: 0.0,
				},
				toward,
			),
		},
	]
}

## A leg from the hip to the foot: the shorts, the thigh and the shin, the
## sock and the boot.
leg_pieces : Dressed, { pose : Rig.Pose, side : F32 } -> List(Parts.Part)
leg_pieces = |dressed, limb| {
	kit = dressed.kit
	skin = dressed.skin
	from = Rig.hip(limb.pose, limb.side)
	foot = if (limb.side > 0.0) limb.pose.feet.left else limb.pose.feet.right
	bent = Rig.limb_bend(
		{ from, to: foot },
		{
			bone: limb.pose.body.leg_bone,
			pole: {
				x: 0.1 * limb.side,
				y: 0.0,
				z: 1.0,
			},
		},
	)
	knee = bent.joint
	ankle = bent.end
	hem = Vec3.lerp(from, knee, 0.4)
	sock = Vec3.lerp(knee, ankle, 0.2)
	shin = Vec3.normalize(Vec3.sub(ankle, knee))
	ahead = {
		x: 0.0,
		y: 0.0,
		z: 1.0,
	}
	toe = Vec3.normalize(Vec3.sub(ahead, Vec3.scale(shin, Vec3.dot(shin, ahead))))
	boot_at = Vec3.add(ankle, Vec3.add(Vec3.scale(toe, 0.06), Vec3.scale(shin, 0.03)))
	[
		Parts.rod(
			{
				shape: Cylinder,
				width: 0.17 * limb.pose.body.girth,
				tint: kit.shorts,
			},
			{ from, to: hem },
		),
		Parts.rod(
			{
				shape: Cylinder,
				width: 0.125 * limb.pose.body.girth,
				tint: skin,
			},
			{ from: hem, to: knee },
		),
		Parts.rod(
			{
				shape: Cylinder,
				width: 0.095 * limb.pose.body.girth,
				tint: skin,
			},
			{ from: knee, to: sock },
		),
		Parts.rod(
			{
				shape: Cylinder,
				width: 0.095 * limb.pose.body.girth,
				tint: kit.socks,
			},
			{ from: sock, to: ankle },
		),
		{ ..Parts.at(
			{ shape: Sphere, tint: boot },
			{
				pos: boot_at,
				size: {
					x: 0.1,
					y: 0.09,
					z: 0.27,
				},
			},
		), rot: Quat.between(ahead, toe) },
	]
}

## A player's pieces standing at the start.
pieces_of : Who -> List(Parts.Part)
pieces_of = |who| {
	p = Play.player(who)
	posed = Pose.pose_at(
		p,
		{
			t: Beats.start.players,
			story: Beats.start.story,
			ball: Unseen,
		},
	)
	PlayerArt.player_pieces(p, posed)
}

# A player's body is 26 pieces; the scorer's hair and beard 2 more and his
# No. 9's six bars, 34; the taker's No. 7 three bars; the post man's No. 2
# five; the keeper's crop and his No. 1's two bars.
expect pieces_of(Who.Scorer).len() == 34
expect pieces_of(Who.Taker).len() == 29
expect pieces_of(Who.PostMan).len() == 31
expect pieces_of(Who.Keeper).len() == 29
# Two digits: the decoy's No. 11 is four bars.
expect pieces_of(Who.Decoy).len() == 30

# Each digit's figure is its seven-segment bars.
expect [0, 1, 2, 3, 4, 5, 6, 7, 8, 9].map(|d| segments_of(d).len()) == [6, 2, 5, 5, 4, 5, 6, 3, 7, 6]
