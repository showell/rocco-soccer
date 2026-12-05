## The story of the play: edit this part. It is the JavaScript scene's
## `story()`, written as Roc values; docs/BEATS.md gives the seconds each
## beat lands at on the broadcast's clock.
##
## Times are the story's seconds, written at a real corner's pace: the
## walk-up starts at `start` and the kick is at `kick_at`. The ball's flight,
## from the kick to the net, plays `flight_stretch` times slower, and every
## time after the kick moves with it (Broadcast.stretched).
Story := [].{

	## The taker walks the ball to the flag; the box jostles while he waits.
	start : F32
	start = -7.2

	## The taker's boot meets the ball at the flag.
	kick_at : F32
	kick_at = 1.2

	## The scorer's forehead meets it; his jump is timed to this.
	header_at : F32
	header_at = 2.55

	## The ball is over the line, in the net.
	goal_at : F32
	goal_at = 2.9

	## The celebration starts on the scorer.
	celebrate_at : F32
	celebrate_at = 3.15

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
	director : List({ from : F32, shot : [OnTaker, Box, OverShoulder, Wide] })
	director = [
		{ from: -7.2, shot: OnTaker },
		{ from: -3.9, shot: Box },
		{ from: -1.9, shot: OverShoulder },
		{ from: -0.75, shot: Wide },
	]

	## The celebration ends in a line in front of the fans, all in place at
	## `at`; the director cuts to a camera in front of them `cut_before`
	## seconds earlier.
	lineup : { at : F32, cut_before : F32 }
	lineup = { at: 9.8, cut_before: 1.6 }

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
		from : F32,
		slow : F32,
		linger : F32,
		past_goal : F32,
	}
	replay = {
		from: 0.7,
		slow: 3.0,
		linger: 0.3,
		past_goal: 0.12,
	}

	## A stinger's length on the broadcast's clock, its cut at the middle.
	stinger : F32
	stinger = 1.1
}
