## The story's actions in a player's pose, from the JavaScript scene's
## `player_pose`: the taker's walk-up with the ball and his delivery, and
## the jumps, the scorer's timed so his forehead meets the ball at the top
## of his. Pose lays them over the run; Moves lays the contact and feeling
## over them.
import Beats
import Body
import Ease
import Moves
import Pitch
import Play
import Sim
import PlayersTime
import Rig
import linalg.Vec3

Actions := [].{

	## The walk-up: the ball in both hands, then a full bend, at the hips and
	## the knees, to place it on the grass, his hands with it all the way down
	## and on it while he settles it on its spot; then he lets go and stands.
	walking_up : Rig.Pose, Moves.At -> Rig.Pose
	walking_up = |pose, at|
		match (at.p.role, at.ball) {
			(Kicker(taker), Seen(ball)) => {
				since_places = at.t.since(taker.places)
				hold = Ease.window(
					since_places,
					{
						from: Beats.start.players.since(taker.places) - 1.0,
						to: placing.lets_go,
						fade_in: 0.1,
						fade_out: 0.15,
					},
				)
				on = Moves.in_frame(at.state, ball)
				down = Ease.window(
					since_places,
					{
						from: placing.bends,
						to: placing.stands,
						fade_in: placing.down,
						fade_out: 0.4,
					},
				)
				reach =
					if hold > 0.0 {
						{
							left: Reaches({
								at: Vec3.add(
									on,
									{
										x: 0.13,
										y: 0.0,
										z: -0.04,
									},
								),
								weight: hold,
							}),
							right: Reaches({
								at: Vec3.add(
									on,
									{
										x: -0.13,
										y: 0.0,
										z: -0.04,
									},
								),
								weight: hold,
							}),
						}
					} else {
						pose.reach
					}
				# The hips go back and down as the knees bend, so he stays over his feet.
				pelvis = { ..pose.pelvis, y: pose.pelvis.y - placing.squat * down, z: pose.pelvis.z - 0.12 * down }
				{ ..pose, pelvis, reach, stoop: pose.stoop + placing.lean * down }
			}
			_ => pose
		}

	## The taker's placing of the ball, in seconds from his `places` time:
	## he bends from `bends`, taking `down` to get there (the ball comes down
	## in his hands meanwhile, Ball.lowered), lets go at `lets_go` once it is
	## settled, and is up again by `stands`; `lean` is the torso's bend in
	## radians, `squat` how far the hips drop as the knees bend.
	placing : { bends : F32, down : F32, lets_go : F32, stands : F32, lean : F32, squat : F32 }
	placing = { bends: -0.5, down: 0.45, lets_go: 0.55, stands: 0.95, lean: 1.2, squat: 0.38 }

	## The delivery: a plant, a backswing, the strike, the follow-through.
	kicking : Rig.Pose, Moves.At -> Rig.Pose
	kicking = |pose, at|
		match at.p.role {
			Kicker(_) => {
				since_kick = at.t.since(Beats.kick.players)
				kw = Ease.window(
					since_kick,
					{
						from: -0.45,
						to: 0.4,
						fade_in: 0.12,
						fade_out: 0.25,
					},
				)
				u = (since_kick + 0.4) / 0.65
				planted = {
					left: {
						x: 0.22,
						y: at.p.body.ankle,
						z: 0.15,
					},
					right: kick_foot_at(u),
				}
				arms = {
					left: {
						x: 0.5,
						y: 0.32,
						z: 0.15,
					},
					right: {
						x: -0.32,
						y: 0.15,
						z: -0.2,
					},
				}
				{
					..pose,
					feet: Rig.blend(pose.feet, { to: planted, by: kw }),
					hands: Rig.blend(pose.hands, { to: arms, by: kw }),
					stoop: pose.stoop - 0.14 * kw,
					roll: pose.roll - 0.14 * kw,
				}
			}
			_ => pose
		}

	## A jump: a crouch, the take-off, the tuck, the landing. The scorer's is
	## timed so his head is at the top of it at the header, where he arches back
	## and snaps his head through the ball.
	jumping : Rig.Pose, Moves.At -> Rig.Pose
	jumping = |pose, at| {
		match Sim.jump_of(at.p.who) {
			Jumps(when) => {
				# The jump runs on the Written clock, the physics' time.
				air_time = Body.jump_air
				tj = Beats.written_at(at.t).since(when)
				crouch = Ease.window(
					tj,
					{
						from: -0.24,
						to: 0.0,
						fade_in: 0.16,
						fade_out: 0.08,
					},
				) + Ease.window(
					tj,
					{
						from: air_time,
						to: air_time + 0.25,
						fade_in: 0.05,
						fade_out: 0.2,
					},
				)
				is_aloft = tj > 0.0 and tj < air_time
				half_g = Pitch.gravity / 2.0
				air = if (is_aloft) half_g * air_time * tj - half_g * tj * tj else 0.0
				tuck = if (is_aloft) (F32.pi * tj / air_time).sin() else 0.0
				aloft = Ease.window(
					tj,
					{
						from: 0.0,
						to: air_time,
						fade_in: 0.05,
						fade_out: 0.05,
					},
				)
				near = Ease.window(
					tj,
					{
						from: -0.3,
						to: air_time + 0.15,
						fade_in: 0.12,
						fade_out: 0.2,
					},
				)
				landing = {
					left: {
						x: 0.14,
						y: at.p.body.ankle,
						z: 0.1,
					},
					right: {
						x: -0.14,
						y: at.p.body.ankle,
						z: -0.05,
					},
				}
				flying = {
					left: {
						x: 0.13,
						y: air + 0.12 + 0.2 * tuck,
						z: -0.04 - 0.14 * tuck,
					},
					right: {
						x: -0.13,
						y: air + 0.1 + 0.14 * tuck,
						z: 0.04 - 0.08 * tuck,
					},
				}
				jumped = {
					..pose,
					pelvis: { ..pose.pelvis, y: pose.pelvis.y - 0.17 * crouch + air },
					stoop: pose.stoop + 0.25 * crouch,
					feet: Rig.blend(
						Rig.blend(pose.feet, { to: landing, by: 0.8 * near }),
						{ to: flying, by: aloft },
					),
					hands: Rig.blend(
						pose.hands,
						{
							to: Rig.both(
								|side| {
									x: side * 0.4,
									y: 0.5,
									z: 0.2,
								},
							),
							by: near,
						},
					),
				}
				match at.p.role {
					Attacker(HeadsTheBall) => heading(jumped, { t: at.t, near })
					_ => jumped
				}
			}
			Stays => pose
		}
	}

}

