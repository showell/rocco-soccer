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
	start = Written.from_seconds(-10.2)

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

	## The beat after the ball goes in, the players' clock stood still (Beats):
	## `freeze`, then `hands` more, through which each man reacts in his own
	## time where he stands (Moves.reaction_of, Moves.dismayed).
	disbelief : { freeze : F32, hands : F32 }
	disbelief = { freeze: 0.5, hands: 0.45 }

	## The director's shots before the kick, each from its time
	## (docs/BEHAVIOR.md): in front of the goal, looking out at the jostle;
	## then the corner camera, on the taker as he is about to place the ball,
	## which stays on him without a cut through his step back and survey,
	## zooms out to hold every player, and from the kick zooms in on the
	## goal mouth with the ball.
	director : List({ from : Written, shot : [Goal, Corner] })
	director = [
		{ from: Story.start, shot: Goal },
		{ from: Written.from_seconds(-8.2), shot: Corner },
	]

	## The corner camera's zoom out from the taker to every player: from
	## `from`, a breath after he stops to survey, over `takes` seconds.
	zoom_out : { from : Written, takes : F32 }
	zoom_out = { from: Written.from_seconds(-2.7), takes: 2.4 }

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
	## for `crowd` before the loop starts again.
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

	## The lower-thirds: the corner as the taker walks up (from and to, on
	## the players' clock), and the scorer's strap `goal_after` seconds after
	## GOAL has faded, for `goal_for` (`how` the finish; his number is his
	## shirt's, in Looks).
	straps : {
		corner_from : Written,
		corner_to : Written,
		goal_after : F32,
		goal_for : F32,
		how : Str,
	}
	straps = {
		corner_from: Written.from_seconds(-9.4),
		corner_to: Written.from_seconds(-7.0),
		goal_after: 0.5,
		goal_for: 3.2,
		how: "header",
	}

	## The line-up's place: the scoring side side by side `gap` metres apart
	## from `start` along the goal line, in `order`, facing `face` (toward the
	## stand behind the goal). It is by the corner flag, where the taker is,
	## outside the penalty area (BEHAVIOR.md, "The run to the taker"): the
	## attackers never celebrate in the box.
	line : {
		start : { x : F32, z : F32 },
		gap : F32,
		face : { x : F32, z : F32 },
		order : List(Who),
	}
	line = {
		start: { x: 23.0, z: 1.9 },
		gap: 1.15,
		face: { x: 0.0, z: -1.0 },
		order: [
			Who.Scorer,
			Who.FarRunner,
			Who.Decoy,
			Who.Screener,
			Who.Taker,
			Who.EdgeHome,
		],
	}

	## The beaten side's places for the kick-off they take after the goal,
	## across their own half (z from the goal line, x across the width, the
	## touchlines at 34): the back four 27 to 30 m out, the outside men near
	## the touchlines; the post man in midfield; the edge man, their striker,
	## at the centre spot to kick off. docs/BEHAVIOR.md lists them.
	kick_off : Who -> { x : F32, z : F32 }
	kick_off = |who|
		match who {
			ZonalB => { x: -26.0, z: 30.0 }
			Marker => { x: -9.0, z: 27.0 }
			ZonalA => { x: 9.0, z: 27.0 }
			DecoyMarker => { x: 26.0, z: 30.0 }
			PostMan => { x: -6.0, z: 41.0 }
			EdgeAway => { x: 0.6, z: 51.8 }
			# ROC's men and the keeper take no place for it here.
			_ => { x: 0.0, z: 30.0 }
		}

	## As GOAL starts the line breaks up and jogs back toward the halfway
	## line at `speed` m/s, one man `stagger` seconds after the next: the
	## line's man `i` toward `toward` moved `spread` metres along the line
	## for each man before him, so they fan out. The aim is wide of the
	## penalty area, up the near touchline's side, so nobody goes back into
	## it (the owner: it's enemy territory).
	jog_back : {
		speed : F32,
		toward : { x : F32, z : F32 },
		spread : F32,
		stagger : F32,
	}
	jog_back = {
		speed: 2.3,
		toward: { x: 22.0, z: 52.5 },
		spread: 1.5,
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

}
