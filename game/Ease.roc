## Easing curves and the small number helpers every module of the play
## uses, as the JavaScript scene's primitives give them.
Ease := [].{

	## `t` held between 0 and 1.
	clamp01 : F32 -> F32
	clamp01 = |t| t.max(0.0).min(1.0)

	## A smooth rise from 0 at `t` 0 to 1 at `t` 1.
	smoothstep : F32 -> F32
	smoothstep = |t| {
		c = Ease.clamp01(t)
		c * c * (3.0 - 2.0 * c)
	}

	## A smoother rise, still at both ends to the second derivative.
	smootherstep : F32 -> F32
	smootherstep = |t| {
		c = Ease.clamp01(t)
		c * c * c * (c * (c * 6.0 - 15.0) + 10.0)
	}

	## A share rising over `fade_in` from `from` and falling to 0 at `to`.
	window : F32, Window -> F32
	window = |
		into,
		w,
	| Ease.smoothstep((into - w.from) / w.fade_in).min(Ease.smoothstep((w.to - into) / w.fade_out))

	## A stretch of time a share fades in and out over (see `window`).
	Window : {
		from : F32,
		to : F32,
		fade_in : F32,
		fade_out : F32,
	}

	## e to the power `x`.
	exp : F32 -> F32
	exp = |x| F32.e.pow(x)

	## The greatest whole number at or below `x`.
	floor : F32 -> F32
	floor = |x| {
		whole = x.to_i64_wrap().to_f32()
		if (whole > x) whole - 1.0 else whole
	}

	## `t` round a cycle `every` seconds long, from 0 up to `every`.
	cycle_time : F32, F32 -> F32
	cycle_time = |t, every| t - every * Ease.floor(t / every)
}

expect Ease.floor(-0.5) == -1.0
expect Ease.floor(2.0) == 2.0
expect Ease.cycle_time(2.5, 1.0) == 0.5
expect Ease.window(
	1.0,
	{
		from: 0.0,
		to: 2.0,
		fade_in: 0.5,
		fade_out: 0.5,
	},
) == 1.0
