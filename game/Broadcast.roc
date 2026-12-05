## The broadcast's clock: where the loop is at a wall time, as the
## JavaScript scene's `timeline` has it. The live play runs from the
## walk-up to the cut after GOAL, then each replay slowed, then round
## again. docs/BEATS.md lists the times these give.
import Beats
import Story

Broadcast := [].{

	## The shot on air, the story's time in it and the players' clock then.
	Moment : {
		shot : [Live, FarSide, BehindNet],
		story : F32,
		players : F32,
		wall : F32,
	}

	## The live play's length on the wall clock.
	live_length : F32
	live_length = Beats.cut_at + Beats.held_for - Story.start

	## The story's last moment in a replay: just past the goal, lingering.
	replay_to : F32
	replay_to = Beats.goal_at + Story.replay.past_goal + Story.replay.linger

	## One replay's length on the wall clock.
	replay_length : F32
	replay_length = (replay_to - Story.replay.from) * Story.replay.slow

	## The whole loop: the live play and two replays.
	cycle : F32
	cycle = live_length + 2.0 * replay_length

	## The wall clock `dt` seconds on, round the loop.
	wall_after : F32, F32 -> F32
	wall_after = |wall, dt| {
		next = wall + dt
		if (next >= cycle) next - cycle else next
	}

	## How far through a stinger the broadcast is at `wall` (0 to 1), or -1
	## when none is playing. One plays over each cut into a replay, the cut
	## at its middle.
	stinger_at : F32 -> F32
	stinger_at = |wall| {
		into = [0.0, 1.0].map(|n| (wall - (live_length + n * replay_length)) / Story.stinger + 0.5)
		into.keep_if(|u| u >= 0.0 and u <= 1.0).first() ?? -1.0
	}

	## The wall time whose picture is on air at `wall`: while a stinger's
	## bands cross the screen the picture under them stands still, the
	## shot as the stinger began until the navy band covers the screen
	## (`stinger_covered`), then the replay as it will be when the stinger
	## ends, so each runs on unbroken.
	picture_wall_at : F32 -> F32
	picture_wall_at = |wall| {
		u = Broadcast.stinger_at(wall)
		if u < 0.0 {
			wall
		} else {
			cut = wall - (u - 0.5) * Story.stinger
			if (u < stinger_covered) cut - 0.5 * Story.stinger else cut + 0.5 * Story.stinger
		}
	}

	## How far through a stinger its navy band first covers the screen.
	stinger_covered : F32
	stinger_covered = 0.46

	## What is on air at wall time `wall`.
	moment_at : F32 -> Moment
	moment_at = |wall| {
		if wall < live_length {
			story = Story.start + wall
			{
				shot: Live,
				story,
				players: Beats.players_at(story),
				wall,
			}
		} else {
			into = wall - live_length
			first = into < replay_length
			into_replay = if (first) into else into - replay_length
			story = Story.replay.from + into_replay / Story.replay.slow
			{
				shot: if (first) FarSide else BehindNet,
				story,
				players: Beats.players_at(story),
				wall,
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
# The first stinger is half through at the cut, and holds the live picture.
expect is_near(Broadcast.stinger_at(Broadcast.live_length), 0.5)
expect is_near(Broadcast.picture_wall_at(Broadcast.live_length - 0.3), Broadcast.live_length - 0.55)
