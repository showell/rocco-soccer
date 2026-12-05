## The broadcast's clock: what is on air at a wall time, as the JavaScript
## scene's `timeline` has it, less its replays (cut for now): the live play
## from the walk-up to the cut after GOAL, then round again. docs/BEATS.md
## lists the times these give.
import Beats
import Ease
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

	## The playback's frames a second: the game's fixed step rate (main.roc's
	## `step_hz`). A frame is one step of the wall clock at this rate.
	frame_rate : F32
	frame_rate = 60.0

	## The frames in the loop: frame 0 is its start, the last is one frame
	## short of its end.
	frame_count : U64
	frame_count = Ease.floor(cycle * frame_rate + 0.5).to_u64_wrap()

	## The frame on air at wall time `wall`, counted from the loop's start.
	## A time between two frames' starts is in the earlier frame.
	frame_at : WallTime -> U64
	frame_at = |wall| {
		# A hair over, so a frame's own start, rounded in F32, is that frame.
		frames = Ease.floor(wall.since(loop_start) * frame_rate + 0.001).max(0.0)
		frames.to_u64_wrap() % frame_count
	}

	## The wall time frame `frame` starts at, round the loop.
	frame_start : U64 -> WallTime
	frame_start = |frame| loop_start.plus((frame % frame_count).to_f32() / frame_rate)

	## The wall time `by` frames on from the frame `wall` is in (back for a
	## negative `by`), at that frame's start, wrapping across the loop's ends.
	stepped : WallTime, I64 -> WallTime
	stepped = |wall, by| {
		count = frame_count.to_i64_wrap()
		on = (frame_at(wall).to_i64_wrap() + by) % count
		frame_start((if (on < 0) on + count else on).to_u64_wrap())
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

# The loop is 2055 frames at 60 a second: frame 0 at its start, 2054 a frame
# before its end, and every frame's start is that frame again.
expect Broadcast.frame_count == 2055
expect Broadcast.frame_at(Broadcast.loop_start) == 0
expect Broadcast.frame_at(WallTime.from_seconds(34.25 - 1.0 / 60.0)) == 2054
expect Broadcast.frame_at(WallTime.from_seconds(34.25 - 0.001)) == 2054
expect Broadcast.frame_at(WallTime.from_seconds(637.0 / 60.0 + 0.008)) == 637
expect List.repeat({}, Broadcast.frame_count).map_with_index(|_, i| i).all(|f| Broadcast.frame_at(Broadcast.frame_start(f)) == f)

frame_after : U64, I64 -> U64
frame_after = |frame, by| Broadcast.frame_at(Broadcast.stepped(Broadcast.frame_start(frame), by))

# Stepping: one frame and ten, both ways, wrapping across both ends.
expect frame_after(637, 1) == 638
expect frame_after(637, -1) == 636
expect frame_after(637, 10) == 647
expect frame_after(637, -10) == 627
expect frame_after(0, -1) == 2054
expect frame_after(2054, 1) == 0
expect frame_after(3, -10) == 2048
expect frame_after(2050, 10) == 5
expect frame_after(637, 0) == 637

# A step from between two frames starts from the frame it is in.
expect Broadcast.frame_at(Broadcast.stepped(WallTime.from_seconds(637.5 / 60.0), 1)) == 638
expect Broadcast.stepped(WallTime.from_seconds(637.5 / 60.0), 1) == Broadcast.frame_start(638)
