## The layers of a player's pose that come from the others and from the
## goal, from the JavaScript scene's `player_pose`: a shirt pulled, the
## shoves given and taken, the celebration and the defenders' dismay, the
## disbelief beat, and the eyes on the ball. Pose lays the run and the
## story's actions under them.
import Beats
import Ease
import Mind
import Path
import Play
import PlayersTime
import Rig
import Runs
import Story
import Who
import StoryTime
import linalg.Quat
import linalg.Vec3

Moves := [].{

	## Where a player is, which way he faces (`turn`, and `unturn` to undo
	## it), how fast he goes, his travel and his pull (velocity and
	## acceleration) in his own frame, and his stride clock's phase. `look`
	## is his eyes' yaw off his body's facing (Mind.Mover).
	State : {
		root : Vec3.Vec3,
		facing : Vec3.Vec3,
		look : F32,
		turn : Quat.Quat,
		unturn : Quat.Quat,
		speed : F32,
		travel : Vec3.Vec3,
		pull : Vec3.Vec3,
		phase : F32,
	}

	## The moment a pose is asked for: the players' clock `t`, the story's
	## clock, and the ball if his eyes are to follow it.
	Seen : {
		t : PlayersTime,
		story : StoryTime,
		ball : [Unseen, Seen(Vec3.Vec3)],
	}

	## Where a dejected man's hands rest: on his hips, in the torso's frame.
	on_hips : Rig.Pair
	on_hips = Rig.both(|side| { x: side * 0.21, y: 0.04, z: 0.03 })

	## How strongly a marker's hand is on his man's shirt at `t`: through
	## his grab, while the man is within his reach (BEHAVIOR.md rule 6: never
	## a hand at air).
	grab_weight : Play.Player, PlayersTime -> F32
	grab_weight = |p, t|
		match p.role {
			Defender(Marks({ who, grabs: Grabs(g), .. })) => {
				gw = Ease.window(t.since(g.from), { from: 0.0, to: g.to.since(g.from), fade_in: 0.25, fade_out: 0.25 })
				gw * within_reach(Runs.place_at(p, t), Runs.place_at(Play.player(who), t))
			}
			_ => 0.0
		}

	## How strongly a pusher's hands are on the man he shoves at `t`: through
	## the shove, while the man is within his reach.
	shove_weight : Play.Push, PlayersTime -> F32
	shove_weight = |push, t| {
		pw = Ease.window(t.since(push.at), { from: -0.15, to: 0.2, fade_in: 0.12, fade_out: 0.25 })
		pw * within_reach(Runs.place_at(Play.player(push.from), t), Runs.place_at(Play.player(push.to), t))
	}

	## A player at a moment, with his state: what each layer reads.
	At : {
		p : Play.Player,
		t : PlayersTime,
		story : StoryTime,
		state : State,
		ball : [Unseen, Seen(Vec3.Vec3)],
	}

	## A world place in a player's own frame.
	in_frame : State, Vec3.Vec3 -> Vec3.Vec3
	in_frame = |state, world| Quat.rotate(Vec3.sub(world, state.root), state.unturn)

	## The pose with every layer of this module laid over it, in order.
	moved : Rig.Pose, At -> Rig.Pose
	moved = |pose, at| {
		touched = pose |> grabbing(at) |> shoving(at)
		touched |> celebrating(at) |> dismayed(at) |> disbelieving(at) |> watching(at)
	}
}

## How much of a hand reaches another man, by the gap between them: all of
## it within a hand's easy reach, none at Mind.touch_reach or beyond.
within_reach : Vec3.Vec3, Vec3.Vec3 -> F32
within_reach = |a, b| {
	gap = Vec3.length(Vec3.sub({ ..a, y: 0.0 }, { ..b, y: 0.0 }))
	Ease.smoothstep(Ease.clamp01((Mind.touch_reach - gap) / 0.3))
}

expect within_reach(Vec3.zero, { x: 1.31, y: 0.0, z: 0.0 }) == 0.0
expect within_reach(Vec3.zero, { x: 1.25, y: 0.0, z: 0.0 }) > 0.0
expect within_reach(Vec3.zero, { x: 0.99, y: 0.5, z: 0.0 }) > 0.99

## Every sample of a span of the players' clock, a twentieth of a second
## apart.
samples : PlayersTime, PlayersTime -> List(PlayersTime)
samples = |from, to| List.repeat({}, (to.since(from) * 20.0).max(0.0).to_u64_wrap() + 1).map_with_index(|_, i| from.plus(i.to_f32() / 20.0))

## The gap between two players at `t`.
gap_at : Who, Who, PlayersTime -> F32
gap_at = |a, b, t| Vec3.length(Vec3.sub({ ..Runs.place_at(Play.player(a), t), y: 0.0 }, { ..Runs.place_at(Play.player(b), t), y: 0.0 }))

