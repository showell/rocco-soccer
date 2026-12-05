## The players of the story: where each runs, who shadows and pulls whom,
## who jumps, and who shoves whom when, as the JavaScript scene's `story()`
## says it. Story holds the play's times and the broadcast's; Play reads
## these with them.
Squads := [].{

	## The players. A path is a list of (seconds, x, z) keys: the player is at
	## each place at its time and runs smoothly between them. `role` says who
	## takes the corner (setting the ball down at his `places` time), who heads
	## it (with how he looks) and who dives; `jumps` is when a player jumps;
	## a shadow follows another player `lag` seconds behind, offset `side`
	## metres, from `from` to `to`, `slips` more behind by the header; `grabs`
	## holds another player's shirt.
	players : List(Player)
	players = [
		# The attack, ROC.
		{
			..runner,
			name: "taker",
			team: Home,
			role: Taker({ places: -5.0 }),
			path: [
				(-7.2, 27.6, 7.3),
				(-5.3, 33.29, 0.75),
				(-4.4, 33.29, 0.75),
				(-1.9, 37.3, 4.1),
				(-0.7, 37.3, 4.1),
				(0.0, 36.4, 2.8),
				(0.5, 35.8, 2.1),
				(1.2, 33.95, 0.55),
				(2.0, 32.8, 1.9),
				(4.5, 28.5, 4.2),
				(8.2, 24.5, 4.4),
			],
		},
		# The scorer: red hair and beard, the only man on the pitch with
		# either, so he can be picked out; fair-skinned, of average height.
		{
			..runner,
			name: "scorer",
			team: Home,
			role: Scorer({
				skin: {
					r: 0.8,
					g: 0.58,
					b: 0.46,
				},
				hair: {
					r: 0.58,
					g: 0.15,
					b: 0.03,
				},
			}),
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
			..runner,
			name: "decoy",
			team: Home,
			jumps: Jumps(1.98),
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
			..runner,
			name: "far_runner",
			team: Home,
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
			..runner,
			name: "screener",
			team: Home,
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
			..runner,
			name: "edge_home",
			team: Home,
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
		# The defence, CPP. The scorer's marker is beaten: he trails a step
		# behind him, on the side away from the goal, and jumps too late, so
		# the scorer rises above him.
		{
			..runner,
			name: "marker",
			team: Away,
			jumps: Jumps(2.5),
			shadow: Shadows({
				who: "scorer",
				lag: 0.14,
				slips: 0.45,
				side: { x: 0.75, z: 0.55 },
				from: 0.0,
				to: 2.9,
			}),
			grabs: Grabs({
				who: "scorer",
				from: -3.5,
				to: 1.45,
			}),
			path: [
				(0.0, -2.6, 11.7),
				(3.0, -0.6, 7.6),
				(4.6, -1.2, 9.4),
				(9.6, -2.4, 10.4),
			],
		},
		{
			..runner,
			name: "decoy_marker",
			team: Away,
			jumps: Jumps(1.96),
			shadow: Shadows({
				who: "decoy",
				lag: 0.2,
				slips: 0.1,
				side: { x: -0.5, z: -0.7 },
				from: 0.0,
				to: 2.9,
			}),
			grabs: Grabs({
				who: "decoy",
				from: -0.9,
				to: 1.15,
			}),
			path: [
				(0.0, 1.7, 9.4),
				(2.9, 4.6, 2.4),
				(4.5, 4.2, 4.6),
				(9.6, 3.0, 6.5),
			],
		},
		{
			..runner,
			name: "post_man",
			team: Away,
			path: [(0.0, 3.95, 0.45), (9.6, 3.95, 0.5)],
		},
		{
			..runner,
			name: "zonal_a",
			team: Away,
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
			..runner,
			name: "zonal_b",
			team: Away,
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
			..runner,
			name: "edge_away",
			team: Away,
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
			..runner,
			name: "keeper",
			team: Keeper,
			role: Diver,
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
	## the second is knocked off balance.
	pushes : List((Str, Str, F32))
	pushes = [
		("marker", "scorer", -3.5),
		("scorer", "marker", -3.0),
		("decoy_marker", "decoy", -2.75),
		("keeper", "screener", -3.3),
		("screener", "keeper", -2.5),
		("zonal_a", "decoy", -2.2),
		("marker", "scorer", -1.25),
		("scorer", "marker", -0.75),
		("decoy_marker", "decoy", -1.05),
		("keeper", "screener", -0.95),
		("screener", "keeper", -0.45),
		("zonal_b", "far_runner", -0.55),
		("marker", "scorer", 0.4),
		("marker", "scorer", 0.95),
		("scorer", "marker", 1.35),
		("decoy_marker", "decoy", 0.6),
		("screener", "keeper", 0.7),
		("keeper", "screener", 1.1),
		("zonal_a", "screener", 1.6),
	]

	## A player as the story tells him (see `players`).
	Player : {
		name : Str,
		team : [Home, Away, Keeper],
		path : List((F32, F32, F32)),
		role : [
			Taker({ places : F32 }),
			Scorer(Looks),
			Diver,
			Plain,
		],
		jumps : [Stays, Jumps(F32)],
		shadow : [Free, Shadows(Shadow)],
		grabs : [
			HandsOff,
			Grabs(
				{
					who : Str,
					from : F32,
					to : F32,
				},
			),
		],
	}

	## How the scorer looks: his skin and his hair and beard.
	Looks : { skin : Rgb, hair : Rgb }

	## Another player followed: see `players`.
	Shadow : {
		who : Str,
		lag : F32,
		slips : F32,
		side : { x : F32, z : F32 },
		from : F32,
		to : F32,
	}

	Rgb : {
		r : F32,
		g : F32,
		b : F32,
	}
}

## A player who does nothing but run his path, for the others to start from.
runner : Squads.Player
runner = {
	name: "",
	team: Home,
	path: [],
	role: Plain,
	jumps: Stays,
	shadow: Free,
	grabs: HandsOff,
}
