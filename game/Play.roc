## The story read once, as the JavaScript scene's `play` reads it: every
## time put on the players' clock (Beats.players_time), and the scoring
## side given their place in the line-up and their jog back toward the
## halfway line.
import Beats
import Body
import Path
import Pitch
import PlayersTime
import Squads
import Story
import Who
import Written
import linalg.Vec3

Play := [].{

	## The players as the play runs them, in Who.all's order, and the shoves
	## between them.
	Cast : {
		players : List(Player),
		pushes : List(Push),
		spot : Vec3.Vec3,
		chord : Vec3.Vec3,
	}

	## A player: Squads.Player with his times on the players' clock.
	Player : {
		who : Who,
		index : U64,
		side : [Roc, Cpp],
		kit : [Outfield, Goalkeeper],
		look : Squads.Look,
		body : Body.Measures,
		role : Role,
		path : List(Path.Key),
		jumps : [Stays, Jumps(PlayersTime)],
		line : [Out, InLine(Line)],
	}

	## Squads.Role with its times on the players' clock.
	Role : [
		Kicker({ places : PlayersTime }),
		Attacker(Squads.Attack),
		Defender(Defence),
		Goalie,
	]

	## Squads.Defence with its times on the players' clock.
	Defence : [Marks(Mark), Zone, Post]

	## Squads.Mark with its times on the players' clock.
	Mark : {
		who : Who,
		lag : F32,
		slips : F32,
		offset : { x : F32, z : F32 },
		from : PlayersTime,
		to : PlayersTime,
		grabs : [HandsOff, Grabs({ from : PlayersTime, to : PlayersTime })],
	}

	## A shove: `from` leans in on `to` at `at`.
	Push : {
		from : Who,
		to : Who,
		at : PlayersTime,
	}

	## A player's place in the line-up: his `slot` in the line in front of
	## the fans, and from `jog_from` the jog back along `jog`, a path of its
	## own.
	Line : {
		slot : { x : F32, z : F32 },
		jog_from : PlayersTime,
		jog : List(Path.Key),
	}

	## The cast, read once from the story.
	cast : Cast
	cast = {
		players = Squads.players.map(player_from)
		pushes = Squads.pushes.map(|(from, to, at)| { from, to, at: on_players_clock(at) })
		spot = {
			x: Story.ball.spot.x,
			y: Pitch.ball_size / 2.0,
			z: Story.ball.spot.z,
		}
		chord = Path.flat_dir(
			Vec3.sub(Play.guess_contact, spot),
			{
				x: 1.0,
				y: 0.0,
				z: 0.0,
			},
		)
		{ players, pushes, spot, chord }
	}

	## When a player takes off for his jump, on the Written clock (a jump
	## lasts Body.jump_air of it, the physics' time): the scorer so his head
	## tops out at the header, the others at the story's times.
	jump_of : Player -> [Jumps(Written), Stays]
	jump_of = |p|
		match (p.role, p.jumps) {
			(
				Attacker(HeadsTheBall),
				_,
			) => Jumps(Beats.written_at(Beats.header.players).plus(-Body.jump_air / 2.0))
			(_, Jumps(when)) => Jumps(Beats.written_at(when))
			_ => Stays
		}

	## When the keeper pushes off for his dive, on the Written clock (the dive
	## lasts Body.dive_time of it).
	dive_from : Written
	dive_from = Beats.written_at(Beats.dive_at)

	## A player of the cast. Squads lists every player once, in Who.all's
	## order (a test holds it), so the lookup cannot miss.
	player : Who -> Player
	player = |who|
		match Play.cast.players.get(Who.index(who)) {
			Ok(found) => found
			Err(_) => crash "Play.player: Squads.players is missing a player"
		}

	## Where the header is expected to meet the ball: over the scorer's path
	## at the header, at a jumping man's head height. The players face the
	## ball's chord to here before the real contact is worked out.
	guess_contact : Vec3.Vec3
	guess_contact = {
		match Squads.players.keep_if(|p| p.who == Who.Scorer).map(player_from).first() {
			Ok(scorer) => {
				at = Path.point_at(scorer.path, Beats.header.players)
				{ ..at, y: scorer.body.jumping_head }
			}
			Err(_) => crash "Play.guess_contact: Squads has no scorer"
		}
	}
}

## A story's player, read: stretched, resolved and lined up.
player_from : Squads.Player -> Play.Player
player_from = |p| {
	keys = p.path.map(|(at, x, z)| { at: on_players_clock(at), x, z })
	line_place = Story.line.order.map_with_index(
		|who, i| { who, i },
	).keep_if(|e| e.who == p.who).first()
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
		who: p.who,
		index: Who.index(p.who),
		side: p.side,
		kit: p.kit,
		look: p.look,
		body: p.body,
		role: role_from(p.role),
		path: lined.path,
		jumps: match p.jumps {
			Jumps(at) => Jumps(on_players_clock(at))
			Stays => Stays
		},
		line: lined.line,
	}
}

## A role with its times on the players' clock.
role_from : Squads.Role -> Play.Role
role_from = |role|
	match role {
		Kicker(kicker) => Kicker({ places: on_players_clock(kicker.places) })
		Attacker(attack) => Attacker(attack)
		Defender(Marks(mark)) => {
			grabs = match mark.grabs {
				Grabs(g) => Grabs({ from: on_players_clock(g.from), to: on_players_clock(g.to) })
				HandsOff => HandsOff
			}
			from = on_players_clock(mark.from)
			to = on_players_clock(mark.to)
			Defender(
				Marks({
					who: mark.who,
					lag: mark.lag,
					slips: mark.slips,
					offset: mark.offset,
					from,
					to,
					grabs,
				}),
			)
		}
		Defender(Zone) => Defender(Zone)
		Defender(Post) => Defender(Post)
		Goalie => Goalie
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
		slot: from,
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

# Squads lists every player once, in Who.all's order.
expect Squads.players.map(|p| p.who) == Who.all

## A story's time in seconds, as Squads writes it, on the players' clock.
on_players_clock : F32 -> PlayersTime
on_players_clock = |seconds| Beats.players_time(Written.from_seconds(seconds))
