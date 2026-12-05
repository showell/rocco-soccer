## A time on the story's clock: the story stretched for the ball's slower
## flight. The ball, the net, the crowd, the score and the replays run on it.
## Beats makes it, from a Written time.
StoryTime :: F32.{

	## A time given in seconds on this clock.
	from_seconds : F32 -> StoryTime
	from_seconds = |s| StoryTime.(s)

	## The time in seconds on this clock.
	to_seconds : StoryTime -> F32
	to_seconds = |StoryTime.(s)| s

	## The time `d` seconds later (earlier for a negative `d`).
	plus : StoryTime, F32 -> StoryTime
	plus = |StoryTime.(s), d| StoryTime.(s + d)

	## The seconds from `b` to `a`, negative when `a` is the earlier.
	since : StoryTime, StoryTime -> F32
	since = |StoryTime.(a), StoryTime.(b)| a - b

	## The earlier of two times.
	earlier : StoryTime, StoryTime -> StoryTime
	earlier = |StoryTime.(a), StoryTime.(b)| StoryTime.(a.min(b))

	is_eq : _

	is_lt : StoryTime, StoryTime -> Bool
	is_lt = |StoryTime.(a), StoryTime.(b)| a < b

	is_lte : StoryTime, StoryTime -> Bool
	is_lte = |StoryTime.(a), StoryTime.(b)| a <= b

	is_gt : StoryTime, StoryTime -> Bool
	is_gt = |StoryTime.(a), StoryTime.(b)| a > b

	is_gte : StoryTime, StoryTime -> Bool
	is_gte = |StoryTime.(a), StoryTime.(b)| a >= b
}
