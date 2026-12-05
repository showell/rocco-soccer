## A player's state (where he is, which way he faces, how fast he goes) and
## his pose, from the JavaScript scene's `player_state` and `player_pose`:
## the run first, then each thing the story makes him do, layer on layer.
## The story's actions (the walk-up, the kick, the jumps and the header)
## are in Actions; the layers of contact and feeling (the shirt pulls, the shoves, the
## celebration, the disbelief, the eyes on the ball) are in Moves.
import Actions
import Beats
import Body
import Ease
import Gait
import Mind
import Moves
import Path
import Play
import PlayersTime
import Rig
import Runs
import Sim
import Steer
import Story
import linalg.Quat
import linalg.Vec3

Pose := [].{

	## A player's pose at a moment: his state, and his pose in his own frame.
	pose_at : Play.Player, Moves.Seen -> Posed
	pose_at = |p, seen| {
		state = Pose.state_at(p, seen.t)
		at = {
			p,
			t: seen.t,
			story: seen.story,
			state,
			ball: seen.ball,
		}
		standing = running(at) |> keeping(at) |> diving(at)
		acting = standing |> Actions.walking_up(at) |> Actions.kicking(at) |> Actions.jumping(at)
		pose = Moves.moved(acting, at)
		{ state, pose }
	}

	## Where a player is at `t`, which way he faces and how fast he goes.
	state_at : Play.Player, PlayersTime -> Moves.State
	state_at = |p, t| {
		root = Runs.place_at(p, t)
		vel = Vec3.scale(
			Vec3.sub(Runs.place_at(p, t.plus(0.04)), Runs.place_at(p, t.plus(-0.04))),
			1.0 / 0.08,
		)
		ahead = Vec3.sub(Runs.place_at(p, t.plus(0.12)), root)
		behind = Vec3.sub(Runs.place_at(p, t.plus(-0.12)), root)
		acc = Vec3.scale(Vec3.add(ahead, behind), 1.0 / 0.0144)
		speed = Vec3.length(vel)
		# Which way he faces and looks is his own decision, made in the
		# simulation (Mind.bearing); the pose draws it.
		bearing = Sim.bearing_at(p.who, Beats.written_at(t))
		way = Steer.direction_of(bearing.facing)
		facing = {
			x: way.x,
			y: 0.0,
			z: way.z,
		}
		turn = Path.facing_turn(facing)
		unturn = Quat.conjugate(turn)
		{
			root,
			facing,
			look: bearing.look,
			turn,
			unturn,
			speed,
			travel: Quat.rotate(vel, unturn),
			pull: Quat.rotate(acc, unturn),
			phase: Gait.phase_at(p.index, t),
		}
	}

	## A player's state and his pose in his own frame.
	Posed : { state : Moves.State, pose : Rig.Pose }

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

## The run: the pelvis bobbing at each step, the stoop and roll from his
## pull, the shoulders twisting against the hips, the arms swinging
## opposite the legs, and the feet on the stride clock.
running : Moves.At -> Rig.Pose
running = |at| {
	st = at.state
	s = st.speed
	run = Ease.smoothstep(s / 1.2)
	fast = Ease.clamp01(s / 7.5)
	stance = 0.62 - 0.22 * fast
	swing = (2.0 * F32.pi * st.phase).cos()
	bob = (0.012 + 0.025 * fast) * run * (4.0 * F32.pi * (st.phase - stance / 2.0)).cos()
	stride = {
		phase: st.phase,
		stance,
		stride: Gait.stride_for(s),
		dir: Path.flat_dir(st.travel, z_axis),
		speed: s,
		ankle: at.p.body.ankle,
	}
	gait = { left: Gait.foot(1.0, stride), right: Gait.foot(-1.0, stride) }
	# The keeper stands with his feet wide.
	ankle = at.p.body.ankle
	idle =
		if (at.p.role == Goalie) {
			left: {
				x: 0.22,
				y: ankle,
				z: 0.02,
			},
			right: {
				x: -0.22,
				y: ankle,
				z: 0.02,
			},
		}
		else {
			left: {
				x: 0.15,
				y: ankle,
				z: 0.04,
			},
			right: {
				x: -0.15,
				y: ankle,
				z: -0.04,
			},
		}
	{
		body: at.p.body,
		pelvis: {
			x: 0.0,
			y: at.p.body.pelvis - 0.03 * run - bob,
			z: 0.0,
		},
		stoop: 0.05 + 0.16 * fast + (0.02 * st.pull.z).max(-0.1).min(0.12),
		roll: (-0.035 * st.pull.x).max(-0.3).min(0.3),
		twist: 0.2 * run * fast * swing,
		tilt: 0.0,
		head: { yaw: 0.0, pitch: 0.0 },
		feet: Rig.blend(idle, { to: gait, by: run }),
		hands: Rig.both(
			|side| {
				sw = if (side < 0.0) swing else -swing
				amp = run * (0.06 + 0.24 * fast)
				{
					x: side * (0.22 + 0.03 * run),
					y: 0.08 + 0.2 * run * fast + 0.08 * sw.max(0.0) * run,
					z: 0.06 + amp * sw,
				}
			},
		),
		reach: { left: Holds, right: Holds },
		looks: 1.0,
	}
}

## The keeper's ready crouch: lower, stooped, hands up and out.
keeping : Rig.Pose, Moves.At -> Rig.Pose
keeping = |pose, at|
	if at.p.role != Goalie or Beats.written_at(at.t) >= Play.dive_from {
		pose
	} else {
		{
			..pose,
			pelvis: { ..pose.pelvis, y: pose.pelvis.y - 0.08 },
			stoop: pose.stoop + 0.22,
			hands: Rig.both(
				|side| {
					x: side * 0.28,
					y: 0.25,
					z: 0.32,
				},
			),
		}
	}

## The keeper's dive: his whole body turning about the pelvis toward where
## the header goes, his arms at full stretch, his feet off the grass; then,
## down a moment, he gets to his knees and stands (Mind.keeper_rise).
diving : Rig.Pose, Moves.At -> Rig.Pose
diving = |pose, at|
	if at.p.role != Goalie {
		pose
	} else {
		# The dive runs on the Written clock, the physics' time.
		tau = Beats.written_at(at.t).since(Play.dive_from)
		up = Mind.keeper_rise(Beats.written_at(at.t))
		kneel = Ease.clamp01(2.0 * up)
		stand = Ease.clamp01(2.0 * up - 1.0)
		d = Ease.smootherstep(tau / Body.dive_time) * (1.0 - kneel)
		root = at.state.root
		toward = Moves.in_frame(
			at.state,
			Vec3.add(
				root,
				{
					x: if (Story.aim.x < root.x) -1.0 else 1.0,
					y: 0.0,
					z: 0.0,
				},
			),
		)
		sl = if (toward.x < 0.0) -1.0 else 1.0
		flight = Ease.clamp01(tau / (Body.dive_time + 0.1))
		rise = if (tau > 0.0) 0.45 * (F32.pi * flight).sin() else 0.0
		y = pose.pelvis.y + (0.26 - pose.pelvis.y) * d + rise
		stretched = Rig.both(
			|side| {
				x: sl * 0.1 + side * 0.12,
				y: 0.98,
				z: 0.12,
			},
		)
		trailing = Rig.both(
			|side| {
				x: side * 0.12,
				y: y - 0.86,
				z: 0.05,
			},
		)
		# On his knees: his shins on the grass behind him, the hips low.
		knees = kneel * (1.0 - stand)
		kneeling = Rig.both(|side| { x: side * 0.14, y: at.p.body.ankle, z: -0.5 })
		{
			..pose,
			tilt: -sl * 1.4 * d,
			pelvis: { x: 0.0, y: y + (0.55 - y) * knees, z: 0.0 },
			stoop: pose.stoop * (1.0 - d) + 0.25 * knees,
			hands: Rig.blend(pose.hands, { to: stretched, by: d }),
			feet: Rig.blend(Rig.blend(pose.feet, { to: trailing, by: d }), { to: kneeling, by: knees }),
		}
	}
