## The story's times as the broadcast plays them: every time after the kick
## moved for the ball's slower flight, and the times worked out from the
## story (the dive, GOAL, the cuts). Each is computed here once; the
## JavaScript scene's `stretched` and `play` compute the same.
import Story

Beats := [].{

	## A story time moved for the ball's slower flight: a time in the
	## flight stretched about the kick, a time after it shifted.
	stretched : F32 -> F32
	stretched = |t| {
		kick = Story.kick_at
		goal = Story.goal_at
		if (t <= kick) t
		else if (t <= goal) kick + (t - kick) * Story.flight_stretch
		else t + (goal - kick) * (Story.flight_stretch - 1.0)
	}

	## The kick, unmoved: it starts the flight.
	kick_at : F32
	kick_at = Story.kick_at

	## The scorer's forehead meets the ball.
	header_at : F32
	header_at = stretched(Story.header_at)

	## The ball is over the line, in the net.
	goal_at : F32
	goal_at = stretched(Story.goal_at)

	## The celebration starts on the scorer.
	celebrate_at : F32
	celebrate_at = stretched(Story.celebrate_at)

	## The keeper dives, late, his lateness stretched with the flight.
	dive_at : F32
	dive_at = header_at + Story.keeper_late * Story.flight_stretch

	## The line-up is set in front of the fans.
	lineup_at : F32
	lineup_at = stretched(Story.lineup.at)

	## The disbelief beat's length, when the players' clock stands still.
	held_for : F32
	held_for = Story.disbelief.freeze + Story.disbelief.hands

	## The players' clock at story time `t`: the story's own until the ball
	## goes in, still for the disbelief beat, then behind it by the beat.
	players_at : F32 -> F32
	players_at = |t|
		if (t <= goal_at) t
		else if (t < goal_at + held_for) goal_at
		else t - held_for

	## GOAL comes up, on the players' clock: the line set, then the pause.
	banner_at : F32
	banner_at = lineup_at + Story.announce.pause

	## GOAL has held and starts to fade, on the players' clock.
	goal_off : F32
	goal_off = banner_at + Story.announce.grow + Story.announce.hold

	## The cut to the fans, on the players' clock.
	crowd_at : F32
	crowd_at = goal_off + Story.announce.fade + Story.announce.breathe

	## The cut away from the live play, on the players' clock.
	cut_at : F32
	cut_at = crowd_at + Story.announce.crowd

	## The story's last time: the players' paths run to here.
	last_at : F32
	last_at = stretched(9.6).max(cut_at + 0.1)
}

is_near : F32, F32 -> Bool
is_near = |a, b| (a - b).abs() < 0.001

# docs/BEATS.md, on the wall clock (the story's start at 0): the header at
# 11.1, the goal at 11.8, the dive at 11.3, GOAL at 21.25 and the fans at 28.45.
expect is_near(Beats.header_at - Story.start, 11.1)
expect is_near(Beats.goal_at - Story.start, 11.8)
expect is_near(Beats.dive_at - Story.start, 11.3)
expect is_near(Beats.banner_at + Beats.held_for - Story.start, 21.25)
expect is_near(Beats.crowd_at + Beats.held_for - Story.start, 28.45)
