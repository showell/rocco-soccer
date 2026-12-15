# Players who notice each other: a design for rocco-soccer

This is a design only; nothing in the repo has changed. **Revision 3**
follows Steve's answers to revision 2, which move it from directed beats
toward emergence:

- "I am more concerned about letting the physics emerge than following
  precise timings."
- Let it "emerge from rational behavior from skilled, perceptive, athletic,
  strong players."
- "I can learn a lot from an eye test on early rough cuts."

So the story sets the situation and each player's goal, and the play comes
from the players' choices. The beats become loose aims, and the beat tests
become plausibility tests. The replays are cut for now, and the checksum is
dropped. What survives from revision 2 and the two reviews (adversary.md,
facts.md) is kept briefly, and the numbers keep facts.md's values (section
9).

## 1. The model in one paragraph

Every player, every 1/60 s step of the Written clock (the story at a real
corner's pace), **perceives** the ball and his three nearest as they were a
reaction time ago, **decides** an intent from his role, the play's phase and
what he sees, and **moves** within his body's limits. Touch (avoiding a
bump, contact) uses the present, not the delayed picture. The ball is a
physical object in the same simulation: carried, kicked, headed, caught by
the net. Everything is computed once at build time into one flat list of
floats, which the page plays back.

## 2. The types (kept short)

- **Identity:** `Who`, the closed thirteen, as landed. **Side** is derived
  from the role and never stored.
- **Role, the tag union:** `Role := [Kicker, Attacker(Attack),
  Defender(Defence), Goalie]`, with `Attack : [Heads, Decoys, RunsFar,
  Screens, HoldsEdge]` and `Defence : [Marks(Who), Zones(Place),
  GuardsPost(Place), HoldsEdge(Place)]`. `Heads` marks the man the set
  piece is rehearsed for, not a man forced to score (section 4).
- **Units:** `Place`, `Offset` and `Velocity` (a place plus a velocity
  doesn't type-check without a time), `Facing`, and opaque `Speed`,
  `Acceleration`, `Metres` and `Seconds`.
- **Body limits:** `Mobility` (top speed, backpedal, sidestep, drive
  falling to 0 at top speed, braking, lateral, torso turn rate, radius,
  jump) and **mind limits:** `Awareness` (reaction and time between looks,
  kept in seconds, with the steps derived from them). Both are per player,
  by exhaustive matches on `Who` in `Cast`.
- **Mind:** `Mover : { who, intent, look, tracked : Nearest, footing }`.
  `Footing : [Grounded, Airborne({ until, velocity })]`: a player in the
  air isn't steered.
- **Intent**, an imperative union: `Hold`, `Wander`, `Feint`, `Mark`,
  `Screen`, `AttackBall`, `Shove({ who })`, `PositionForRebound`, `Join`,
  `Rendezvous({ slot })`, `JogTo`, `Stand`. The man an intent is about is
  worked out (`Intent.subject`), never stored twice.
- **Perception:** `{ as_of : Step, ball : SeenBall, nearest : List(Seen),
  subject }`, with `SeenBall : [Carried, Still(Vec3), Flying({ position,
  velocity })]`.
- **Clock:** `Step`, a `U64` count of steps from `Story.start`. Written
  time is derived from the integer step, never summed.

## 3. What each player does

**Before the kick (the jostle).** Attackers `Wander` about their spots and
`Feint`: a quick move one way, then the other, to lose their markers.
Feinting happens mostly here, before the ball is in the air. Markers `Mark`
goal-side of their man, a reaction late. Zonal men `Hold` their zones,
shaded toward the ball. The keeper positions on his line, and the
screener stands in his way. The shoves in the jostle stay **cues** (the
story says who pushes whom, roughly when); the push happens only if the
pusher has reached arm's length.

**Once the ball is in the air.** Every player can predict the ball's
trajectory, so everyone in the box is trying to get to the ball, the
defenders too.

- **An attacker with a chance of the header** works out where he could
  meet the ball and holds his position until the last moment, then
  adjusts, to surprise his marker. Just before the ball arrives, he pushes
  his opponent out of the way: a `Shove`, decided by him when a defender
  stands between him and the meeting point within arm's reach.
- **An attacker who knows he won't get the header** positions himself for
  a knock-down or a deflection off the keeper (`PositionForRebound`).
- **Defenders** `AttackBall` too, and push for position the same way.
- **The keeper** reads the header a reaction late, and dives if he
  predicts the ball will pass beyond his reach standing.

**After the goal.** The celebration is only semi-scripted: everyone has
celebrated before and roughly knows where to line up. The decisions are
"avoid bumping", "work out the meeting place" and "try to get there at
about the same time" (section 5).

**The steering pieces** are the standard ones: seek, arrive (braking at
0.8 of the limit, with a linear zone near the target), pursuit with
interception (the first point on the predicted path he can reach in time,
worked out by rolling his own move step forward), evade, separation by
touch, marking as a goal-side point, and follow-the-leader.

**The move step:** speeding up is limited by the drive, slowing down by
braking, sideways by lateral acceleration (his turning circle). Speed is
capped by direction relative to facing, and the torso turns at a limited
rate. Contact removes the approaching velocity of any pair that touch, and
separates overlaps by projection over a few passes in `Who.all` order.

## 4. Keeping the header and the goal

This is the key risk: nothing forces the header any more. The design
keeps it in four ways, each a rational choice by a skilled player rather
than a script.

1. **The taker aims at the scorer.** The delivery is solved at the kick,
   from what the taker sees: a curling cross to where the scorer's run
   will take him, at a pace the scorer can meet at full effort. That is
   what a rehearsed corner is. Once kicked, the ball flies by physics
   (gravity, drag, a fixed curl).
2. **The scorer has the edge the set piece gives him.** He knows where the
   ball is going, so he reads it earlier than the others (his reaction to
   the kick is shorter), he times his move to the last moment, and he wins
   his push. His marker reacts a reaction late, after a feint that already
   cost him a step. All of these sit inside the fact-checked ranges.
3. **He heads it at the far corner from the keeper.** The header's
   direction is the scorer's choice (the story's aim). The keeper reacts a
   reaction late and is limited by his dive, so whether he gets there is
   physics.
