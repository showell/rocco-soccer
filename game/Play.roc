## The story read once, as the JavaScript scene's `play` reads it: every
## time moved for the ball's slower flight (Beats.players_time), each name
## turned to its player's place in the list, and the scoring side given
## their place in the line-up and their jog back toward the halfway line.
import Beats
import Path
import PlayersTime
import Squads
import Story
import Written
import linalg.Vec3

Play := [].{

	## The players as the play runs them, and the shoves between them.
	Cast : {
		players : List(Player),
		pushes : List(Push),
		scorer : U64,
		taker : U64,
		keeper : U64,
		spot : Vec3.Vec3,
		chord : Vec3.Vec3,
	}

	## A player: Squads.Player with his times stretched and his names resolved.
	Player : {
		index : U64,
		team : [Home, Away, Keeper],
		path : List(Path.Key),
		role : [
			Taker({ places : PlayersTime }),
			Scorer(Squads.Looks),
			Diver,
			Plain,
		],
		jumps : [Stays, Jumps(PlayersTime)],
		shadow : [Free, Shadows(Shadow)],
		grabs : [HandsOff, Grabs(Grab)],
		line : [Out, InLine(Line)],
	}

	## Another player followed, `lag` seconds behind and offset `side`.
	Shadow : {
		who : U64,
		lag : F32,
		slips : F32,
		side : { x : F32, z : F32 },
		from : PlayersTime,
		to : PlayersTime,
	}

	## Another player's shirt held, from `from` to `to`.
	Grab : {
		who : U64,
		from : PlayersTime,
		to : PlayersTime,
	}

	## A shove: `from` leans in on `to` at `at`.
	Push : {
		from : U64,
		to : U64,
		at : PlayersTime,
	}

	## A player's place in the line-up: from `jog_from` he jogs back along
	## `jog`, a path of its own.
	Line : { jog_from : PlayersTime, jog : List(Path.Key) }

	## The ball's place on the corner arc, its size and the ball's width.
	ball_size : F32
	ball_size = 0.24

	## The cast, read once from the story.
	cast : Cast
	cast = {
		players = Squads.players.map_with_index(|p, i| player_from(p, i))
		pushes = Squads.pushes.map(
			|(from, to, at)| {
				from: index_of(from),
				to: index_of(to),
				at: on_players_clock(at),
			},
		)
		scorer = role_index(
			|p| match p.role {
				Scorer(_) => Bool.True
				_ => Bool.False
			},
		)
		spot = {
			x: Story.ball.spot.x,
			y: ball_size / 2.0,
			z: Story.ball.spot.z,
		}
		scorer_path = (players.get(scorer) ?? fallback).path
		guess = Path.point_at(scorer_path, Beats.header.players)
		chord = Path.flat_dir(
			Vec3.sub(guess, spot),
			{
				x: 1.0,
				y: 0.0,
				z: 0.0,
			},
		)
		{
			players,
			pushes,
			scorer,
			taker: role_index(
				|p| match p.role {
					Taker(_) => Bool.True
					_ => Bool.False
				},
			),
			keeper: role_index(|p| p.role == Diver),
			spot,
			chord,
		}
	}

	## The player of that name in the story.
	player_named : Str -> Player
	player_named = |name| Play.player_at(index_of(name))

	## The player at `index` in the cast.
	player_at : U64 -> Player
	player_at = |index| Play.cast.players.get(index) ?? fallback

	## Where the header is expected to meet the ball: over the scorer's path
	## at the header, at a jumping man's head height. The players face the
	## ball's chord to here before the real contact is worked out.
	guess_contact : Vec3.Vec3
	guess_contact = {
		at = Path.point_at(Play.player_at(Play.cast.scorer).path, Beats.header.players)
		{ ..at, y: 2.45 }
	}
}

## A player of no one's, for a lookup that cannot miss but must give one.
fallback : Play.Player
fallback = {
	index: 0,
	team: Home,
	path: [],
	role: Plain,
	jumps: Stays,
	shadow: Free,
	grabs: HandsOff,
	line: Out,
}

## The place of the player named `name` in Squads.players.
index_of : Str -> U64
index_of = |name| {
	found = Squads.players.map_with_index(|p, i| { name: p.name, i }).keep_if(|p| p.name == name)
	(found.first() ?? { name, i: 0 }).i
}

