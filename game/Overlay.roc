## The broadcast's graphics, from the JavaScript scene's `banner`, `overlay`
## and `stinger_at`: what shows over the picture at each moment, and how
## strongly. The game decides all of it; the page (game/web/index.html)
## only draws it, from the line `line_at` gives, which the game logs each
## step: GOAL with its growing Ls, the score bug (the match clock, never
## stopped, the added time, the teams and the score, its 2 flashing as it
## goes up) or in a replay the REPLAY badge in the score's place, the
## stinger's progress and its word, the lower-third strap, and the fade to
## black at the loop's ends.
import Ball
import Beats
import Broadcast
import Ease
import PlayersTime
import Stinger
import Story
import StoryTime
import Teams
import WallTime

Overlay := [].{

	## What shows over the picture at a moment.
	Graphics : {
		goal : { text : Str, alpha : F32 },
		clock : Str,
		added : Str,
		score : Str,
		flash : F32,
		badge : Str,
		is_blinking : Bool,
		stinger : [NoStinger, Stinger(F32)],
		stinger_word : F32,
		strap : Strap,
		fade : F32,
	}

	## A lower-third: its title, its line and how far it has faded in.
	Strap : {
		title : Str,
		line : Str,
		alpha : F32,
	}

	## The graphics at a moment of the broadcast.
	graphics_at : Broadcast.Moment -> Graphics
	graphics_at = |moment| {
		bug = Story.bug
		is_replay = moment.shot != Live
		wall = moment.wall.since(Broadcast.loop_start)
		secs = bug.clock.minutes * 60 + bug.clock.seconds + Ease.floor(wall).to_u64_wrap()
		since = moment.story.since(Beats.goal.story) - bug.score_after
		is_up = is_replay or since >= 0.0
		u = Broadcast.stinger_at(moment.wall)
		home_goals = bug.before.home + (if (is_up) 1 else 0)
		cycle_end = Ease.smoothstep((wall - (Broadcast.cycle - 0.45)) / 0.45)
		{
			goal: if (is_replay) { text: "", alpha: 0.0 } else banner_at(moment.players),
			clock: "${(secs // 60).to_str()}:${two_digits(secs % 60)}",
			added: "+${bug.added.to_str()}",
			score: "${home_goals.to_str()}–${bug.before.away.to_str()}",
			flash: if (is_replay) 0.0 else Ease.window(
				since,
				{
					from: 0.0,
					to: 2.4,
					fade_in: 0.05,
					fade_out: 1.2,
				},
			),
			badge: match moment.shot {
				Live => ""
				FarSide => "FAR SIDE"
				BehindNet => "BEHIND THE GOAL"
			},
			is_blinking: is_replay and Ease.cycle_time(wall, 1.0) < 0.6,
			stinger: u,
			stinger_word: match u {
				NoStinger => 0.0
				Stinger(through) => Stinger.word_at(through)
			},
			strap: strap_at(moment),
			fade: (1.0 - Ease.smoothstep(wall / 0.35)).max(cycle_end),
		}
	}

	## The graphics at a moment as the line the page reads: `gfx`, then each
	## field as `name=value`, separated by `|`. These names are the page's
	## (game/web/index.html reads `gfx.<name>`; scripts/build_web.shale holds
	## the two to each other).
	line_at : Broadcast.Moment -> Str
	line_at = |moment| {
		g = Overlay.graphics_at(moment)
		flash = g.flash
		score_fill = hex_of({
			r: 255.0,
			g: 242.0 - 32.0 * flash,
			b: 246.0 - 200.0 * flash,
		})
		stinger = match g.stinger {
			NoStinger => [
				field("bands", "none"),
				field("ball_show", "0"),
				field("ball_spin", "0"),
			]
			Stinger(u) => {
				edges = Stinger.edges_at(
					u,
					picture,
				).map(|e| "${e.back.to_str()},${e.front.to_str()}")
				ball = Stinger.ball_at(u)
				[
					field("bands", Str.join_with(edges, ";")),
					field("ball_show", ball.show.to_str()),
					field("ball_spin", ball.spin.to_str()),
				]
			}
		}
		fields = List.concat(
			[
				field("goal", g.goal.text),
				field("goal_alpha", g.goal.alpha.to_str()),
				field("clock", g.clock),
				field("added", g.added),
				field("home", Story.bug.home),
				field("score", g.score),
				field("away", Story.bug.away),
				field("score_fill", score_fill),
				field("score_scale", (1.0 + 0.12 * flash).to_str()),
				field("badge", g.badge),
				field("blink", if (g.is_blinking) "1" else "0"),
				field("word", g.stinger_word.to_str()),
				field("strap_title", g.strap.title),
				field("strap_line", g.strap.line),
				field("strap_alpha", g.strap.alpha.to_str()),
				field("fade", g.fade.to_str()),
				field("wall", moment.wall.to_seconds().to_str()),
			],
			stinger,
		)
		Str.join_with(List.prepend(fields, "gfx"), "|")
	}

	## The graphics' picture size and colours, as the line the page reads
	## once, when the game starts: `palette`, then `name=value` fields
	## (the page reads `palette.<name>`).
	palette_line : Str
	palette_line = {
		fields = [
			field("width", picture.width.to_str()),
			field("height", picture.height.to_str()),
			field("home_fill", hex_of_u64(Teams.roc_screen)),
			field("away_fill", hex_of_u64(Teams.cpp_screen)),
			field("badge_fill", hex_of_u64(Teams.cpp_screen)),
			field("strap_title_fill", hex_of_u64(Teams.roc_screen)),
			field("white", "#ffffff"),
			field("black", "#000000"),
			field("dark", "#10161f"),
			field("light", "#f2f4f6"),
			field("gold", "#ffd21f"),
			field("goal_edge", "#2e1270"),
			field("band_red", "#c4161e"),
			field("band_gold", "#ffc61c"),
			field("band_navy", "#0c1632"),
			field("ball_white", "#f0f0ec"),
			field("ball_patch", "#0e0e12"),
			field("word_drop", hex_of_u64(Teams.cpp_screen)),
		]
		Str.join_with(List.prepend(fields, "palette"), "|")
	}

	## The graphics' picture: the JavaScript scene's fixed 960 by 540, which
	## the page scales to the window with the 3D picture under it.
	picture : { width : F32, height : F32 }
	picture = { width: 960.0, height: 540.0 }

}

