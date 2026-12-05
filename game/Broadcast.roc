## The broadcast's clock: where the loop is at a wall time, as the
## JavaScript scene's `timeline` has it. The live play runs from the
## walk-up to the cut after GOAL, then each replay slowed, then round
## again. docs/BEATS.md lists the times these give.
import Story

Broadcast := [].{

	## The shot on air and the story's time in it.
	Moment : {
		shot : [Live, FarSide, BehindNet],
		story : F32,
		players : F32,
	}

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

	## The ball goes in, on the stretched story clock.
	goal_in : F32
	goal_in = stretched(Story.goal_at)

	## The disbelief beat's length, when the players' clock stands still.
	held_for : F32
	held_for = Story.disbelief.freeze + Story.disbelief.hands

	## The players' clock at story time `t`: the story's own until the ball
	## goes in, still for the disbelief beat, then behind it by the beat.
	players_at : F32 -> F32
	players_at = |t|
		if (t <= goal_in) t
		else if (t < goal_in + held_for) goal_in
		else t - held_for

	## GOAL comes up, on the players' clock: the line set, then the pause.
	banner_at : F32
	banner_at = stretched(Story.lineup.at) + Story.announce.pause

	## The cut away from the live play, on the players' clock.
	cut_at : F32
	cut_at = {
		announced = Story.announce.grow + Story.announce.hold + Story.announce.fade
		banner_at + announced + Story.announce.breathe + Story.announce.crowd
	}

	## The live play's length on the wall clock.
	live_length : F32
	live_length = cut_at + held_for - Story.start

	## One replay's length on the wall clock.
	replay_length : F32
	replay_length = {
		to = goal_in + Story.replay.past_goal + Story.replay.linger
		(to - Story.replay.from) * Story.replay.slow
	}

	## The whole loop: the live play and two replays.
	cycle : F32
	cycle = live_length + 2.0 * replay_length

	## The wall clock `dt` seconds on, round the loop.
	wall_after : F32, F32 -> F32
	wall_after = |wall, dt| {
		next = wall + dt
		if (next >= cycle) next - cycle else next
	}

	## What is on air at wall time `wall`.
	moment_at : F32 -> Moment
	moment_at = |wall| {
		if wall < live_length {
			story = Story.start + wall
			{
				shot: Live,
				story,
				players: players_at(story),
			}
		} else {
			into = wall - live_length
			first = into < replay_length
			into_replay = if (first) into else into - replay_length
			story = Story.replay.from + into_replay / Story.replay.slow
			{
				shot: if (first) FarSide else BehindNet,
				story,
				players: players_at(story),
			}
		}
	}
}

is_near : F32, F32 -> Bool
is_near = |a, b| (a - b).abs() < 0.001

# docs/BEATS.md's totals: the live play 31.25 s, each replay 12.96, the loop 57.17.
expect is_near(Broadcast.live_length, 31.25)
expect is_near(Broadcast.replay_length, 12.96)
expect is_near(Broadcast.cycle, 57.17)
# The header at wall 11.1 and the goal at 11.8.
expect is_near(Broadcast.stretched(Story.header_at) - Story.start, 11.1)
expect is_near(Broadcast.goal_in - Story.start, 11.8)
# GOAL comes up at wall 21.25.
expect is_near(Broadcast.banner_at + Broadcast.held_for - Story.start, 21.25)