## The place of the first player `is_one` picks.
role_index : (Squads.Player -> Bool) -> U64
role_index = |is_one| {
	found = Squads.players.map_with_index(|p, i| { p, i }).keep_if(|e| is_one(e.p))
	(found.first() ?? { p: fallback_story, i: 0 }).i
}

fallback_story : Squads.Player
fallback_story = {
	name: "",
	team: Home,
	path: [],
	role: Plain,
	jumps: Stays,
	shadow: Free,
	grabs: HandsOff,
}

## A story's player, read: stretched, resolved and lined up.
player_from : Squads.Player, U64 -> Play.Player
player_from = |p, index| {
	keys = p.path.map(|(at, x, z)| { at: on_players_clock(at), x, z })
	line_place = Story.line.order.map_with_index(
		|name, i| { name, i },
	).keep_if(|e| e.name == p.name).first()
	lined = match line_place {
		Ok(place) => {
			spot = line_spot(place.i)
			{
				path: List.append(
					keys,
					{
						at: Beats.lineup_at,
						x: spot.x,
						z: spot.z,
					},
				),
				line: InLine(jog_for(place.i)),
			}
		}
		Err(_) => { path: keys, line: Out }
	}
	{
		index,
		team: p.team,
		path: lined.path,
		role: match p.role {
			Taker(taker) => Taker({ places: on_players_clock(taker.places) })
			Scorer(looks) => Scorer(looks)
			Diver => Diver
			Plain => Plain
		},
		jumps: match p.jumps {
			Jumps(at) => Jumps(on_players_clock(at))
			Stays => Stays
		},
		shadow: match p.shadow {
			Shadows(s) => Shadows({
				who: index_of(s.who),
				lag: s.lag,
				slips: s.slips,
				side: s.side,
				from: on_players_clock(s.from),
				to: on_players_clock(s.to),
			})
			Free => Free
		},
		grabs: match p.grabs {
			Grabs(g) => Grabs({
				who: index_of(g.who),
				from: on_players_clock(g.from),
				to: on_players_clock(g.to),
			})
			HandsOff => HandsOff
		},
		line: lined.line,
	}
}

## Where the line-up's man `i` stands.
line_spot : U64 -> { x : F32, z : F32 }
line_spot = |i| { x: Story.line.start.x + Story.line.gap * i.to_f32(), z: Story.line.start.z }

## The jog back for the line-up's man `i`: off from his place a stagger
## after the man before him, toward the halfway line, still going at the cut.
jog_for : U64 -> Play.Line
jog_for = |i| {
	from = line_spot(i)
	toward = {
		x: Story.jog_back.toward.x - from.x,
		y: 0.0,
		z: Story.jog_back.toward.z - from.z,
	}
	dir = Path.flat_dir(
		toward,
		{
			x: 0.0,
			y: 0.0,
			z: 1.0,
		},
	)
	go = Beats.banner_at.plus(Story.jog_back.stagger * i.to_f32())
	speed = Story.jog_back.speed
	strides = [1.0, 3.0, 5.0, 7.0, 9.0, 11.0, 13.0, 15.0, 17.0].map(
		|k| {
			run = 0.5 * speed + speed * (k - 1.0)
			{
				at: go.plus(k),
				x: from.x + dir.x * run,
				z: from.z + dir.z * run,
			}
		},
	)
	{
		jog_from: go,
		jog: List.prepend(
			strides,
			{
				at: go,
				x: from.x,
				z: from.z,
			},
		),
	}
}

# Every name in the story is a player's.
expect Squads.pushes.all(
	|
		(from, to, _),
	| Squads.players.any(|p| p.name == from) and Squads.players.any(|p| p.name == to),
)
expect Story.line.order.all(|name| Squads.players.any(|p| p.name == name))
expect Play.cast.scorer == 1 and Play.cast.taker == 0 and Play.cast.keeper == 12

## A story's time in seconds, as Squads writes it, on the players' clock.
on_players_clock : F32 -> PlayersTime
on_players_clock = |seconds| Beats.players_time(Written.from_seconds(seconds))