## GOAL at the players' clock `t`: one L more at a time, its "!" once the Ls
## are done; then held, faded, gone.
banner_at : PlayersTime -> { text : Str, alpha : F32 }
banner_at = |t| {
	since = t.since(Beats.banner_at)
	grow = Story.announce.grow
	going = Ease.smoothstep(t.since(Beats.goal_off) / Story.announce.fade)
	if since < 0.0 or going >= 1.0 {
		{ text: "", alpha: 0.0 }
	} else {
		ls = 1 + Ease.floor(since / grow * 19.0).min(19.0).to_u64_wrap()
		bang = if (since >= grow) "!" else ""
		{ text: "GOA${Str.repeat("L", ls)}${bang}", alpha: (since / 0.1).min(1.0) * (1.0 - going) }
	}
}

## The lower-third: live, the corner as it is taken and the scorer once
## GOAL has gone; in the far-side replay, the header's speed once the ball
## is off his head.
strap_at : Broadcast.Moment -> Overlay.Strap
strap_at = |moment| {
	none = {
		title: "",
		line: "",
		alpha: 0.0,
	}
	straps = Story.straps
	number = straps.number.to_str()
	scored_in = minute_at(Beats.goal.story)
	home = Story.bug.home
	match moment.shot {
		Live => {
			t = moment.players
			corner_from = Beats.players_time(straps.corner_from)
			corner = Ease.window(
				t.since(corner_from),
				{
					from: 0.0,
					to: Beats.players_time(straps.corner_to).since(corner_from),
					fade_in: 0.35,
					fade_out: 0.35,
				},
			)
			goal_from = Beats.goal_off.plus(Story.announce.fade + straps.goal_after)
			scored = Ease.window(
				t.since(goal_from),
				{
					from: 0.0,
					to: straps.goal_for,
					fade_in: 0.35,
					fade_out: 0.35,
				},
			)
			if scored > 0.0 {
				{
					title: "GOAL",
					line: "${home} · No. ${number} · ${straps.how} · ${scored_in}",
					alpha: scored,
				}
			} else if corner > 0.0 {
				{
					title: "CORNER",
					line: "${home} · ${minute_at(Beats.start.story)}",
					alpha: corner,
				}
			} else {
				none
			}
		}
		FarSide if moment.story.since(Beats.header.story) >= 0.05 => {
			off = Ease.window(
				moment.story.since(Beats.header.story),
				{
					from: 0.05,
					to: Broadcast.replay_to.since(Beats.header.story),
					fade_in: 0.08,
					fade_out: 0.06,
				},
			)
			speed = (Ball.header_speed + 0.5).to_i64_wrap().to_str()
			{
				title: "HEADER",
				line: "${speed} km/h",
				alpha: off,
			}
		}
		_ => none
	}
}

