## The run: a stride clock, and the feet set down on it, as the JavaScript
## scene's `gait_*` functions give them. A full stride (two steps) is
## `stride_for(speed)` metres, so the stride clock's phase is the distance
## run over that, summed once from the story's start.
import Beats
import Ease
import Play
import Runs
import PlayersTime
import linalg.Vec3

Gait := [].{

	## A full stride's length at `speed` metres a second.
	stride_for : F32 -> F32
	stride_for = |speed| 0.9 + 0.28 * speed

	## A player's stride phase at `t` on the players' clock.
	phase_at : U64, PlayersTime -> F32
	phase_at = |index, t| {
		table = match phases.get(index) {
			Ok(found) => found
			Err(_) => crash "Gait.phase_at: no stride table for this player"
		}
		at = t.since(Beats.start.players).max(0.0) / step
		last = table.len().to_f32() - 2.0
		i = Ease.floor(at).min(last).max(0.0)
		s = at - i
		a = table.get(i.to_u64_wrap()) ?? 0.0
		b = table.get(i.to_u64_wrap() + 1) ?? a
		a + (b - a) * s
	}

	## One foot's ankle in the runner's frame, `side` 1 for the left and -1
	## for the right. In stance it slides back under him at his speed (so it
	## stays put on the grass); in swing it lifts, kicks back and comes
	## through. `run.dir` is his travel in his own frame, so a sideways
	## shuffle steps sideways.
	foot : F32, Stride -> Vec3.Vec3
	foot = |side, run| {
		q = Ease.cycle_time(run.phase + (if (side > 0.0) 0.0 else 0.5), 1.0)
		span = run.stride * run.stance
		if q < run.stance {
			along = span * (0.5 - q / run.stance)
			{
				x: 0.1 * side + run.dir.x * along,
				y: run.ankle,
				z: run.dir.z * along,
			}
		} else {
			k = (q - run.stance) / (1.0 - run.stance)
			arc = (F32.pi * k).sin()
			along = span * (Ease.smoothstep(k) - 0.5) - 0.1 * Ease.clamp01(run.speed / 7.0) * arc
			lift = (0.07 + 0.035 * run.speed) * arc
			{
				x: 0.1 * side + run.dir.x * along,
				y: run.ankle + lift,
				z: run.dir.z * along,
			}
		}
	}

	## A runner's stride: its clock's `phase`, the share of it a foot is on
	## the ground (`stance`), its length, his travel in his own frame, his
	## speed, and his ankle's height standing.
	Stride : {
		phase : F32,
		stance : F32,
		stride : F32,
		dir : Vec3.Vec3,
		speed : F32,
		ankle : F32,
	}
}

## The stride clock's sampling, in seconds.
step : F32
step = 0.02

## Each player's stride phase at every step from the story's start to its end.
phases : List(List(F32))
phases = {
	count = ((Beats.last_at.since(Beats.start.players) + step) / step).to_u64_wrap() + 1
	times = List.repeat(
		{},
		count,
	).map_with_index(|_, k| Beats.start.players.plus(k.to_f32() * step))
	Play.cast.players.map(
		|p| {
			places = times.map(|t| Runs.place_at(p, t))
			start = Runs.place_at(p, Beats.start.players)
			summed = places.fold(
				{ last: start, phase: 0.0, out: [] },
				|acc, now| {
					dx = now.x - acc.last.x
					dz = now.z - acc.last.z
					dist = (dx * dx + dz * dz).sqrt()
					phase = acc.phase + dist / Gait.stride_for(dist / step)
					{
						last: now,
						phase,
						out: List.append(acc.out, phase),
					}
				},
			)
			summed.out
		},
	)
}
