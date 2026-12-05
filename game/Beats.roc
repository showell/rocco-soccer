## The play's clocks, and the one place a time crosses between them. The
## story is Written at a real corner's pace; the ball's flight plays
## `Story.flight_stretch` times slower, so every time after the kick moves
## with it, onto the story's clock (StoryTime), which the ball, the net, the
## crowd and the replays run on. The players' clock (PlayersTime) is the
## story's, stood still for the disbelief beat after the goal and behind it
## by the beat from then on; the players' paths and moves are written to it.
## The JavaScript scene's `stretched`, `player_time` and `play` compute the
## same times.
import PlayersTime
import Story
import StoryTime
import Written

Beats := [].{

	## A beat of the story on both clocks.
	Beat : { story : StoryTime, players : PlayersTime }

	## A Written time on the story's clock: a time in the flight stretched
	## about the kick, a time after it shifted.
	story_time : Written -> StoryTime
	story_time = |t| StoryTime.from_seconds(stretched(t))

	## A Written time on the players' clock, where the players' paths, moves
	## and the director's live shots are written: stretched as on the
	## story's clock, and read on the players'.
	players_time : Written -> PlayersTime
	players_time = |t| PlayersTime.from_seconds(stretched(t))

	## The players' clock at story time `t`: the story's own until the ball
	## goes in, still for the disbelief beat, then behind it by the beat.
	players_at : StoryTime -> PlayersTime
	players_at = |t| {
		s = t.to_seconds()
		goal_at = stretched(Story.goal_at)
		PlayersTime.from_seconds(
			if (s <= goal_at) s
			else if (s < goal_at + Beats.held_for) goal_at
			else s - Beats.held_for,
		)
	}

	## The story's time when the players' clock reads `t`, past the
	## disbelief beat (before the goal, the two read the same).
	story_when : PlayersTime -> StoryTime
	story_when = |t| {
		s = t.to_seconds()
		StoryTime.from_seconds(if (s <= stretched(Story.goal_at)) s else s + Beats.held_for)
	}

	## The Written time a players' time is read from: the stretch undone.
	## The simulation runs on Written time and the players' clock plays it
	## back, so the flight's slow motion and the disbelief beat's stillness
	## are both the playback's.
	written_at : PlayersTime -> Written
	written_at = |t| {
		s = t.to_seconds()
		kick_s = Story.kick_at.to_seconds()
		goal_s = Story.goal_at.to_seconds()
		stretched_goal = stretched(Story.goal_at)
		Written.from_seconds(
			if (s <= kick_s) s
			else if (s <= stretched_goal) kick_s + (s - kick_s) / Story.flight_stretch
			else s - (goal_s - kick_s) * (Story.flight_stretch - 1.0),
		)
	}

	## A Written beat on both clocks.
	beat : Written -> Beat
	beat = |t| { story: Beats.story_time(t), players: Beats.players_time(t) }

	## The story's start, the kick, the header, the goal and the celebration.
	start : Beat
	start = Beats.beat(Story.start)

	kick : Beat
	kick = Beats.beat(Story.kick_at)

	header : Beat
	header = Beats.beat(Story.header_at)

	goal : Beat
	goal = Beats.beat(Story.goal_at)

	celebrate : Beat
	celebrate = Beats.beat(Story.celebrate_at)

	## The keeper dives, late, his lateness stretched with the flight.
	dive_at : PlayersTime
	dive_at = Beats.header.players.plus(Story.keeper_late * Story.flight_stretch)

	## The line-up is set in front of the fans.
	lineup_at : PlayersTime
	lineup_at = Beats.players_time(Story.lineup.at)

	## The disbelief beat's length, when the players' clock stands still.
	held_for : F32
	held_for = Story.disbelief.freeze + Story.disbelief.hands

	## GOAL comes up: the line set, then the pause.
	banner_at : PlayersTime
	banner_at = Beats.lineup_at.plus(Story.announce.pause)

	## GOAL has held and starts to fade.
	goal_off : PlayersTime
	goal_off = Beats.banner_at.plus(Story.announce.grow + Story.announce.hold)

	## The cut to the fans.
	crowd_at : PlayersTime
	crowd_at = Beats.goal_off.plus(Story.announce.fade + Story.announce.breathe)

	## The cut away from the live play.
	cut_at : PlayersTime
	cut_at = Beats.crowd_at.plus(Story.announce.crowd)

	## The players' paths are sampled to here: the story's end, or a little
	## past the cut if that is later.
	last_at : PlayersTime
	last_at = {
		story_end = Beats.players_time(Story.end)
		past_cut = Beats.cut_at.plus(0.1)
		if (story_end > past_cut) story_end else past_cut
	}
}

## A Written time's seconds after the ball's flight is stretched.
stretched : Written -> F32
stretched = |written| {
	t = written.to_seconds()
	kick = Story.kick_at.to_seconds()
	goal = Story.goal_at.to_seconds()
	if (t <= kick) t
	else if (t <= goal) kick + (t - kick) * Story.flight_stretch
	else t + (goal - kick) * (Story.flight_stretch - 1.0)
}

is_near : F32, F32 -> Bool
is_near = |a, b| (a - b).abs() < 0.001

# docs/BEATS.md, on the wall clock (the story's start at 0): the header at
# 14.1, the goal at 14.8, the dive at 14.3, GOAL at 24.25 and the fans at
# 31.45. BEHAVIOR.md's slower pace starts the story 3 s earlier, the
# taker's walk-up and his survey growing most, so every beat after the
# setup lands 3 s later than the JavaScript scene's.
expect is_near(Beats.header.story.since(Beats.start.story), 14.1)
expect is_near(Beats.goal.story.since(Beats.start.story), 14.8)
expect is_near(Beats.dive_at.since(Beats.start.players), 14.3)
expect is_near(Beats.story_when(Beats.banner_at).since(Beats.start.story), 24.25)
expect is_near(Beats.story_when(Beats.crowd_at).since(Beats.start.story), 31.45)
# The players' clock stands still through the disbelief beat, then runs on behind.
expect Beats.players_at(Beats.goal.story.plus(0.5)) == Beats.goal.players
expect is_near(
	Beats.players_at(Beats.goal.story.plus(2.0)).since(Beats.goal.players),
	2.0 - Beats.held_for,
)
