## A player's body: the measures and lengths his skeleton is built from, in
## metres. Every player carries one (Play.Player.body); the rig's joints
## (Rig), the run and the story's moves (Gait, Pose, Actions, Moves) and
## the drawn body (PlayerArt) all read from it, so a taller or shorter man
## is one record: `of_height` makes the JavaScript scene's one man,
## `average`, as tall as Looks says each man is.
import Who
import linalg.Vec3

Body := [].{

	## The body's measures. `pelvis` is the pelvis's height standing; `neck`
	## the neck's top above the pelvis, up the torso; `head_middle` the
	## head's middle from the neck's top, in the head's frame; `shoulder`
	## and `hip` the joints' places from the torso and the pelvis; the two
	## bones of each limb; `ankle` the ankle's height standing; `eyes` how far
	## above the pelvis he sees from; `chest` and `back` the heights off the
	## grass where another man shoves and grabs him; `jumping_head` the head's
	## height at the top of a header's jump; and `girth`, the scale the drawn
	## limbs' widths are taken at.
	Measures : {
		pelvis : F32,
		neck : F32,
		head_middle : Vec3.Vec3,
		shoulder : { across : F32, up : F32 },
		hip : { across : F32, down : F32 },
		arm_bone : F32,
		leg_bone : F32,
		ankle : F32,
		eyes : F32,
		chest : F32,
		back : F32,
		jumping_head : F32,
		girth : F32,
	}

	## What a player's body can do on the move, the limits the simulation
	## holds him to (the awareness design's facts.md): his top speed, his
	## drive from standstill (falling to nothing at top speed), braking and
	## sideways acceleration in m/s², the radius he takes up, his reaction
	## time in seconds, and how fast he can turn his body and his head, in
	## radians a second (BEHAVIOR.md rule 3: no more than about 90 degrees in
	## a tenth of a second on the ground).
	Mobility : {
		top : F32,
		drive : F32,
		braking : F32,
		lateral : F32,
		radius : F32,
		reaction : F32,
		turn : F32,
		glance : F32,
	}

	## A player's mobility: elite match peaks put a centre-back at 8.1 m/s,
	## a wide man at 8.8 and the rest at about 8.5. Each man reacts in his
	## own time, 0.2 to 0.32 s, so no two start the same move in the same
	## instant (BEHAVIOR.md rule 9). A man turns half round in about a quarter
	## of a second, his head more quickly still.
	mobility_of : Who -> Mobility
	mobility_of = |who| {
		top = match who {
			Marker | DecoyMarker | ZonalA | ZonalB | PostMan => 8.1
			EdgeHome | EdgeAway => 8.8
			Keeper => 8.0
			Taker | Scorer | Decoy | FarRunner | Screener => 8.5
		}
		reaction = match who {
			Taker => 0.26
			Scorer => 0.2
			Decoy => 0.24
			FarRunner => 0.27
			Screener => 0.3
			EdgeHome => 0.32
			Marker => 0.23
			DecoyMarker => 0.25
			PostMan => 0.29
			ZonalA => 0.22
			ZonalB => 0.28
			EdgeAway => 0.31
			Keeper => 0.25
		}
		{
			top,
			drive: 7.5,
			braking: 5.0,
			lateral: 6.0,
			radius: 0.25,
			reaction,
			turn: 12.0,
			glance: 20.0,
		}
	}

	## A jump's time in the air: 0.66 s is a take-off of 3.2 m/s, 0.53 m up.
	jump_air : F32
	jump_air = 0.66

	## A keeper's dive, from his push off to full stretch, in seconds.
	dive_time : F32
	dive_time = 0.38

	## The average man made `height` times as tall (Looks' heights, 0.94 to
	## 1.06): every length up the body scales with it, the pelvis, the torso,
	## the limbs' bones, his eyes, where he is shoved and grabbed and how high
	## his head goes jumping; his breadth, his head and his ankles stay. A
	## jump's leap is the same for every man, so a taller man's head at the
	## top of it is higher by just his extra height, as `jumping_head` says.
	of_height : F32 -> Measures
	of_height = |height| {
		up = |length| length * height
		jumping_head = average.jumping_head + (height - 1.0) * standing_head
		{
			..average,
			pelvis: up(average.pelvis),
			neck: up(average.neck),
			shoulder: { across: average.shoulder.across, up: up(average.shoulder.up) },
			hip: { across: average.hip.across, down: up(average.hip.down) },
			arm_bone: up(average.arm_bone),
			leg_bone: up(average.leg_bone),
			eyes: up(average.eyes),
			chest: up(average.chest),
			back: up(average.back),
			jumping_head,
		}
	}

	## The JavaScript scene's man, at human proportions.
	average : Measures
	average = {
		pelvis: 0.9,
		neck: 0.6,
		head_middle: {
			x: 0.0,
			y: 0.12,
			z: 0.012,
		},
		shoulder: { across: 0.2, up: 0.47 },
		hip: { across: 0.095, down: 0.05 },
		arm_bone: 0.29,
		leg_bone: 0.465,
		ankle: 0.09,
		eyes: 0.75,
		chest: 1.15,
		back: 1.2,
		jumping_head: 2.45,
		girth: 1.0,
	}
}

## The average man's head's middle standing, off the grass: the part of his
## height that scales.
standing_head : F32
standing_head = Body.average.pelvis + Body.average.neck + Body.average.head_middle.y

# The average man made 1.0 times as tall is the average man.
expect Body.of_height(1.0) == Body.average
# A man 6% taller: his pelvis and bones 6% longer, his head about 10 cm
# higher, standing and at the top of his jump.
expect {
	tall = Body.of_height(1.06)
	near = |a, b| (a - b).abs() < 0.0001
	near(tall.pelvis, 0.954) and near(tall.leg_bone, 0.4929) and near(tall.jumping_head, 2.45 + 0.06 * 1.62)
}
