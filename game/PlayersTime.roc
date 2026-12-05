## A time on the players' clock: the story's clock, stood still for the
## disbelief beat after the goal and behind it by the beat from then on. The
## players, the live camera, GOAL and the straps run on it. Beats makes it.
PlayersTime :: F32.{

	## A time given in seconds on this clock.
	from_seconds : F32 -> PlayersTime
	from_seconds = |s| PlayersTime.(s)

	## The time in seconds on this clock.
	to_seconds : PlayersTime -> F32
	to_seconds = |PlayersTime.(s)| s

	## The time `d` seconds later (earlier for a negative `d`).
	plus : PlayersTime, F32 -> PlayersTime
	plus = |PlayersTime.(s), d| PlayersTime.(s + d)

	## The seconds from `b` to `a`, negative when `a` is the earlier.
	since : PlayersTime, PlayersTime -> F32
	since = |PlayersTime.(a), PlayersTime.(b)| a - b

	## The earlier of two times.
	earlier : PlayersTime, PlayersTime -> PlayersTime
	earlier = |PlayersTime.(a), PlayersTime.(b)| PlayersTime.(a.min(b))

	is_eq : _

	is_lt : PlayersTime, PlayersTime -> Bool
	is_lt = |PlayersTime.(a), PlayersTime.(b)| a < b

	is_lte : PlayersTime, PlayersTime -> Bool
	is_lte = |PlayersTime.(a), PlayersTime.(b)| a <= b

	is_gt : PlayersTime, PlayersTime -> Bool
	is_gt = |PlayersTime.(a), PlayersTime.(b)| a > b

	is_gte : PlayersTime, PlayersTime -> Bool
	is_gte = |PlayersTime.(a), PlayersTime.(b)| a >= b
}
