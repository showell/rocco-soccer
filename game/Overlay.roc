## The broadcast's graphics, from the JavaScript scene's `banner`, `overlay`
## and `stinger_at`: what shows over the picture at each moment, and how
## strongly. The game decides all of it; the page (game/web/index.html)
## only draws it, from the lines GraphicsLine writes, which the game logs:
## GOAL with its growing Ls, the score bug (the match clock, never stopped,
## the added time, the teams and the score, its 2 flashing as it goes up) or
## in a replay the REPLAY badge in the score's place, the stinger's progress
## and its word, the lower-third strap, and the fade to black at the loop's
## ends. Its tests hold every row of docs/BEATS.md a frame either side.
import Ball
import Beats
import Broadcast
import Director
import Ease
import PlayersTime
import Stinger
import Story
import StoryTime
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

# docs/BEATS.md, row by row: what is on air a frame (1/60 s) before each
# beat's second and a frame after. Each row's `seen` gives a word for what
# the row is about, so a beat that moves fails its row.
expect beats_rows.all(
	|row| {
		frame = 1.0 / 60.0
		seen = row.seen
		seen(row.at - frame) == row.before and seen(row.at + frame) == row.after
	},
)

## A row of docs/BEATS.md: what `seen` gives just before `at` and just after.
BeatsRow : {
	at : F32,
	before : Str,
	after : Str,
	seen : F32 -> Str,
}

beats_rows : List(BeatsRow)
beats_rows = [
	{
		at: 0.8,
		before: "",
		after: "CORNER",
		seen: strap_title,
	},
	{
		at: 3.2,
		before: "CORNER",
		after: "",
		seen: strap_title,
	},
	{
		at: 3.3,
		before: "OnTaker",
		after: "Box",
		seen: cut_name,
	},
	{
		at: 5.3,
		before: "Box",
		after: "OverShoulder",
		seen: cut_name,
	},
	{
		at: 6.45,
		before: "OverShoulder",
		after: "Wide",
		seen: cut_name,
	},
	{
		at: 12.8,
		before: "1–1",
		after: "2–1",
		seen: score,
	},
	{
		at: 18.05,
		before: "Wide",
		after: "LineUp",
		seen: cut_name,
	},
	{
		at: 21.25,
		before: "",
		after: "GOAL",
		seen: goal_word,
	},
	{
		at: 24.85,
		before: "GOAL",
		after: "GOAL!",
		seen: goal_word,
	},
	{
		at: 26.85,
		before: "GOAL!",
		after: "",
		seen: goal_word,
	},
	{
		at: 27.35,
		before: "",
		after: "GOAL",
		seen: strap_title,
	},
	{
		at: 28.45,
		before: "LineUp",
		after: "Fans",
		seen: cut_name,
	},
	{
		at: 30.55,
		before: "GOAL",
		after: "",
		seen: strap_title,
	},
	{
		at: 30.7,
		before: "none",
		after: "stinger",
		seen: stinger_word,
	},
	{
		at: 31.25,
		before: "Fans",
		after: "FarSide",
		seen: cut_name,
	},
	{
		at: 31.25,
		before: "",
		after: "FAR SIDE",
		seen: badge,
	},
	{
		at: 32.75,
		before: "before",
		after: "after",
		seen: past_kick,
	},
	{
		at: 40.85,
		before: "before",
		after: "after",
		seen: past_header,
	},
	{
		at: 41.0,
		before: "",
		after: "HEADER",
		seen: strap_title,
	},
	{
		at: 43.66,
		before: "none",
		after: "stinger",
		seen: stinger_word,
	},
	{
		at: 44.21,
		before: "FarSide",
		after: "BehindNet",
		seen: cut_name,
	},
	{
		at: 45.71,
		before: "before",
		after: "after",
		seen: past_kick,
	},
	{
		at: 53.81,
		before: "before",
		after: "after",
		seen: past_header,
	},
]

## What a BEATS.md row looks at, at wall second `s`.
moment_of : F32 -> Broadcast.Moment
moment_of = |s| Broadcast.moment_at(WallTime.from_seconds(s))

strap_title : F32 -> Str
strap_title = |s| Overlay.graphics_at(moment_of(s)).strap.title

score : F32 -> Str
score = |s| Overlay.graphics_at(moment_of(s)).score

badge : F32 -> Str
badge = |s| Overlay.graphics_at(moment_of(s)).badge

## GOAL's word, its Ls left out: GOAL, GOAL! or nothing.
goal_word : F32 -> Str
goal_word = |s| {
	text = Overlay.graphics_at(moment_of(s)).goal.text
	if (text == "") "" else if (text.ends_with("!")) "GOAL!" else "GOAL"
}

stinger_word : F32 -> Str
stinger_word = |s|
	match Broadcast.stinger_at(WallTime.from_seconds(s)) {
		NoStinger => "none"
		Stinger(_) => "stinger"
	}

## The director's cut on air.
cut_name : F32 -> Str
cut_name = |s|
	match Director.cut_at(moment_of(s)) {
		Live({ shot: OnTaker, .. }) => "OnTaker"
		Live({ shot: Box, .. }) => "Box"
		Live({ shot: OverShoulder, .. }) => "OverShoulder"
		Live({ shot: Wide, .. }) => "Wide"
		Live({ shot: LineUp, .. }) => "LineUp"
		Live({ shot: Fans, .. }) => "Fans"
		FarSide => "FarSide"
		BehindNet => "BehindNet"
	}

## Whether the story is past the kick (a replay's kick).
past_kick : F32 -> Str
past_kick = |s| if (moment_of(s).story > Beats.kick.story) "after" else "before"

## Whether the story is past the header (a replay's header).
past_header : F32 -> Str
past_header = |s| if (moment_of(s).story > Beats.header.story) "after" else "before"
