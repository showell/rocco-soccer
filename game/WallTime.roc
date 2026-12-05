## A time on the broadcast's wall clock: seconds since the loop began, as
## docs/BEATS.md gives them. Broadcast says what is on air at one.
WallTime :: F32.{

	## A time given in seconds on this clock.
	from_seconds : F32 -> WallTime
	from_seconds = |s| WallTime.(s)

	## The time in seconds on this clock.
	to_seconds : WallTime -> F32
	to_seconds = |WallTime.(s)| s

	## The time `d` seconds later (earlier for a negative `d`).
	plus : WallTime, F32 -> WallTime
	plus = |WallTime.(s), d| WallTime.(s + d)

	## The seconds from `b` to `a`, negative when `a` is the earlier.
	since : WallTime, WallTime -> F32
	since = |WallTime.(a), WallTime.(b)| a - b

	## The earlier of two times.
	earlier : WallTime, WallTime -> WallTime
	earlier = |WallTime.(a), WallTime.(b)| WallTime.(a.min(b))

	is_eq : _

	is_lt : WallTime, WallTime -> Bool
	is_lt = |WallTime.(a), WallTime.(b)| a < b

	is_lte : WallTime, WallTime -> Bool
	is_lte = |WallTime.(a), WallTime.(b)| a <= b

	is_gt : WallTime, WallTime -> Bool
	is_gt = |WallTime.(a), WallTime.(b)| a > b

	is_gte : WallTime, WallTime -> Bool
	is_gte = |WallTime.(a), WallTime.(b)| a >= b
}