## The kicking foot through the strike, `u` 0 to 1: keys of (u, x, y, z).
kick_keys : List((F32, F32, F32, F32))
kick_keys = [
	(0.0, -0.1, 0.09, -0.15),
	(0.35, -0.08, 0.45, -0.5),
	(0.615, -0.1, 0.12, 0.38),
	(0.9, -0.2, 0.62, 0.78),
	(1.0, -0.15, 0.3, 0.4),
]

## The kicking foot at `u`, eased between the keys.
kick_foot_at : F32 -> Vec3.Vec3
kick_foot_at = |u| {
	keys = kick_keys.map(|(k, x, y, z)| { k, p: { x, y, z } })
	first = keys.first() ?? { k: 0.0, p: Vec3.zero }
	final = keys.last() ?? first
	if u <= first.k {
		first.p
	} else {
		pairs = keys.map_with_index(|a, i| { a, b: keys.get(i + 1) ?? a }).drop_last(1)
		match pairs.keep_if(|pair| u <= pair.b.k).first() {
			Ok(pair) => Vec3.lerp(
				pair.a.p,
				pair.b.p,
				Ease.smoothstep((u - pair.a.k) / (pair.b.k - pair.a.k)),
			)
			Err(_) => final.p
		}
	}
}

## The scorer at the header: he arches back, then snaps his head through.
heading : Rig.Pose, { t : PlayersTime, near : F32 } -> Rig.Pose
heading = |pose, now| {
	since_header = now.t.since(Beats.header.players)
	arch = Ease.window(
		since_header,
		{
			from: -0.3,
			to: -0.03,
			fade_in: 0.2,
			fade_out: 0.05,
		},
	)
	snap = Ease.window(
		since_header,
		{
			from: -0.03,
			to: 0.15,
			fade_in: 0.05,
			fade_out: 0.25,
		},
	)
	{
		..pose,
		stoop: pose.stoop - 0.3 * arch + 0.38 * snap,
		head: { yaw: 0.0, pitch: -0.3 * arch + 0.3 * snap },
		looks: 1.0 - now.near,
	}
}