4. **It's deterministic, and a test watches it.** The same build gives the
   same play every time, so a header that works keeps working until a
   tuning change breaks it. Then the plausibility test fails, and the slack
   tool (`sim/beats.roc`, a native run) says why: who touched first and by
   how many seconds, and how far the keeper fell short. That margin is
   reported every build, so a header that is close to failing is seen
   before it fails.

If tuning within the ranges can't hold it, the fallback is the taker's
skill: the delivery is re-aimed at the scorer's actual run, not his
predicted one. That stays a believable choice.

## 5. The celebration as a rendezvous

1. The scorer runs off toward the fans. Teammates `Join` him, pursuing his
   predicted place, and separation keeps anyone from overrunning another.
2. **The meeting place** is the line in front of the fans. Each man
   roughly knows his slot (the story's order), and each slot is a soft
   target he arrives at, not a mark he must hit.
3. **Arriving together.** Each man estimates when each teammate he can see
   will reach his slot, and paces himself to the latest of those times. A
   man who sees only the taker starts running; if he looks back and sees a
   teammate lagging, he slows. Looking back is a look (`Look` at the
   laggard), so it shows on screen as a head turn. Each sees the others a
   reaction late, so the line breathes as it forms.
4. Once at rest, they face the fans. When GOAL comes up, each jogs back,
   one after another.

## 6. The broadcast clock reads the play

The kick stays a story time, and the play's other moments (the header,
the goal) now emerge. The simulation reports its events (`Sim.events :
{ kick, header, goal, line_set }`, each a `Step`), and `Beats` reads those
instead of `Story.header_at` and `goal_at`. So the flight's slow motion,
the disbelief freeze, the director's cuts and GOAL all follow the real
goal. The dependency runs one way: the simulation imports `Story`, and
`Beats` imports the simulation's events.

**Replays are cut for now.** Later, a replay is the same tracks rendered
three times slower from a different camera, "rewinding the film", which
the tracks make easy.

