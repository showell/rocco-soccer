## Where each player is: his path, blended into a shadow of another player,
## the taker's set-up at the ball and the keeper's dive, then staggered by
## the shoves he takes. The JavaScript scene's `player_base` and
## `player_pos`.
import Beats
import Ease
import Path
import Play
import PlayersTime
import Story
import linalg.Quat
import linalg.Vec3

Runs := [].{

	## Where a player stands at `t`, before anyone shoves him.
	base_at : Play.Player, PlayersTime -> Vec3.Vec3
	base_at = |p, t| {
		on_path = match p.line {
			InLine(line) if t > line.jog_from => Path.point_at(line.jog, t)
			_ => Path.point_at(p.path, t)
		}
		shadowed = match p.role {
			Defender(Marks(mark)) => {
				pull = shadow_pull(mark, t)
				Vec3.lerp(on_path, pull.toward, pull.weight)
			}
			_ => on_path
		}
		match p.role {
			Kicker(_) => {
				set_up = Vec3.sub(
					{ ..Play.cast.spot, y: 0.0 },
					Quat.rotate(Runs.kick_ball_from_root, Runs.facing_turn(Play.cast.chord)),
				)
				near = Ease.window(
					t.since(Beats.kick.players),
					{
						from: -0.6,
						to: 0.12,
						fade_in: 0.45,
						fade_out: 0.3,
					},
				)
				Vec3.lerp(shadowed, set_up, near)
			}
			Goalie => {
				side = if (Story.aim.x < shadowed.x) -1.0 else 1.0
				d = Ease.smootherstep(t.since(Beats.dive_at) / Runs.dive_time)
				Vec3.add(
					shadowed,
					{
						x: side * 1.9 * d,
						y: 0.0,
						z: -0.25 * d,
					},
				)
			}
			_ => shadowed
		}
	}

	## Where a player is at `t`: his base, staggered by the shoves he takes.
	place_at : Play.Player, PlayersTime -> Vec3.Vec3
	place_at = |p, t| {
		at = Runs.base_at(p, t)
		Play.cast.pushes.keep_if(|e| e.to == p.who).fold(
			at,
			|so_far, e| {
				since = t.since(e.at)
				if since < 0.0 or since > 1.0 {
					so_far
				} else {
					pusher = Runs.base_at(Play.player(e.from), t)
					away = Path.flat_dir(
						Vec3.sub(so_far, pusher),
						{
							x: 1.0,
							y: 0.0,
							z: 0.0,
						},
					)
					rocked = 0.24 * Ease.window(
						since,
						{
							from: 0.0,
							to: 0.45,
							fade_in: 0.12,
							fade_out: 0.4,
						},
					)
					Vec3.add(so_far, Vec3.scale(away, rocked))
				}
			},
		)
	}

	## The turn that faces a player along `facing` on the ground, +z his front.
	facing_turn : Vec3.Vec3 -> Quat.Quat
	facing_turn = |facing| Quat.between(
		{
			x: 0.0,
			y: 0.0,
			z: 1.0,
		},
		Vec3.normalize({
			x: facing.x,
			y: 0.0,
			z: facing.z,
		}),
	)

	## Where the ball sits from the taker's root as he strikes it, in his frame.
	kick_ball_from_root : Vec3.Vec3
	kick_ball_from_root = {
		x: -0.1,
		y: 0.0,
		z: 0.56,
	}

	## A keeper's dive, from his push off to full stretch, in seconds.
	dive_time : F32
	dive_time = 0.38
}

## Where marking a man pulls a player and how hard: toward another player's
## place `lag` seconds behind him and `side` metres off, more behind as the
## ball flies.
shadow_pull : Play.Mark, PlayersTime -> { toward : Vec3.Vec3, weight : F32 }
shadow_pull = |s, t| {
	# A shadow from the story's 0 or before is on from the start.
	is_on_from_start = s.from <= PlayersTime.from_seconds(0.0)
	coming = if (is_on_from_start) 1.0 else Ease.smoothstep(t.since(s.from) / 0.4)
	w = coming * Ease.smoothstep(s.to.since(t) / 0.5)
	flight = Beats.header.players.since(Beats.kick.players)
	lag = s.lag + s.slips * Ease.smoothstep(t.since(Beats.kick.players) / flight)
	target = Runs.base_at(Play.player(s.who), t.plus(-lag))
	{
		toward: {
			x: target.x + s.offset.x,
			y: 0.0,
			z: target.z + s.offset.z,
		},
		weight: w,
	}
}
