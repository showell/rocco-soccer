## How the players look, from the JavaScript scene's `human_*` and
## `player_draws`: shorts, a shirt over a waist and chest, a neck, a round
## head, arms and legs on the Rig's joints, in each side's kit. ROC wear the
## Roc logo's purple, CPP red, the keeper his own kit with gloves. The
## scorer alone has hair: red, with a beard round the jaw.
import Beats
import Pose
import Play
import Parts
import Rig
import Squads
import Who
import linalg.Quat
import linalg.Vec3

PlayerArt := [].{

	## A player's pieces at a moment, in the world.
	player_pieces : Play.Player, Pose.Posed -> List(Parts.Part)
	player_pieces = |p, posed| {
		pose = posed.pose
		skin = match p.look.skin {
			Skin(given) => given
			Picked => skin_for(p.index)
		}
		body = body_pieces({ kit: kit_for(p.side, p.kit), skin }, pose)
		with_hair = List.concat(body, hair_pieces(p.look.hair, pose))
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

	## ROC's purple, the Roc logo's (0x612BDE), and its light purple
	## (0x8257E5), their fans' second colour.
	roc_purple : Parts.Rgb
	roc_purple = Parts.from_hex(0x612BDE)

	roc_light : Parts.Rgb
	roc_light = Parts.from_hex(0x8257E5)

	## CPP's red.
	cpp_red : Parts.Rgb
	cpp_red = {
		r: 0.55,
		g: 0.03,
		b: 0.03,
	}
}

Kit : {
	shirt : Parts.Rgb,
	shorts : Parts.Rgb,
	socks : Parts.Rgb,
	gloves : [Bare, Gloves(Parts.Rgb)],
}

## A side's kit, or its keeper's.
kit_for : [Roc, Cpp], [Outfield, Goalkeeper] -> Kit
kit_for = |side, kit|
	match (side, kit) {
		(Roc, Outfield) => {
			shirt: PlayerArt.roc_purple,
			shorts: {
				r: 0.8,
				g: 0.8,
				b: 0.78,
			},
			socks: PlayerArt.roc_purple,
			gloves: Bare,
		}
		(Cpp, Outfield) => {
			shirt: PlayerArt.cpp_red,
			shorts: {
				r: 0.03,
				g: 0.03,
				b: 0.04,
			},
			socks: PlayerArt.cpp_red,
			gloves: Bare,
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
			}
		}
	}

skins : List(Parts.Rgb)
skins = [
	{
		r: 0.62,
		g: 0.42,
		b: 0.3,
	},
	{
		r: 0.4,
		g: 0.25,
		b: 0.15,
	},
	{
		r: 0.22,
		g: 0.13,
		b: 0.08,
	},
	{
		r: 0.7,
		g: 0.5,
		b: 0.38,
	},
	{
		r: 0.5,
		g: 0.33,
		b: 0.21,
	},
]

## A player's skin, picked by his place in the list, as the same each loop.
skin_for : U64 -> Parts.Rgb
skin_for = |index|
	match skins.get((index * 7 + 3) % skins.len()) {
		Ok(skin) => skin
		Err(_) => crash "PlayerArt.skin_for: a place past the skins"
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
	shirt = |pos, size| Parts.at({ shape: Sphere, tint: kit.shirt }, { pos, size })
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
					y: 0.575,
					z: 0.0,
				},
				size: {
					x: 0.09,
					y: 0.1,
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

## The scorer's hair: a cap over the top and back of his head, and a beard
## round the jaw and chin.
hair_pieces : [Bald, Hair(Squads.Rgb)], Rig.Pose -> List(Parts.Part)
hair_pieces = |hair, pose|
	match hair {
		Hair(colour) => {
			look = { shape: Sphere, tint: colour }
			cap = Parts.at(
				look,
				{
					pos: Vec3.add(
						pose.body.head_middle,
						{
							x: 0.0,
							y: 0.06,
							z: -0.018,
						},
					),
					size: {
						x: 0.218,
						y: 0.17,
						z: 0.238,
					},
				},
			)
			beard = Parts.at(
				look,
				{
					pos: Vec3.add(
						pose.body.head_middle,
						{
							x: 0.0,
							y: -0.072,
							z: 0.038,
						},
					),
					size: {
						x: 0.172,
						y: 0.14,
						z: 0.17,
					},
				},
			)
			Parts.placed([cap, beard], { root: Rig.neck(pose), turn: Rig.head_turn(pose) })
		}
		Bald => []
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

# A player is 26 pieces, and the scorer 28 with his hair.
expect {
	scorer = Play.player(Who.Scorer)
	posed = Pose.pose_at(
		scorer,
		{
			t: Beats.start.players,
			story: Beats.start.story,
			ball: Unseen,
		},
	)
	PlayerArt.player_pieces(scorer, posed).len() == 28
}
