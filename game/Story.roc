## The story of the play: edit this part. It is the JavaScript scene's
## `story()`, written as Roc values; docs/BEATS.md gives the seconds each
## beat lands at on the broadcast's clock.
##
## Times are the story's seconds, written at a real corner's pace: the
## walk-up starts at `start` and the kick is at `kick_at`. The ball's flight,
## from the kick to the net, plays `flight_stretch` times slower, and every
## time after the kick moves with it (Beats). Each time here is Written;
## Beats turns it into the clocks the play runs on.
import Who
import Written

Story := [].{

	## The taker walks the ball to the flag; the box jostles while he waits.
	start : Written
	start = Written.from_seconds(-7.2)

	## The taker's boot meets the ball at the flag.
	kick_at : Written
	kick_at = Written.from_seconds(1.2)

	## The scorer's forehead meets it; his jump is timed to this.
	header_at : Written
	header_at = Written.from_seconds(2.55)

	## The ball is over the line, in the net.
	goal_at : Written
	goal_at = Written.from_seconds(2.9)

	## The celebration starts on the scorer.
	celebrate_at : Written
	celebrate_at = Written.from_seconds(3.15)

	## How many times slower the ball's flight plays than a real corner's.
	flight_stretch : F32
	flight_stretch = 2.0

	## The beat after the ball goes in: every player frozen for `freeze`, then
	## for `hands` more the scorer's side throw their hands up and the other
	## side put theirs on their heads, still rooted.
	disbelief : { freeze : F32, hands : F32 }
	disbelief = { freeze: 0.5, hands: 0.45 }

	## The director's shots before the kick, each from its time: on the
	## taker, tight on the jostling in the box, over the taker's shoulder as
	## he waits, and the wide shot that holds the run-up and the kick.
	director : List({ from : Written, shot : [OnTaker, Box, OverShoulder, Wide] })
	director = [
		{ from: Story.start, shot: OnTaker },
		{ from: Written.from_seconds(-3.9), shot: Box },
		{ from: Written.from_seconds(-1.9), shot: OverShoulder },
		{ from: Written.from_seconds(-0.75), shot: Wide },
	]

	## The celebration ends in a line in front of the fans, all in place at
	## `at`; the director cuts to a camera in front of them `cut_before`
	## seconds earlier.
	lineup : { at : Written, cut_before : F32 }
	lineup = { at: Written.from_seconds(9.8), cut_before: 1.6 }

	## The story's end, as written: the players' paths run to here, and the
	## live play runs on past it until the cut after GOAL.
	end : Written
	end = Written.from_seconds(9.6)

	## The announcer waits `pause` after the line is set, in silence; then
	## GOAL, its Ls growing for `grow`, held for `hold`, fading over `fade`;
	## the camera stays on the jog back for `breathe`, then cuts to the fans
	## for `crowd` before the stinger.
	announce : {
		pause : F32,
		grow : F32,
		hold : F32,
		fade : F32,
		breathe : F32,
		crowd : F32,
	}
	announce = {
		pause: 1.6,
		grow: 3.6,
		hold: 1.4,
		fade: 0.6,
		breathe: 1.6,
		crowd: 2.8,
	}

	## Each replay runs from `from` to just after the goal, `slow` times
	## slower, lingering `linger` seconds of the story on the net.
	replay : {
		from : Written,
		slow : F32,
		linger : F32,
		past_goal : F32,
	}
	replay = {
		from: Written.from_seconds(0.7),
		slow: 3.0,
		linger: 0.3,
		past_goal: 0.12,
	}

	## A stinger's length on the broadcast's clock, its cut at the middle.
	stinger : F32
	stinger = 1.1

	## The lower-thirds: the corner as the taker walks up (from and to, on
	## the players' clock), and the scorer's strap `goal_after` seconds after
	## GOAL has faded, for `goal_for` (`number` his shirt, `how` the finish).
	straps : {
		corner_from : Written,
		corner_to : Written,
		goal_after : F32,
		goal_for : F32,
		number : U64,
		how : Str,
	}
	straps = {
		corner_from: Written.from_seconds(-6.4),
		corner_to: Written.from_seconds(-4.0),
		goal_after: 0.5,
		goal_for: 3.2,
		number: 9,
		how: "header",
	}

	## The line-up's place: the scoring side side by side `gap` metres apart
	## from `start` along the goal line, in `order`, facing `face` (toward the
	## stand behind the goal).
	line : {
		start : { x : F32, z : F32 },
		gap : F32,
		face : { x : F32, z : F32 },
		order : List(Who),
	}
	line = {
		start: { x: 21.2, z: 1.9 },
		gap: 1.15,
		face: { x: 0.0, z: -1.0 },
		order: [
			Who.Screener,
			Who.FarRunner,
			Who.Decoy,
			Who.Scorer,
			Who.Taker,
			Who.EdgeHome,
		],
	}

	## As GOAL starts the line breaks up and jogs back toward the halfway
	## line (`toward`) at `speed` m/s, one man `stagger` seconds after the next.
	jog_back : {
		speed : F32,
		toward : { x : F32, z : F32 },
		stagger : F32,
	}
	jog_back = {
		speed: 2.3,
		toward: { x: 0.0, z: 52.5 },
		stagger: 0.15,
	}

	## The score bug: the teams, the score before the goal, the match clock at
	## the loop's start (never stopped), the added time shown, and how long
	## after the goal the 2 goes up.
	bug : {
		home : Str,
		away : Str,
		before : { home : U64, away : U64 },
		clock : { minutes : U64, seconds : U64 },
		added : U64,
		score_after : F32,
	}
	bug = {
		home: "ROC",
		away: "CPP",
		before: { home: 1, away: 1 },
		clock: { minutes: 91, seconds: 23 },
		added: 7,
		score_after: 1.0,
	}

	## The ball on the corner arc (`spot`, x and z), how high its delivery
	## rises, how far it curls in, and how much drag slows it so it drops late.
	ball : {
		spot : { x : F32, z : F32 },
		peak : F32,
		curl : F32,
		drag : F32,
	}
	ball = {
		spot: { x: 33.55, z: 0.45 },
		peak: 4.6,
		curl: 1.7,
		drag: 0.8,
	}

	## Where in the goal the header goes.
	aim : {
		x : F32,
		y : F32,
		z : F32,
	}
	aim = {
		x: -2.7,
		y: 0.55,
		z: -0.3,
	}

	## How long after the header the keeper dives.
	keeper_late : F32
	keeper_late = 0.1

	## The analyst's pen, in the first replay (from the far side): the run of
	## `who` since `from` drawn on the grass behind him, a ring under him and one under
	## `lost`, the marker he loses, and the gap between them.
	pen : {
		from : Written,
		who : Who,
		lost : Who,
	}
	pen = {
		from: Written.from_seconds(0.9),
		who: Who.Scorer,
		lost: Who.Marker,
	}
}