# BEHAVIOR.md rule 6: no reaching arm without a man within reach. Every
# shirt pull and every shove has its hand on only while the other man is
# nearer than Mind.touch_reach.
expect Play.cast.players.all(
	|p|
		match p.role {
			Defender(Marks({ who, grabs: Grabs(g), .. })) => samples(g.from, g.to).all(|t| Moves.grab_weight(p, t) == 0.0 or gap_at(p.who, who, t) < Mind.touch_reach)
			_ => Bool.True
		},
)
expect Play.cast.pushes.all(|e| samples(e.at.plus(-0.15), e.at.plus(0.45)).all(|t| Moves.shove_weight(e, t) == 0.0 or gap_at(e.from, e.to, t) < Mind.touch_reach))

z_axis : Vec3.Vec3
z_axis = {
	x: 0.0,
	y: 0.0,
	z: 1.0,
}

## A shirt pulled: one hand on the other man's back, leaning on him.
grabbing : Rig.Pose, Moves.At -> Rig.Pose
grabbing = |pose, at|
	match at.p.role {
		Defender(Marks({ who, grabs: Grabs(_), .. })) => {
			grabbed = Play.player(who)
			gw = Moves.grab_weight(at.p, at.t)
			held = Moves.in_frame(
				at.state,
				Vec3.add(
					Runs.place_at(grabbed, at.t),
					{
						x: 0.0,
						y: grabbed.body.back,
						z: 0.0,
					},
				),
			)
			lean = Path.flat_dir(held, z_axis)
			hand = Reaches({ at: Vec3.sub(held, Vec3.scale(lean, 0.14)), weight: gw })
			{
				..pose,
				reach: { ..pose.reach, right: hand },
				stoop: pose.stoop + 0.08 * gw * lean.z,
				roll: pose.roll - 0.12 * gw * lean.x,
			}
		}
		_ => pose
	}

## The shoves: the pusher leans in, both hands on; the pushed one rocks
## away on a torso spring, arms out for balance.
shoving : Rig.Pose, Moves.At -> Rig.Pose
shoving = |pose, at|
	Play.cast.pushes.fold(
		pose,
		|so_far, e| {
			since = at.t.since(e.at)
			if since < -0.3 or since > 1.4 {
				so_far
			} else if e.from == at.p.who {
				pushing(so_far, { at, push: e, since })
			} else if e.to == at.p.who and since > 0.0 {
				pushed(so_far, { at, push: e, since })
			} else {
				so_far
			}
		},
	)

## The pusher's lean, both hands on the other man's chest.
pushing : Rig.Pose,
{
	at : Moves.At,
	push : Play.Push,
	since : F32,
} -> Rig.Pose
pushing = |pose, shove| {
	at = shove.at
	pw = Moves.shove_weight(shove.push, at.t)
	pushed_man = Play.player(shove.push.to)
	chest = Moves.in_frame(
		at.state,
		Vec3.add(
			Runs.place_at(pushed_man, at.t),
			{
				x: 0.0,
				y: pushed_man.body.chest,
				z: 0.0,
			},
		),
	)
	into = Path.flat_dir(chest, z_axis)
	reach = {
		left: Reaches({
			at: Vec3.add(
				chest,
				{
					x: 0.12,
					y: 0.0,
					z: 0.0,
				},
			),
			weight: pw,
		}),
		right: Reaches({
			at: Vec3.add(
				chest,
				{
					x: -0.12,
					y: 0.0,
					z: 0.0,
				},
			),
			weight: pw,
		}),
	}
	{
		..pose,
		stoop: pose.stoop + 0.2 * pw * into.z,
		roll: pose.roll - 0.22 * pw * into.x,
		reach,
	}
}

## The pushed man rocking away on a damped spring, his arms flung out.
pushed : Rig.Pose,
{
	at : Moves.At,
	push : Play.Push,
	since : F32,
} -> Rig.Pose
pushed = |pose, shove| {
	at = shove.at
	knock = Ease.exp(-4.0 * shove.since) * (9.0 * shove.since).sin()
	root = at.state.root
	pusher = Runs.place_at(Play.player(shove.push.from), at.t)
	off = Path.flat_dir(Moves.in_frame(at.state, Vec3.add(root, Vec3.sub(root, pusher))), z_axis)
	flail = 0.18 * knock.abs()
	hands = {
		left: Vec3.add(
			pose.hands.left,
			{
				x: flail,
				y: flail,
				z: 0.0,
			},
		),
		right: Vec3.add(
			pose.hands.right,
			{
				x: -flail,
				y: flail,
				z: 0.0,
			},
		),
	}
	{
		..pose,
		stoop: pose.stoop + 0.28 * knock * off.z,
		roll: pose.roll - 0.28 * knock * off.x,
		hands,
	}
}

