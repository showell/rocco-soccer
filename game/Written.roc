## A time in the story as it is written, at a real corner's pace, before the
## ball's flight is stretched (Story, Squads). Beats turns it into the
## clocks the play runs on.
Written :: F32.{

	## A time given in seconds on this clock.
	from_seconds : F32 -> Written
	from_seconds = |s| Written.(s)

	## The time in seconds on this clock.
	to_seconds : Written -> F32
	to_seconds = |Written.(s)| s

	## The time `d` seconds later (earlier for a negative `d`).
	plus : Written, F32 -> Written
	plus = |Written.(s), d| Written.(s + d)

	## The seconds from `b` to `a`, negative when `a` is the earlier.
	since : Written, Written -> F32
	since = |Written.(a), Written.(b)| a - b

	## The earlier of two times.
	earlier : Written, Written -> Written
	earlier = |Written.(a), Written.(b)| Written.(a.min(b))

	is_eq : _

	is_lt : Written, Written -> Bool
	is_lt = |Written.(a), Written.(b)| a < b

	is_lte : Written, Written -> Bool
	is_lte = |Written.(a), Written.(b)| a <= b

	is_gt : Written, Written -> Bool
	is_gt = |Written.(a), Written.(b)| a > b

	is_gte : Written, Written -> Bool
	is_gte = |Written.(a), Written.(b)| a >= b
}
