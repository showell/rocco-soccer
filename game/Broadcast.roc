## The broadcast's clock: what is on air at a wall time, as the JavaScript
## scene's `timeline` has it. The live play runs from the walk-up to the cut
## after GOAL, then each replay slowed, then round again. docs/BEATS.md
## lists the times these give.
import Beats
import PlayersTime
import Story
import StoryTime
import WallTime

Broadcast := [].{

	## The shot on air, the story's time in it, the players' clock then, and
	## the wall time it is on air at.
	Moment : {
		shot : [Live, FarSide, BehindNet],
		story : StoryTime,
		players : PlayersTime,
		wall : WallTime,
	}

	## The live play's length on the wall clock.
	live_length : F32
	live_length = Beats.story_when(Beats.cut_at).since(Beats.start.story)

	## The story's last moment in a replay: just past the goal, lingering.
	replay_to : StoryTime
	replay_to = Beats.goal.story.plus(Story.replay.past_goal + Story.replay.linger)

	## The story's first moment in a replay.
	replay_from : StoryTime
	replay_from = Beats.story_time(Story.replay.from)

	## One replay's length on the wall clock.
	replay_length : F32
	replay_length = Broadcast.replay_to.since(Broadcast.replay_from) * Story.replay.slow

	## The whole loop: the live play and two replays.
	cycle : F32
	cycle = live_length + 2.0 * replay_length

	## The loop's start.
	loop_start : WallTime
	loop_start = WallTime.from_seconds(0.0)

	## The wall clock `dt` seconds on, round the loop.
	wall_after : WallTime, F32 -> WallTime
	wall_after = |wall, dt| {
		next = wall.plus(dt)
		if (next.since(loop_start) >= cycle) next.plus(-cycle) else next
	}

	## How far through a stinger the broadcast is at `wall`, if one is
	## playing: one plays over each cut into a replay, the cut at its middle.
	stinger_at : WallTime -> [NoStinger, Stinger(F32)]
	stinger_at = |wall| {
		seconds = wall.since(loop_start)
		cuts = [live_length, live_length + replay_length]
		into = cuts.map(|cut| (seconds - cut) / Story.stinger + 0.5)
		match into.keep_if(|u| u >= 0.0 and u <= 1.0).first() {
			Ok(u) => Stinger(u)
			Err(_) => NoStinger
		}
	}

	## The wall time whose picture is on air at `wall`: while a stinger's
	## bands cross the screen the picture under them stands still, the
	## shot as the stinger began until the navy band covers the screen
	## (`stinger_covered`), then the replay as it will be when the stinger
	## ends, so each runs on unbroken.
	picture_wall_at : WallTime -> WallTime
	picture_wall_at = |wall|
		match Broadcast.stinger_at(wall) {
			NoStinger => wall
			Stinger(u) => {
				cut = wall.plus(-(u - 0.5) * Story.stinger)
				half = 0.5 * Story.stinger
				if (u < Broadcast.stinger_covered) cut.plus(-half) else cut.plus(half)
			}
		}

	## How far through a stinger its navy band first covers the screen.
	stinger_covered : F32
	stinger_covered = 0.46

	## What is on air at wall time `wall`.
	moment_at : WallTime -> Moment
	moment_at = |wall| {
		seconds = wall.since(loop_start)
		if seconds < live_length {
			story = Beats.start.story.plus(seconds)
			{
				shot: Live,
				story,
				players: Beats.players_at(story),
				wall,
			}
		} else {
			into = seconds - live_length
			is_first = into < replay_length
			into_replay = if (is_first) into else into - replay_length
			story = Broadcast.replay_from.plus(into_replay / Story.replay.slow)
			{
				shot: if (is_first) FarSide else BehindNet,
				story,
				players: Beats.players_at(story),
				wall,
			}
		}
	}
}

is_near : F32, F32 -> Bool
is_near = |a, b| (a - b).abs() < 0.001

at : F32 -> WallTime
at = |s| WallTime.from_seconds(s)

# docs/BEATS.md's totals: the live play 31.25 s, each replay 12.96, the loop 57.17.
expect is_near(Broadcast.live_length, 31.25)
expect is_near(Broadcast.replay_length, 12.96)
expect is_near(Broadcast.cycle, 57.17)
# The first stinger is half through at the cut, and holds the live picture.
expect Broadcast.stinger_at(at(Broadcast.live_length)) == Stinger(0.5)
expect is_near(
	Broadcast.picture_wall_at(at(Broadcast.live_length - 0.3)).to_seconds(),
	Broadcast.live_length - 0.55,
)