## After the goal: the scorer's aeroplane, arms out and banking, and his
## team's fists up.
celebrating : Rig.Pose, Moves.At -> Rig.Pose
celebrating = |pose, at| {
	since_celebrate = at.t.since(Beats.celebrate.players)
	after = Ease.smoothstep(since_celebrate / 0.4)
	if at.p.side != Roc or after <= 0.0 {
		pose
	} else {
		match at.p.role {
			Attacker(HeadsTheBall) => {
				wings = Rig.both(
					|side| {
						x: side * 0.8,
						y: 0.42,
						z: -0.05,
					},
				)
				bank = 0.22 * after * (1.4 * since_celebrate).sin()
				{
					..pose,
					hands: Rig.blend(pose.hands, { to: wings, by: after }),
					roll: pose.roll + bank,
					head: { yaw: 0.0, pitch: -0.25 * after },
					looks: 1.0 - after,
				}
			}
			_ => {
				up = Ease.window(
					since_celebrate,
					{
						from: 0.0,
						to: 3.0,
						fade_in: 0.3,
						fade_out: 0.6,
					},
				)
				pumping = |side| {
					x: side * 0.2,
					y: 0.95 + 0.08 * (9.0 * at.t.to_seconds() + at.p.index.to_f32() + side).sin(),
					z: 0.12,
				}
				{ ..pose, hands: Rig.blend(pose.hands, { to: Rig.both(pumping), by: up }) }
			}
		}
	}
}

## The defence after the goal, from the disbelief beat on (the story's
## clock, which runs through the beat): hands on hips and heads down. The
## man who goes to console the keeper (Mind) reaches down to him once he is
## beside him.
dismayed : Rig.Pose, Moves.At -> Rig.Pose
dismayed = |pose, at| {
	sad = Ease.smoothstep((at.story.since(Beats.goal.story) - Story.disbelief.freeze) / 0.3)
	if at.p.side != Cpp or sad <= 0.0 {
		pose
	} else {
		dejected = {
			..pose,
			hands: Rig.blend(pose.hands, { to: Moves.on_hips, by: sad }),
			stoop: pose.stoop + 0.08 * sad,
			looks: pose.looks * (1.0 - sad),
			head: { ..pose.head, pitch: pose.head.pitch + 0.45 * sad },
		}
		if at.p.who == Who.PostMan consoling(dejected, at) else dejected
	}
}

## The consoler's hand on the fallen keeper's shoulder, as he comes beside
## him, bending to him.
consoling : Rig.Pose, Moves.At -> Rig.Pose
consoling = |pose, at| {
	keeper = Runs.place_at(Play.player(Who.Keeper), at.t)
	gap = Vec3.length(Vec3.sub({ ..keeper, y: 0.0 }, { ..at.state.root, y: 0.0 }))
	near = Ease.smoothstep((1.4 - gap) / 0.5)
	if near <= 0.0 {
		pose
	} else {
		# His shoulder, low while he is down, at its height once he stands.
		rise = Mind.keeper_rise(Beats.written_at(at.t))
		high = 0.45 + ((Play.player(Who.Keeper)).body.chest + 0.15 - 0.45) * rise
		shoulder = Moves.in_frame(at.state, { ..keeper, y: high })
		{
			..pose,
			reach: { ..pose.reach, right: Reaches({ at: shoulder, weight: near }) },
			stoop: pose.stoop + 0.5 * near * (1.0 - rise),
		}
	}
}

## The disbelief beat, on the story's clock (the players' clock stands
## still through it): hands up for the scorer's side, the body frozen as
## it was; the others' hands go to their hips (Moves.dismayed).
disbelieving : Rig.Pose, Moves.At -> Rig.Pose
disbelieving = |pose, at| {
	stun = Ease.window(
		at.story.since(Beats.goal.story),
		{
			from: Story.disbelief.freeze,
			to: Beats.held_for + 0.6,
			fade_in: 0.15,
			fade_out: 0.5,
		},
	)
	if stun <= 0.0 {
		pose
	} else {
		raised = |side| {
			x: side * 0.34,
			y: 1.0,
			z: 0.1,
		}
		if at.p.side == Roc { ..pose, hands: Rig.blend(pose.hands, { to: Rig.both(raised), by: stun }) } else pose
	}
}

## The eyes where he looks (the simulation's `look`, Mind.bearing): the
## head turned on the torso up to Mind.head_most, the shoulders twisting
## for the rest; and tipped toward the ball.
watching : Rig.Pose, Moves.At -> Rig.Pose
watching = |pose, at| {
	look = at.state.look * pose.looks
	head_part = look.max(-Mind.head_most).min(Mind.head_most)
	pitch = match at.ball {
		Seen(ball) => {
			seen = Moves.in_frame(at.state, ball)
			from = {
				x: seen.x,
				y: seen.y - (pose.pelvis.y + pose.body.eyes),
				z: seen.z,
			}
			level = (from.x * from.x + from.z * from.z).sqrt()
			(-F32.atan2({ x: level, y: from.y }) - pose.stoop).max(-0.9).min(0.6)
		}
		Unseen => pose.head.pitch
	}
	twist = pose.twist + (look - head_part)
	head = {
		yaw: pose.head.yaw + (look - pose.head.yaw) * pose.looks,
		pitch: pose.head.pitch + (pitch - pose.head.pitch) * pose.looks,
	}
	{ ..pose, twist, head }
}