## The match minute at story time `at`, as the broadcast writes added time.
minute_at : StoryTime -> Str
minute_at = |at| {
	clock = Story.bug.clock
	played = Ease.floor(at.since(Beats.start.story)).to_u64_wrap()
	secs = clock.minutes * 60 + clock.seconds + played
	"90+${(secs // 60 + 1 - 90).to_str()}'"
}

two_digits : U64 -> Str
two_digits = |n| if (n < 10) "0${n.to_str()}" else n.to_str()

# Live: 1-1 before the goal, 2-1 a second after it; GOAL from the banner's time.
expect Overlay.graphics_at(Broadcast.moment_at(WallTime.from_seconds(11.0))).score == "1–1"
expect Overlay.graphics_at(Broadcast.moment_at(WallTime.from_seconds(13.0))).score == "2–1"
expect Overlay.graphics_at(Broadcast.moment_at(WallTime.from_seconds(21.0))).goal.text == ""
expect Overlay.graphics_at(Broadcast.moment_at(WallTime.from_seconds(25.0))).goal.text == full_goal

full_goal : Str
full_goal = "GOA${Str.repeat("L", 20)}!"
expect Overlay.graphics_at(Broadcast.moment_at(WallTime.from_seconds(0.0))).clock == "91:23"
expect Overlay.graphics_at(Broadcast.moment_at(WallTime.from_seconds(2.0))).strap.title == "CORNER"
expect Overlay.graphics_at(Broadcast.moment_at(WallTime.from_seconds(28.0))).strap.title == "GOAL"

## A field of a line the page reads.
field : Str, Str -> Str
field = |name, value| "${name}=${value}"

## A colour of 0 to 255 a channel as `#rrggbb`, each channel rounded.
hex_of : {
	r : F32,
	g : F32,
	b : F32,
} -> Str
hex_of = |c| {
	byte = |v| (v + 0.5).max(0.0).min(255.0).to_u64_wrap()
	hex_of_u64(byte(c.r) * 65536 + byte(c.g) * 256 + byte(c.b))
}

## A colour given as 0xRRGGBB as `#rrggbb`.
hex_of_u64 : U64 -> Str
hex_of_u64 = |colour| {
	places = [1048576, 65536, 4096, 256, 16, 1]
	digits = places.map(|place| hex_digit((colour // place) % 16))
	"#${Str.join_with(digits, "")}"
}

hex_digit : U64 -> Str
hex_digit = |d|
	match ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "a", "b", "c", "d", "e", "f"].get(d) {
		Ok(digit) => digit
		Err(_) => crash "Overlay.hex_digit: a digit past 15"
	}

expect hex_of_u64(0x612BDE) == "#612bde"
expect hex_of({
	r: 255.0,
	g: 210.0,
	b: 46.0,
}) == "#ffd22e"