**Precompute.** The span is about 23 s of Written time, from the walk-up
to the cut after GOAL: about 1,400 steps. The tracks are one flat
`List(F32)` (place, velocity, facing, footing for each player, plus the
ball), a top-level constant the compiler evaluates at build time. The
adversary measured about 1 s added to each `roc check` and a few hundred KB
of wasm. The list is flat because the wasm dev backend misplaces
relocations in constant records (roc-lang/roc#11419), and a flat list has
none. The checksum is dropped. If that bug shows on the page, a cheap
read-back of a few sampled places at the events goes into the graphics
line for `capture_frames` to compare.

**A missed aim fails tests, never the compiler.** A crash inside a baked
constant makes `roc test` run 0 tests, so the simulation never crashes on
a bad outcome: it reports it. `sim/beats.roc` runs the simulation outside
the constant, and `build_web.shale` runs it first and holds the test count
exactly.

## 7. Tests: plausibility, not timing

- The ball is kicked by the taker and headed by an attacker (the scorer,
  with the margin reported), and it crosses the goal line between the
  posts and under the bar.
- The goal lands within a loose band of today's (wall 11.8, give or take
  1.5 s), so the broadcast still reads.
- No two players overlap (radii summed, less 2 cm, after contact). No
  speed, acceleration or turn exceeds the player's limits, except contact
  and pushes, which are recorded and capped.
- Nobody is steered in the air.
- The line forms: six men within 0.5 m of their slots and nearly still,
  their arrival times spread over less than a second.
- The pieces, on small hand-made worlds: the reaction delay, arrive with
  no overshoot, interception of a constant-velocity target, the marking
  point, contact separation, and the rendezvous pace.

Each new test gets one planted fault, seen red once.

## 8. Slices: a rough cut first

1. **The rough cut, for an eye test.** The tracks, the move step,
   perception with its delay, and the simple behaviours for everyone in
   the live play: the jostle (`Wander`, `Mark`, `Hold`, separation,
   contact, the cued shoves), everyone attacking the ball in the air, and
   a crude walk to the line after the goal. The ball still flies its keyed
   path and the story's times still drive the broadcast, so a man may meet
   it imperfectly. The replays are cut. Only the no-overlap and limit tests
   come with it. **Steve eye-tests it.**
2. **The ball by physics.** The taker aims the delivery, the flight is
   physical, the scorer meets it, the header is aimed, and the keeper
   reacts and dives. `Beats` reads the simulation's events. The header and
   goal tests and the slack tool arrive. Eye test.
3. **The box in the air.** Moves timed to the last moment, the push just
   before the ball arrives, positioning for rebounds, and feints in the
   jostle. Eye test.
4. **The celebration as a rendezvous,** with pacing and looking back. The
   line test lands. Eye test.
5. **Looks as head turns,** from scanning.
6. **Later: the replays,** as the same tracks re-rendered.

## 9. The numbers

facts.md's values: top speed 8.5 m/s (centre-back 8.1, wide 8.8); drive
7.5 m/s²; braking 5 m/s²; backpedal 5.5 m/s; reaction 0.25 s; 2.3 s
between looks; run-up 3.5 m/s at the kick; a directed effort of 0.85 of
top speed; jog 3.0 and walk 1.4 m/s.

The rest have no source and stay **tuning** choices, judged by eye:
sidestep 3.5 m/s, lateral 6 m/s², torso turn 7 rad/s, radius 0.25 m,
personal space 0.9 m, marking offsets 0.6 and 0.3 m, the shove's reach
0.8 m and its kick 1.0 m/s, the contact cap, the feint's size and timing,
the scorer's head start on the read, the push's lead before the ball
arrives, and every test threshold.

## 10. What changed from revision 2, and why

- **Meets, rollouts toward exact beats, the beat report and the
  before/after timing tests are gone.** Steve wants emergence over precise
  timing. The plausibility tests replace them.
- **The marker's lateness emerges:** from the feint before the kick, his
  reaction time and the scorer's push.
- **Pushes in the air emerge** from an attacker's decision. The jostle's
  shoves stay cues.
- **The ball is physical, and `Beats` reads its events.** Revision 2's two
  ball passes and the planned contact are no longer needed, because the
  header happens where the head and the ball actually meet.
- **The checksum is dropped.** The flat list stays, because it costs
  nothing and avoids a known wasm bug.
- **The replays are cut,** which shortens the span and removes the
  slow-motion stride question.
- **Kept from the reviews:** unsteered airborne players, touch read in the
  present, projection contact, the flat list, Written time from the
  integer step, reaction kept in seconds, a crash-free simulation with a
  native guard, and no impossible states in the types.
