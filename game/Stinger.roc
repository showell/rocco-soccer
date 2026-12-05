## The stinger that brings in a replay, from the JavaScript scene's
## `emit_stinger`: three slanted bands, red, gold and navy, wipe in from the
## left one after another until the navy covers the screen, then leave to
## the right, navy first; a ball spins in the middle and the word REPLAY
## shows while the screen is covered. Its times are shares of the
## stinger's run, `u` from 0 to 1. The page draws what this works out.
import Ease

Stinger := [].{

	## How far through the stinger the navy band, the last in, first covers
	## the whole screen: its front past the right edge.
	covered : F32
	covered = stagger * (band_count - 1.0) + travel

	## Each band's back and front edge across the picture at `u`, in
	## pixels of a picture `size` wide and high, at the picture's top (the
	## bands slant: each edge is half the slant further right at the top
	## and half further left at the bottom).
	edges_at : F32, { width : F32, height : F32 } -> List({ back : F32, front : F32 })
	edges_at = |u, size| {
		k = Stinger.slant(size)
		x_at = |s| -k + (size.width + 2.0 * k) * Ease.smootherstep(s)
		[0.0, 1.0, 2.0].map(
			|i| {
				front = x_at((u - stagger * i) / travel)
				back = x_at((u - leaves_at - stagger * (band_count - 1.0 - i)) / travel)
				{ back, front }
			},
		)
	}

	## How far the bands slant across the picture's height, in pixels.
	slant : { width : F32, height : F32 } -> F32
	slant = |size| 0.45 * size.height

	## How much the spinning ball shows at `u`, and its turn.
	ball_at : F32 -> { show : F32, spin : F32 }
	ball_at = |u| {
		show: Ease.window(
			u,
			{
				from: 0.3,
				to: 0.7,
				fade_in: 0.08,
				fade_out: 0.08,
			},
		),
		spin: 9.0 * u,
	}

	## How much the word REPLAY shows at `u`.
	word_at : F32 -> F32
	word_at = |u| Ease.window(
		u,
		{
			from: 0.34,
			to: 0.74,
			fade_in: 0.08,
			fade_out: 0.1,
		},
	)
}

## Each band starts this much of the run after the one before it.
stagger : F32
stagger = 0.07

## A band's edge crosses the picture in this much of the run.
travel : F32
travel = 0.32

## The bands start to leave at this share of the run, navy first.
leaves_at : F32
leaves_at = 0.54

band_count : F32
band_count = 3.0

# The navy covers the screen from 0.46 of the way through, as the JavaScript's.
expect (Stinger.covered - 0.46).abs() < 0.0001
