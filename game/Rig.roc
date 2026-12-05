## The players' skeleton at human proportions: the pose a player is in, and
## where his joints are in his own frame (+z his front), from the JavaScript
## scene's `human_*` functions. The pose is worked out in Pose and Moves;
## PlayerArt hangs the body on these joints.
import linalg.Quat
import linalg.Vec3

Rig := [].{

	## A pose in the player's frame. `pelvis` is the pelvis's place; the torso
	## leans forward by `stoop`, sideways by `roll` and twists by `twist`; the
	## whole body turns by `tilt` about the pelvis (the keeper's dive); the
	## head turns by `yaw` and tips by `pitch`. `feet` and `hands` are in the
	## player's frame and the torso's; a hand's `reach` pulls it toward a
	## place by its weight. `looks` is how much his eyes follow the ball.
	Pose : {
		pelvis : Vec3.Vec3,
		stoop : F32,
		roll : F32,
		twist : F32,
		tilt : F32,
		head : { yaw : F32, pitch : F32 },
		feet : Pair,
		hands : Pair,
		reach : { left : Reach, right : Reach },
		looks : F32,
	}

	## The left and the right of something, a foot or a hand.
	Pair : { left : Vec3.Vec3, right : Vec3.Vec3 }

	## A hand pulled toward `at` by `weight`, or left where the pose holds it.
	Reach : [Holds, Reaches({ at : Vec3.Vec3, weight : F32 })]

	## Both sides made by `f`, given 1 for the left and -1 for the right.
	both : (F32 -> Vec3.Vec3) -> Pair
	both = |f| { left: f(1.0), right: f(-1.0) }

	## Each side `w` of the way from `a` to `b`.
	blend : Pair, { to : Pair, by : F32 } -> Pair
	blend = |a, b| {
		left: Vec3.lerp(a.left, b.to.left, b.by),
		right: Vec3.lerp(a.right, b.to.right, b.by),
	}

	## The torso's turn: the roll, the stoop and the twist.
	torso_turn : Pose -> Quat.Quat
	torso_turn = |pose| Quat.mul(
		Quat.mul(Quat.from_axis_angle(z_axis, pose.roll), Quat.from_axis_angle(x_axis, pose.stoop)),
		Quat.from_yaw(pose.twist),
	)

	## The hips' turn: the roll, and a little of the twist the other way.
	hips_turn : Pose -> Quat.Quat
	hips_turn = |pose| Quat.mul(
		Quat.from_axis_angle(z_axis, pose.roll),
		Quat.from_yaw(-0.4 * pose.twist),
	)

	## The head's turn: the torso's, then the head's own yaw and pitch.
	head_turn : Pose -> Quat.Quat
	head_turn = |pose| {
		look = Quat.mul(
			Quat.from_yaw(pose.head.yaw - pose.twist),
			Quat.from_axis_angle(x_axis, pose.head.pitch),
		)
		Quat.mul(Rig.torso_turn(pose), look)
	}

	## A place on the torso, given from the pelvis in the torso's frame.
	on_torso : Pose, Vec3.Vec3 -> Vec3.Vec3
	on_torso = |pose, local| Vec3.add(pose.pelvis, Quat.rotate(local, Rig.torso_turn(pose)))

	## The top of the neck.
	neck : Pose -> Vec3.Vec3
	neck = |pose| Rig.on_torso(
		pose,
		{
			x: 0.0,
			y: 0.6,
			z: 0.0,
		},
	)

	## The head's middle above the neck, in the head's frame.
	head_middle : Vec3.Vec3
	head_middle = {
		x: 0.0,
		y: 0.12,
		z: 0.012,
	}

	## The head's middle.
	head_mid : Pose -> Vec3.Vec3
	head_mid = |pose| Vec3.add(Rig.neck(pose), Quat.rotate(Rig.head_middle, Rig.head_turn(pose)))

	## A hand: where the pose holds it on the torso, pulled toward its reach.
	hand : Pose, F32 -> Vec3.Vec3
	hand = |pose, side| {
		held = Rig.on_torso(pose, if (side > 0.0) pose.hands.left else pose.hands.right)
		match (if (side > 0.0) pose.reach.left else pose.reach.right) {
			Reaches(r) => Vec3.lerp(held, r.at, r.weight)
			Holds => held
		}
	}

	## A shoulder, `side` 1 for the left.
	shoulder : Pose, F32 -> Vec3.Vec3
	shoulder = |pose, side| Rig.on_torso(
		pose,
		{
			x: 0.2 * side,
			y: 0.47,
			z: 0.0,
		},
	)

	## A hip joint, `side` 1 for the left.
	hip : Pose, F32 -> Vec3.Vec3
	hip = |pose, side| Vec3.add(
		pose.pelvis,
		Quat.rotate(
			{
				x: 0.095 * side,
				y: -0.05,
				z: 0.0,
			},
			Rig.hips_turn(pose),
		),
	)

	## A place moved by the pose's whole-body tilt about the pelvis.
	tilted : Pose, Vec3.Vec3 -> Vec3.Vec3
	tilted = |pose, local|
		if pose.tilt == 0.0 {
			local
		} else {
			Vec3.add(
				pose.pelvis,
				Quat.rotate(Vec3.sub(local, pose.pelvis), Quat.from_axis_angle(z_axis, pose.tilt)),
			)
		}

	## A two-bone limb from `ends.from` toward `ends.to`, each bone `bone`
	## long: its joint, bent toward `pole`, and its end.
	limb_bend : { from : Vec3.Vec3, to : Vec3.Vec3 },
	{ bone : F32, pole : Vec3.Vec3 } -> {
		joint : Vec3.Vec3,
		end : Vec3.Vec3,
	}
	limb_bend = |ends, limb| {
		span = Vec3.sub(ends.to, ends.from)
		reach = Vec3.length(span).min(1.98 * limb.bone)
		along = Vec3.normalize(span)
		pole_along = Vec3.scale(along, Vec3.dot(limb.pole, along))
		out = Vec3.normalize(Vec3.sub(limb.pole, pole_along))
		rise = (limb.bone * limb.bone - 0.25 * reach * reach).max(0.0).sqrt()
		middle = Vec3.add(ends.from, Vec3.scale(along, 0.5 * reach))
		{
			joint: Vec3.add(middle, Vec3.scale(out, rise)),
			end: Vec3.add(ends.from, Vec3.scale(along, reach)),
		}
	}

	## The upper arm's and the forearm's length, and the thigh's and the shin's.
	arm_bone : F32
	arm_bone = 0.29

	leg_bone : F32
	leg_bone = 0.465
}

x_axis : Vec3.Vec3
x_axis = {
	x: 1.0,
	y: 0.0,
	z: 0.0,
}

z_axis : Vec3.Vec3
z_axis = {
	x: 0.0,
	y: 0.0,
	z: 1.0,
}
