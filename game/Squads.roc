## The players of the story: who each is, what each does (his role), where
## each runs, and who shoves whom when, as the JavaScript scene's `story()`
## says it. Story holds the play's times and the broadcast's; Play reads
## these with them.
import Body
import Who

Squads := [].{

	## The players, in Who.all's order. A path is a list of (seconds, x, z)
	## keys, the seconds as written: the player is at each place at its time
	## and runs smoothly between them. `role` says what he does (Role).
	players : List(Player)
	players = [
		# The attack, ROC.
		{
			..runner(Who.Taker, Kicker({ places: -7.5, walks_in: -0.5 })),
			# His routine: he carries the ball to the arc and stops with its spot
			# half a metre in front of him, leans down and places it, walks back
			# slowly facing it, waits and surveys the box, walks in, stutters
			# once about 1.5 m from the ball, then walks in smoothly and kicks.
			path: [
				(-10.2, 31.6, 2.9),
				(-8.4, 33.22, 0.83),
				(-6.7, 33.22, 0.83),
				(-3.0, 36.4, 3.6),
				(-0.5, 36.4, 3.6),
				(0.55, 34.6, 1.7),
				(0.8, 34.45, 1.53),
				(1.2, 33.95, 0.55),
				(2.0, 32.8, 1.9),
				(4.5, 28.5, 4.2),
				(8.2, 24.5, 4.4),
			],
		},
		# The scorer: red hair and beard, the only man on the pitch with
		# either, so he can be picked out; fair-skinned, of average height.
		{
			..runner(Who.Scorer, Attacker(HeadsTheBall)),
			look: {
				skin: Skin({
					r: 0.8,
					g: 0.58,
					b: 0.46,
				}),
				hair: Hair({
					r: 0.58,
					g: 0.15,
					b: 0.03,
				}),
			},
			path: [
				(-7.2, -0.4, 10.2),
				(-5.4, -1.2, 11.6),
				(-3.9, -0.7, 10.8),
				(-2.6, -1.6, 11.9),
				(-1.6, -1.9, 11.4),
				(-0.8, -2.8, 12.2),
				(0.0, -3.2, 12.6),
				(0.9, -4.6, 13.4),
				(1.55, -3.9, 12.1),
				(2.2, -1.5, 8.9),
				(2.55, -0.8, 8.1),
				(3.2, 2.5, 8.8),
				(4.4, 10.0, 9.0),
				(6.2, 18.5, 6.4),
				(8.6, 24.0, 3.6),
			],
		},
		{
			..runner(Who.Decoy, Attacker(Runs)),
			path: [
				(-7.2, 2.4, 8.8),
				(-5.0, 1.6, 9.9),
				(-3.2, 0.9, 9.2),
				(-1.6, 1.2, 9.6),
				(-0.7, 1.9, 10.4),
				(0.0, 2.2, 10.2),
				(0.8, 3.0, 10.6),
				(1.35, 4.6, 7.6),
				(2.05, 5.4, 3.0),
				(2.7, 5.2, 2.2),
				(3.6, 7.5, 4.0),
				(5.2, 15.0, 5.4),
				(8.6, 23.0, 2.8),
			],
		},
		{
			..runner(Who.FarRunner, Attacker(Runs)),
			path: [
				(-7.2, -4.4, 9.6),
				(-4.6, -5.2, 8.9),
				(-1.6, -5.6, 8.4),
				(-0.6, -6.2, 9.0),
				(0.0, -6.4, 9.2),
				(1.4, -6.8, 8.0),
				(2.35, -5.2, 4.2),
				(3.1, -4.2, 3.8),
				(4.8, 3.0, 6.4),
				(8.6, 21.5, 4.4),
			],
		},
		{
			..runner(Who.Screener, Attacker(Runs)),
			path: [
				(-7.2, 2.0, 3.6),
				(-4.8, 1.5, 3.0),
				(-1.6, 1.1, 2.6),
				(-0.8, 0.7, 2.0),
				(0.0, 0.5, 1.7),
				(2.1, 0.7, 1.9),
				(3.3, 1.8, 3.2),
				(6.0, 13.0, 5.4),
				(8.4, 19.0, 4.6),
			],
		},
		{
			..runner(Who.EdgeHome, Attacker(Runs)),
			path: [
				(-7.2, 4.6, 18.4),
				(-3.0, 5.8, 17.6),
				(0.0, 6.4, 17.2),
				(1.6, 7.2, 15.6),
				(3.0, 8.4, 14.2),
				(6.0, 17.0, 8.4),
				(8.4, 21.0, 6.0),
			],
		},
		# The defence, CPP: two markers, two zonal men, a man on the post and
		# one on the edge.
		{
			..runner(
				Who.Marker,
				Defender(
					Marks({
						who: Who.Scorer,
						from: 0.0,
						to: 2.9,
						grabs: Grabs({ from: -3.5, to: 1.45 }),
					}),
				),
			),
			side: Cpp,
			path: [
				(0.0, -2.6, 11.7),
				(3.0, -0.6, 7.6),
				(4.6, -1.2, 9.4),
				(9.6, -2.4, 10.4),
			],
		},
		{
			..runner(
				Who.DecoyMarker,
				Defender(
					Marks({
						who: Who.Decoy,
						from: 0.0,
						to: 2.9,
						grabs: Grabs({ from: -0.9, to: 1.15 }),
					}),
				),
			),
			side: Cpp,
			path: [
				(0.0, 1.7, 9.4),
				(2.9, 4.6, 2.4),
				(4.5, 4.2, 4.6),
				(9.6, 3.0, 6.5),
			],
		},
		{
			..runner(Who.PostMan, Defender(Post)),
			side: Cpp,
			path: [(0.0, 3.95, 0.45), (9.6, 3.95, 0.5)],
		},
		{
			..runner(Who.ZonalA, Defender(Zone)),
			side: Cpp,
			path: [
				(-7.2, 1.9, 6.8),
				(-4.2, 1.6, 6.4),
				(-1.6, 1.3, 6.2),
				(-0.7, 0.8, 5.9),
				(0.0, 0.6, 5.6),
				(1.9, 0.9, 5.2),
				(2.6, 0.1, 5.8),
				(5.0, -1.2, 7.2),
				(9.6, -1.6, 7.6),
			],
		},
		{
			..runner(Who.ZonalB, Defender(Zone)),
			side: Cpp,
			path: [
				(-7.2, -2.4, 6.4),
				(-3.4, -2.9, 5.9),
				(0.0, -3.2, 5.6),
				(2.3, -2.8, 6.0),
				(3.2, -3.4, 6.4),
				(9.6, -4.4, 8.0),
			],
		},
		{
			..runner(Who.EdgeAway, Defender(Zone)),
			side: Cpp,
			path: [
				(-7.2, 3.0, 17.6),
				(-2.8, 2.2, 17.0),
				(0.0, 1.8, 16.8),
				(2.0, 0.8, 15.2),
				(9.6, -0.4, 14.6),
			],
		},
		# The keeper, who dives (late) toward where the header goes.
		{
			..runner(Who.Keeper, Goalie),
			side: Cpp,
			kit: Goalkeeper,
			path: [
				(-7.2, 0.6, 1.4),
				(-4.6, -0.2, 1.2),
				(-1.6, -0.5, 1.1),
				(-0.6, 0.0, 0.9),
				(0.0, 0.2, 0.9),
				(1.3, 0.9, 0.8),
				(2.4, 0.3, 0.7),
				(9.6, 0.3, 0.7),
			],
		},
	]

	## Shoves in the box, as (pusher, pushed, seconds): the first leans in,
	## the second is knocked off balance. Each is between a marker and his
	## man or the keeper and the screener, either way (BEHAVIOR.md rule 6).
	pushes : List((Who, Who, F32))
	pushes = [
		(Who.Marker, Who.Scorer, -3.5),
		(Who.Scorer, Who.Marker, -3.0),
		(Who.DecoyMarker, Who.Decoy, -2.75),
		(Who.Keeper, Who.Screener, -3.3),
		(Who.Screener, Who.Keeper, -2.5),
		(Who.Marker, Who.Scorer, -1.25),
		(Who.Scorer, Who.Marker, -0.75),
		(Who.DecoyMarker, Who.Decoy, -1.05),
		(Who.Keeper, Who.Screener, -0.95),
		(Who.Screener, Who.Keeper, -0.45),
		(Who.Marker, Who.Scorer, 0.4),
		(Who.Marker, Who.Scorer, 0.95),
		(Who.Scorer, Who.Marker, 1.35),
		(Who.DecoyMarker, Who.Decoy, 0.6),
		(Who.Screener, Who.Keeper, 0.7),
		(Who.Keeper, Who.Screener, 1.1),
	]

	## A player as the story tells him: who he is (`who`, his `side`, his
	## `kit`, how he looks and his body) and what he does (`role`), kept
	## apart, since a role can change in a play and a man can't.
	Player : {
		who : Who,
		side : [Roc, Cpp],
		kit : [Outfield, Goalkeeper],
		look : Look,
		body : Body.Measures,
		role : Role,
		path : List((F32, F32, F32)),
	}

	## What a player does in the play. The Kicker takes the corner, setting
	## the ball down at his `places` time and walking in to kick it from his
	## `walks_in` time; an Attacker heads the ball or runs
	## to pull the defence about; a Defender marks a man, holds a zone or
	## stands on the post; the Goalie keeps the goal, and dives.
	Role : [
		Kicker({ places : F32, walks_in : F32 }),
		Attacker(Attack),
		Defender(Defence),
		Goalie,
	]

	## How an attacker attacks the ball.
	Attack : [HeadsTheBall, Runs]

	## How a defender defends.
	Defence : [Marks(Mark), Zone, Post]

	## A man marked, from `from` to `to` (how close and how late the marker
	## is comes from his reaction and his body); his shirt pulled
	## from `grabs`'s `from` to its `to`.
	Mark : {
		who : Who,
		from : F32,
		to : F32,
		grabs : [HandsOff, Grabs({ from : F32, to : F32 })],
	}

	## How a player looks: his skin (picked by his place in the cast unless
	## given) and his hair (none unless given).
	Look : { skin : [Picked, Skin(Rgb)], hair : [Bald, Hair(Rgb)] }

	Rgb : {
		r : F32,
		g : F32,
		b : F32,
	}
}

## `who` in the role he has, an outfield man of ROC's with the average body
## and the picked look: each player starts from this.
runner : Who, Squads.Role -> Squads.Player
runner = |who, role| {
	who,
	side: Roc,
	kit: Outfield,
	look: { skin: Picked, hair: Bald },
	body: Body.average,
	role,
	path: [],
}

## Whether a shove is between a marker and his man or the keeper and the
## screener, either way: the only pairs who touch (BEHAVIOR.md rule 6).
is_marked_pair : Who, Who -> Bool
is_marked_pair = |a, b| {
	marks = |x, y|
		Squads.players.any(
			|p|
				p.who == x
				and match p.role {
					Defender(Marks(m)) => m.who == y
					_ => Bool.False
				},
		)
	keeper = (a == Who.Keeper and b == Who.Screener) or (a == Who.Screener and b == Who.Keeper)
	marks(a, b) or marks(b, a) or keeper
}

expect is_marked_pair(Who.Scorer, Who.Marker)
expect is_marked_pair(Who.Keeper, Who.Screener)
expect !is_marked_pair(Who.ZonalA, Who.Decoy)
expect Squads.pushes.all(|(a, b, _)| is_marked_pair(a, b))
