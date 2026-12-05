## The broadcast's clock: what is on air at a wall time, as the JavaScript
## scene's `timeline` has it, less its replays (cut for now): the live play
## from the walk-up to the cut after GOAL, then round again. docs/BEATS.md
## lists the times these give.
import Beats
import PlayersTime
import StoryTime
import WallTime

Broadcast := [].{

	## The story's time on air, the players' clock then, and the wall time it
	## is on air at.
	Moment : {
		story : StoryTime,
		players : PlayersTime,
		wall : WallTime,
	}

	## The live play's length on the wall clock.
	live_length : F32
	live_length = Beats.story_when(Beats.cut_at).since(Beats.start.story)

	## The whole loop: the live play.
	cycle : F32
	cycle = live_length

	## The loop's start.
	loop_start : WallTime
	loop_start = WallTime.from_seconds(0.0)

	## The wall clock `dt` seconds on, round the loop.
	wall_after : WallTime, F32 -> WallTime
	wall_after = |wall, dt| {
		next = wall.plus(dt)
		if (next.since(loop_start) >= cycle) next.plus(-cycle) else next
	}

	## What is on air at wall time `wall`.
	moment_at : WallTime -> Moment
	moment_at = |wall| {
		story = Beats.start.story.plus(wall.since(loop_start))
		{ story, players: Beats.players_at(story), wall }
	}
}

is_near : F32, F32 -> Bool
is_near = |a, b| (a - b).abs() < 0.001

# docs/BEATS.md's total: the live play, and the loop, 34.25 s (the
# JavaScript scene's 31.25, slowed before the kick as BEHAVIOR.md asks).
expect is_near(Broadcast.live_length, 34.25)
expect is_near(Broadcast.cycle, 34.25)
