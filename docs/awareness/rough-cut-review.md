# Rough-cut review: player awareness (b2ad4de..8e230c3)

A cold review of Sim, Intent, Steer and Tracks, with Runs as playback only,
read against design.md revision 3. I made no edits to the repo. The numbers
below come from a probe: a scratch copy of game/ with `dbg` expects added,
run with `roc test` (181 of the repo's own tests pass). Steps are 1/60 s of
Written time, and step 0 is Story.start.

## 1. The keeper skids 7 m out of his goal after the dive (a real bug)

Sim.roc:198-209 gives the dive a sideways push of `1.9 / air`. Here `air`
is `until - from` in Written steps, but `until` comes from
`Beats.dive_at.plus(Body.dive_time)`, a span added on the players' clock.
During the flight that clock runs twice as fast, so `air` is about 0.18 s
and the push is about 10.4 m/s. On landing (Sim.roc:169-183) he keeps that
velocity. `Steer.moved` caps it at his top speed of 8.0, and then he brakes
at 5 m/s². The probe has him at x = -7.08 at step 672, against a post at
about 3.66, and more than 1 m off his place from step 596 to step 777. On
the wall clock that is roughly 11.5 to 15.6 s, while Pose draws him lying
in his dive. No test sees it: the landing step counts as Nudged, so it is
left out, and every step after it is legal braking.

The same mix of clocks halves the header's time in the air
(Sim.roc:212-215, `when.plus(Body.jump_air)` on the players' clock):
0.33 s of Written time instead of 0.66.

**Fix:** measure physical spans in Written time. Compute
`until = from + (span / Tracks.step_seconds)` from the step the take-off
starts, so it isn't converted through the players' clock. On landing from a
dive, set the ground velocity to zero, or bleed it off fast; a man landing
on his side doesn't run. Add a test that the keeper stays within the goal's
width plus a stride, and that no take-off push is faster than about 6 m/s.

## 2. The line at 19.7 s: the right man overshoots because tracking has no "arrive"

At `Beats.lineup_at` (step 1020, about 19.65 s on the wall clock):

| Man | Off his slot | Speed |
|---|---|---|
| Five of the six | within 0.07 m | below 1 m/s |
| EdgeHome | 0.13 m | 4.7 m/s |

FarRunner is moving at 0.97 m/s.

EdgeHome's track:

| Step | Place (x, z) | Speed | Note |
|---|---|---|---|
| 990 | (24.7, 3.5) | 6.2 m/s | |
| 1020 | (27.08, 1.88) | 4.7 m/s | at lineup_at |
| 1050 | (27.74, 0.36) | 2.2 m/s | 1.7 m past his slot |
| 1116 | (27.0, 1.33) | 1.2 m/s | at GOAL, still 0.6 m off and moving |

**Why:** his Squads path runs (21.0, 6.0) at Written 8.4, then the slot
that Play appends, (26.95, 1.9) at 9.8. That is 7.2 m in 1.4 s, along a
Hermite that stops dead at the slot. The path peaks near 7 m/s and then asks
him to decelerate at more than 10 m/s², twice his braking.
`Steer.tracking` (Steer.roc:24-28) wants `target_vel + 2·gap`. That has no
idea of braking distance, so he runs past the slot and curls back slowly,
both because pull = 2/s and because of his lateral limit. The path is
asking for something his body can't do, and the controller doesn't plan
around it.

**The smallest right fix:** add `Steer.arriving(me, { target, cap, braking })`,
whose wanted speed toward the target is
`min(cap, sqrt(2 · 0.8 · braking · d))`. This is the design's "arrive",
section 3. From the celebration on, Intent should aim each InLine man at his
slot with `arriving`, at about 0.85 of his top speed. Stop tracking the
path's moving point. Each man then gets there at his own pace, about a
second early, and stands. Most of the path after the goal can then go.
This is the design's slot as a "soft target", and it is the hook for
slice 4's pacing (aim the arrive at the latest arrival time). Retiming
EdgeHome's keys would only paper over it. Land the design's line test with
it: six men within 0.5 m of their slots and nearly still at `lineup_at`. In
the probe, that test fails today on EdgeHome, so its red side has already
been seen.

## 3. This is mostly path following, not perceive-decide-steer

The probe measured how far each man's track strays from his story path,
over the whole span:

| Who | Mean off the path | Most off the path |
|---|---|---|
| PostMan, EdgeAway | under 3 mm | under 2 cm |
| ZonalA, ZonalB | about 5 cm | |
| The six attackers | 0.08 to 0.34 m | |
| The markers | 0.6 to 1.0 m | |
| The keeper | 0.56 m | 7.4 m (the dive bug) |

What is scripted rather than perceived:
- **The target.** Every man's target is `Intent.path_place`, the story path
  (Intent.roc:77-97). A tracking loop with feedforward reproduces the path
  wherever his limits allow it.
- **The ball.** Nobody perceives it. "Going for the ball" (Intent.roc:145-164)
  pulls every man within 6 m of `Play.guess_contact` half way toward it.
  That point is the scorer's path at the header, a constant, and the blend
  is timed by story beats. A seen ball (`SeenBall` in the design) is absent.
- **The marker's lateness.** It is written in Squads (`lag`, `slips`,
  `offset`), not emergent (design section 10 says it should emerge).
- **Jumps, the dive and its side** (Sim.roc:190-219). They fire at story
  times, wherever the man is. The dive's side comes from `Story.aim`.

What is genuinely reactive: separation from the three nearest as they were
seen a reaction ago (Intent.roc:172-187), the marking point read from the
delayed track, contact, and the body limits clamping impossible paths. The
Decoy's path asks for 11.4 m/s; he can't, and he falls behind. That is
honest emergence.

This is acceptable for slice 1 as the design wrote it ("the ball still flies
its keyed path"), but the design's slice 1 also named Wander, Hold and Mark
as behaviours, and none of them exist as decisions.

**Fix (it shapes the next slices):** add the missing `Intent` type, a
union decided each step from what the man perceives, such as
`[FollowPath, SetUp, Mark(Who), Hold(Place), GoForBall(Place), ToSlot(U64)]`.
Then add one steering function per tag. Today `intent_velocity` is a chain
of blended overrides (aimed, then chased, then tracking). Shove, Rendezvous
and PositionForRebound would each have to be woven into that chain. With a
union they are new tags.

## 4. What forces a rewrite later (determinism is fine)

- **Determinism is fine.** The simulation is pure Roc, folds in order and
  is baked at compile time, so the page plays constants back.
- **Clocks.** Finding 1 is the general hazard. Body's spans (jump_air,
  dive_time) are read as players' time by Actions and Pose, and as
  simulation time by Sim. Ball physics will make this worse. Give
  simulation durations Written time, or a `Step` type (the design's
  `Step : U64`; today it's a bare U64 in `Airborne(U64)` and Moment.step),
  and convert only at playback.
- **No ball in the state.** `Run` is `{ bodies, tracks }`, with no ball.
  Slice 2 needs the ball in Run, in Tracks' layout and in perception.
  Planning Tracks' ball block now (a fixed block after the 13 players)
  avoids reshuffling offsets later.
- **Field numbers.** Tracks' fields are magic numbers 0 to 5, repeated in
  Sim.roc:108-121, 67-80, 287-288 and 309-318. Name them (`Tracks.x`, ...,
  or a `Field` tag with `index`) before more fields arrive.
- **Build cost.** The baked constant took about 10 s to evaluate on an
  uncached `roc test` here (the probe's progress lines run 3 s to 10 s; the
  whole run took 21 to 25 s). The design assumed about 1 s. Slice 2's
  interception rollouts multiply this. Measure whether
  `List.concat(run.tracks, ...)` in `advanced` (Sim.roc:142) copies each
  step: `run` is also captured in Moment during the map. Keeping recent
  steps in Run would bound it.
- **Decisions are pinned to exact steps.** `step_of(...) == m.step` (shoves
  at Sim.roc:231, take-offs at 201 and 212) matches only one step. That is
  fine on a fixed grid, but it is brittle once a decision, rather than the
  story, picks the step. Use "first step at or after", with state recording
  that it fired.

## 5. Types and impossible states

- **Radius.** `Body.Mobility.radius` is per player, but contact uses the
  Taker's radius for everyone (Sim.roc:130), and so does the overlap test
  (Sim.roc:282). Pass each body's radius to `Steer.contact`.
- **Reaction time.** Marking uses `Body.mobility_of(Who.Marker).reaction`
  for any marker (Intent.roc:126), so the DecoyMarker reacts with the
  Marker's reaction. Use `p.who`.
- **Module ownership.** `Mover`, `Run` and `Moment` (the simulation's own
  state) live in Intent. They belong in Sim, or in a small module of
  their own.
- **Silent defaults.** `Sim.sample` and `seen_place` turn a bad offset into
  0.0, placing a man at the origin without a word. This is crash-free, as
  the design asks, but nothing guards it apart from the overlap test.
- **The chase switch.** `is_chaser` (Intent.roc:153) flips at exactly 6 m,
  with no hysteresis, so a man on the boundary flickers in and out of the
  chase. Decide once, at the kick, or add a band.
- **`nudged : [Own, Nudged]`** is fine. Landing counts as Nudged, which is
  why finding 1 hides from the tests.

## 6. The plausibility tests, both sides

- **No overlap** (Sim.roc:281-293). It holds, though contact runs last each
  step, so it mostly tests Steer.contact. It uses one radius (section 5).
- **Limits** (Sim.roc:326-336). This is an upper bound only, and loose: it
  allows the full drive at any speed (`lengthwise = max(drive, braking)`),
  where the model's drive falls to 0 at top speed. It isn't vacuous: 22,323
  of 22,399 steps count as the man's own. But it can't fail on a
  speed-dependent drive bug. Hold the acceleration to
  `drive·(1 - speed/top)` for speeding up, and to braking for slowing down.
- **Unsteered in the air** (Sim.roc:339-344). It holds what it claims.
- **The other side is missing.** Nothing tests that the play happens: men
  arrive, the line forms, the keeper stays in his goal. A simulation where
  nobody moves passes all three tests in Sim. The header test in Ball.roc
  (the scorer within 0.6 m at the header) is the one test of the other
  side. The scorer's simulated root is 0.77 m from `Play.guess_contact`, so
  its margin against `Ball.contact` should be reported. The goal test
  checks the keyed ball, a test of the key, not of the simulation.
- **Add:** the line test (finding 2), the keeper's box (finding 1), and
  "every chaser ends nearer the drop point than he began". Each needs one
  planted fault seen red. There's no record in the commit of the existing
  three having been planted.

## Order to work in

1. Fix the clocks and landing in the dive and jumps, and add the keeper's
   test.
2. Add `Steer.arriving` with a ToSlot target for the line, and land the
   line test.
3. Add the `Intent` union, before slice 2.
4. Name the Tracks fields, and give each body its own radius and reaction.
5. Measure the baked constant's cost.
