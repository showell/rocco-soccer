# Adversarial review: "Players who notice each other"

I reviewed design.md cold. I read the design, docs/BEATS.md, the note's reply
thread, roc-notes and the style guide, and the current `Gait.roc`, `Play.roc`
and `Ball.roc`. I didn't read the JavaScript scene's motion code.

**What I measured** (RC1, `tools:roc-linux_x86_64-0.1.0_RC1/roc`, a probe in
`/tmp/claude-1000/bake/`). The probe stands in for the sim's work: 13 bodies
and 1,720 steps. Each body steers on a 15-step-delayed snapshot of four others
using sqrt and divides, then the step checks 78 contact pairs, and the history
is `List(List({position, velocity, facing}))` built by `List.append`.

| What | Result |
| --- | --- |
| `roc check`, tracks as a top-level constant vs seeded at run time | 0.86-1.26 s vs 0.29 s, so compile-time evaluation adds about 0.6-1 s |
| Native binary, `--opt=speed`, tracks read by a run-time index | 733,560 B baked vs 49,136 B live: +684 KB for 537 KB of floats (1.27x) |
| Same, `--opt=dev` | 2,994,000 B vs 2,299,112 B: +695 KB |
| Running the sim at run time | 3 ms (speed), 50 ms (dev) |
| Checksum (F32 sum, shortest repr) | 469503.2 from the compile-time evaluator, the dev backend and LLVM alike, bit for bit on this workload |
| A `crash` inside a constant | `roc check`, `roc test` and `roc build` all print "✗ compile time crash" with the message, and exit 1. `roc test` then runs 0 tests. `roc build` still says "successfully building" and leaves a binary. |
| `Sim.checksum(tracks)` when nothing reads the tracks at run time | Folded to a constant string: the binary was 23 KB, and the tracks weren't in it |

The page today is a 2,687,443 B wasm built by `roc build --target=wasm32` with
no `--opt`, so on the wasm dev backend.

---

## Findings, ranked

### 1. The sim steers players who are in the air (§0.1, §2 Move, §3)

Height lives in `Actions`, so the flat sim doesn't know when the scorer has
left the ground. The planner re-solves its Hermite curve every step right up
to `header_at`. A jump to header height lasts about 0.3-0.4 s on the Written
clock. For those steps the planner bends his horizontal velocity, by up to
`lateral`, to close the last few cm. On screen he swerves in mid-air at the
tightest zoom, and in replay 2 that plays 6x slower (3x replay times the 2x
flight). The same goes for the decoy and his marker, who jump at 9.95 wall,
and for contact while airborne. The keeper's dive is worse: `Runs`' 1.9 m
sideways is added on top of a track that still has him at his push-off spot.
After the dive, the sim's keeper and the drawn keeper are 1.9 m apart, and
contact, perception and the celebration all use the wrong one.

**Fix.** Feed the sim the jump and dive windows as a per-player
`Airborne({ until : Step })`. While airborne, a player has no steering and
keeps a ballistic horizontal velocity, though contact still applies. The
header's meet becomes the **take-off**: a place and a velocity at
`header_at - rise`, chosen so the ballistic flight carries the forehead to
the contact point. The dive's sideways travel moves into the track as a
directed burst, so the sim owns the keeper's ground place throughout.

### 2. The page's checksum proves nothing, and the baked constant meets a known wasm bug (§5 Determinism)

The design has the page log the tracks' checksum at start-up and has
`capture_frames` compare it with the expect's. But a function of a
compile-time constant is itself a compile-time constant. My first probe
folded `checksum(tracks)` into a string, and the 537 KB of tracks never
reached the binary. The page would print the compiler's number whatever the
shipped data held. That matters because of roc-notes, "Linking": the wasm dev
backend writes a constant record's relocations out of offset order when field
order and layout order differ (roc-lang/roc#11419). `List(Snapshot)` is a
list of lists, so it is full of relocated pointers, and `Tracks.all` will
likely be wrapped in a record. That is exactly the shape that bug corrupts.

**Fix.**
- Store the tracks as one flat `List(F32)`, indexed
  `(step * 13 + who) * fields + field`. It has no inner lists, no records and
  no pointers to relocate, and it saves the 1.27x overhead I measured.
- Have the page compute its checksum over an index the compiler can't see,
  such as a stride taken from a host input.
- Better still, have `capture_frames` read back sampled positions at the
  beats and compare them with the expect's values.

### 3. Contact contradicts the property tests and doesn't stop overlaps (§2 Move 5, §2 Steer, §6 Properties)

- **The acceleration property fails on the first bump.** Contact changes
  velocities instantly, but the properties allow an over-limit acceleration
  only "at a listed shove". Either contact breaks the limits or the property
  fails.
- **Contact only removes the approaching velocity.** It never pushes
  positions apart. A pair that is already overlapping (after a shove's kick,
  a directed player who doesn't yield, or a three-body pile where a single
  pairwise pass in `Who.all` order doesn't converge) stays overlapped. The
  "within 2 cm" property then fails on most builds.
- **Separation reads stale positions from too few people.** It uses only the
  three men picked at the last look, up to 1.5 s old (A21), at positions a
  reaction (0.25 s) behind. At 3 m/s that is 0.75 m of error inside a 0.9 m
  personal space. A fourth man closing in isn't separated from at all. Two
  men each separating from the other's old place push in anti-phase, a jitter
  with a period of about twice the reaction time, which the box camera at
  3.30 shows.

**Fix.**
- Touch isn't sight. Separation and contact use current positions of
  everyone within arm's reach.
- Contact also corrects positions by projection, iterated a fixed number of
  times in `Who.all` order.
- The property names contact as an allowed impulse, with a cap.
- Delayed perception stays for intent, marking and pursuit.

### 4. Beats: the planner's arithmetic doesn't model the body it plans for, so tuning is trial and error (§3, §3 "When he can't")

- **`t_need` underestimates.** It is a straight-line sprint in closed form:
  drive, cruise, brake. The move step also caps speed by facing (backpedal and
  sidestep at 3.5 m/s), limits turning, and turns the torso at 7 rad/s. The
  scorer's feint goes out, then cuts back in, which means a reversal: about
  0.45 s of torso turn plus braking from about 3 m/s at 7 m/s² (0.43 s).
  `t_need` sees none of that, so the go check passes, he leaves too late, and
  `MissedBeat` fires mid-run. You learn that from a build.
- **The Hermite re-solve doesn't converge under the limits.** With T left,
  closing an error e needs about 6e/T² of acceleration. In the last 0.1 s a
  5 cm residual needs about 30 m/s², so the limits clip it, and a 3 cm
  tolerance isn't met "in the limit". There is also nothing for an early
  arrival: no rule makes him wait and no error is raised.
- **A miss reports only the first beat.** `crash` stops the evaluation, so
  `roc test` then runs 0 tests (measured). Each tuning round shows one miss
  and hides every other result.
- **Directing the body doesn't direct the foot.** "The plant foot beside the
  ball within 3 cm at the kick" depends on `Gait`'s stride phase. That phase
  is the distance summed over the whole run-up, so any change to the taker's
  track moves which foot is down at the kick. The scorer's take-off foot has
  the same problem.
- **The free players' timed beats have no failure mode at all.** The shoves
  (3.7, 4.2, 4.45, 3.9, 4.7, 5.0 wall), the grabs, and the decoy's marker
  jumping beside the decoy at 9.95 all have none. If the pusher is 4 m away
  0.6 s before his cue, the design doesn't say whether the kick still lands
  (a push from a distance) or the beat is dropped.

**Fix.**
- Compute `t_need` by rolling the real move step forward for that one body,
  with nobody else in the world. It is cheap: the whole sim ran in 3 ms
  natively, and a rollout is needed only near the go time.
- Plan to a point A45 ahead of the meet, or switch to a terminal arrive with
  a linear zone, so the last steps aren't asked for the impossible.
- Make `Sim.run` collect every miss, the soft beats included, into one
  report. A native `sim/beats.roc` should print each beat's slack (positive
  is spare time), and the constant should `crash` with that whole table.
- Direct the taker's and the scorer's stride phase: warp `Gait`'s phase over
  the last stride so the right foot is down at the kick and at take-off.
- Give every cue a reach check like a meet's.

### 5. Half the "before" tests can't fail, and the beat column mixes three clocks (§6)

One frame is 1/60 s of the players' clock. Inside the flight that is 1/120 s
of Written time, half a sim step, so the before and after cells test the
Hermite interpolation, not the sim. "Header before: under 0.2 m from the meet
place" at 4.5 m/s, one frame early, is 3.75 cm: always true. No row checks
that a directed player wasn't **early**. A taker who reaches the set-down
spot 1 s early and stands waiting passes every test. The beat column also
gives wall times (8.40, 11.10, 19.65), the planner works on Written times
(the header is 2.55 Written), and §5 starts the span at -7.2 on the story
clock.

**Fix.**
- Add a "not early" side to every meet: half a second before, he is still at
  least `speed * 0.4` away.
- Write each beat's time on the clock it is tested on, converted by `Beats`
  only.
- Snap every beat to an integer step (`Step : U64`, with `Written` derived
  from it), so "at" is a sample and never an interpolation.

### 6. "Posed head within 5 cm of the planned contact" can be a visible miss (§0.2, §6 Header)

`Ball.contact` today is the posed forehead: head middle, plus a ball's width
along the gaze, rotated by the pose's turn. The pose reads facing and
acceleration from the track. The sim sets facing by `Look` with a limited
turn, so a 20° error at a 15-20 cm forward head offset is already 5-7 cm. In
the tightest live shot, and in replay 2's "between the scorer's head and the
ball" at 6x slow motion, a 5 cm gap or a ball sunk into the face shows.

**Fix.** Run two passes, without iterating:
1. Simulate with the flight solved to the planned contact.
2. Pose the scorer from the tracks.
3. Re-solve only the drawn ball's flight, `BallFlight` for drawing, to the
   actual posed forehead.

The defenders perceived a ball that was off by at most a few cm, which
changes nothing for them. Also direct the scorer's facing in his last meet
(`arrive` carries a facing). Hold the drawn contact at under 1 mm, as
`Ball.roc`'s expect does today.

### 7. Slow motion: the track is fine for position but steps in acceleration (§5 "How the page plays them")

Positions interpolated with Hermite are smooth at any rate, so nothing needs
simulating at a different rate. But "acceleration is the difference of the
two velocities" is constant over each sim step. Live in the flight a step is
2 frames. In the replays it is 6 frames during the flight (3x times the 2x
stretch) and 3 frames elsewhere. Anything `Pose` leans on acceleration steps
10 times a second in the header's replay. Contact impulses also put velocity
kinks into the Hermite segments.

**Fix.** Interpolate acceleration linearly between central differences, or
store it, or let `Pose` filter it over about 0.1 s. Store a 120 Hz window
around the kick-to-header span if frames show wobble there. Nothing else
needs a second rate.

### 8. Determinism: the real risk isn't where §5 puts it (§5)

- **What I measured.** The compile-time evaluator, the x86 dev backend and
  LLVM `--opt=speed` gave bit-identical F32 results over 1,720 steps of sqrt,
  divides and sums. LLVM fused no multiply-adds. Wasm's f32 ops are IEEE with
  no fused forms, and its sqrt is correctly rounded. Once the tracks are
  baked, though, **the browser never computes them**. One implementation does
  the work: the compiler's evaluator, which also runs `roc test`. So native
  vs wasm doesn't matter. What matters is finding 2: whether the data
  survives the wasm packaging.
- **The no-trigonometry claim is false and also unnecessary.** Perception
  reads `BallFlight`, which uses `Ease.exp` and `F32.sin` (`Ball.ball_at`).
  Drop the claim, or restrict it to "if the tracks are ever computed at run
  time".
- **Time stepping.** Compute Written as `start + step / 60` from the integer
  step, never by summing `dt`. The style guide's "a stepped float stays an
  accumulation" rule then says to keep it that way.
- **`reaction_steps : U64` is tied to A60.** The design's own 1/120 check
  would silently halve every reaction to 0.125 s and compare two different
  sims. Store the reaction in seconds and derive the steps.
- **`written_at(players_time(w)) == w` won't hold exactly** for offsets like
  1.2, which F32 can't represent. State a tolerance, as the style guide asks,
  or make it exact by snapping to steps (finding 5).

### 9. Budgets: the cost is small, and the 540 KB estimate is low (§5)

Compile-time evaluation adds about 1 s, and it is paid by **every**
`roc check`, `roc test` and build of anything that imports `Tracks`. That
includes every agent's edit loop. Nested lists cost 1.27x the payload,
about 690 KB, against today's 2.69 MB wasm (+26%). A flat `List(F32)` brings
it to about 537 KB, and I16 centimetres to about 270 KB. The history's
`List.append` stays in place only if `World.history` is never shared while
appending. `Perception.of(world, mover)`, called 13 times per step with the
whole world, must not keep a reference across the append. Otherwise each step
copies the outer list, which is quadratic: about 1.5M refcount bumps,
invisible natively and slow in the evaluator. A heap probe on the dev ladder
would show it.

### 10. Types: impossible states that remain (§1)

- **`Seen.side` breaks the design's own rule.** §1 derives side from the role
  "so the two can't disagree", but `Seen` stores `side` next to `who`. Drop it
  and derive it.
- **`Screens(Who)`** can only ever hold the goalie, so the payload is a state
  that is either redundant or wrong. Make it `Screens`.
- **`SeenBall`** allows `Still` with a velocity and `Carried(Goalie)`. Use
  `[Carried, Still(Vec3), Flying({ position, velocity })]`. Only the taker
  carries.
- **`Mover` duplicates position, velocity and facing** with the history's
  last snapshot, so the two can disagree. `Mover` should hold only the mind
  (intent, look, tracked). The body lives in the snapshot.
- **`Intent` allows a `Meet` for any player**, through any cue, but the
  planner and `MissedBeat` exist only for the directed three. A directed
  player's meet *list* has no home in `Mover` or `World`. Split the two:
  `Mover.plan : [Free, Directed(List(Meet))]`, with `Meet` outside `Intent`.
- **`Mark({ man })` and the role's `Marks(Who)`** are two sources for the
  same man. `Perception.subject`, stored separately from the intent, is a
  third. Derive the subject from the intent with a function.
- **Lists that allow impossible contents.** `Follow({ leader })` allows
  himself and cycles. `Look.AtMan(Who)` allows himself. `tracked` and
  `nearest : List` allow 0-12 entries and himself. `FollowPath(List(Path.Key))`
  allows an empty list, on the players' clock inside a Written sim.
  `scan_every = 0` divides by zero.
- **`Ground` is used for both places and velocities**, so place + velocity
  type-checks without a `dt`. That cuts against the opaque `Speed` and
  `Acceleration` units next to it. Split it into `Place` and `Velocity`, with
  `Velocity.over(Seconds) -> Offset`.
- **`Meet.effort : F32`** is a bare float. It is a ratio, so it goes in the
  bare-floats table, or becomes a `Fraction`.
- **The Decide table** has columns Jostle, Flight and Celebration..., but
  `Phase` has seven tags. `WalkUp` and `RunUp` have no row, so "exhaustive"
  is untested.

### 11. The celebration's control laws are fragile (§4)

Five followers, each running a delayed position gain (1.5/s with a 0.25 s
lag) on the man ahead, are a classic string-unstable chain. Overshoot grows
down the file, and the tail can overshoot his slot by more than 0.1 m or
bump the man ahead just before 19.65. "Arrive" with `sqrt(2·braking·d)`
under semi-implicit Euler chatters around d = 0, because the profile's slope
is infinite there. The no-crossings argument holds for straight-line travel,
but the men don't travel straight: they converge on the scorer, then form a
file. The file order also changes with any tuning of the jostle, so frames
churn from build to build.

**Fix.**
- Followers follow only during the jog. Once the leader has stopped, each
  arrives at his own slot, which is a story fact.
- Arrive brakes at 0.8 of the limit, with a linear zone near the target.
- See open question 1 below.

### 12. Slices: two don't land looking right, and slice 1 measures the wrong load (§7)

- **Slice 1** measures compile time on `FollowPath` only. That is a fraction
  of the full slice's work: no nearest search, no interception walks, no
  planner rollouts. Size is fixed by the snapshot's shape, so the size
  measurement is valid. For cost, run a stand-in of the full step like my
  probe, which already says about 1 s. Also, `FollowPath` under the limits
  cuts corners, so a marker lags his man. "The scene is the same" needs a
  test that each free player stays within, say, 0.3 m of his keyed path.
- **Slice 2** hands everyone back to his keyed path "at the run-up", from
  wherever the jostle left him. The scorer stays keyed while his marker now
  isn't. "A step behind and late", the pen's red ring and dashed line, and
  the shoves inside the box camera's frame at 3.30 all depend on where
  people are, and none is tested in slice 2. Add a handover check (within X
  of the keyed path at the run-up). Add a framing test: each shove's pair
  inside the box camera's view at its time, and the marker in the header's
  frame.
- **Slice 3** discovers finding 1 (airborne players) for the first time.
  Bring the `Airborne` window into slice 2 for the jump at 9.95.

---

## The five open questions

1. **The line's order.** I'd keep the story's order. A computed order flips
   whenever the jostle is retuned, so the frames at 18.05-21.25 churn and
   the scorer's place in the camera's line wanders. Use least travel only to
   pick who leads.
2. **Bake by the compiler or a generated file.** Bake by the compiler. My
   measurement is about 1 s of `roc check` and +0.54-0.69 MB. Store it as a
   flat `List(F32)` (finding 2), and verify the shipped data from the page,
   not with a folded checksum. A generated file buys nothing at this cost.
3. **The marker: emerge or direct.** Let it emerge, but give it one tuning
   round within the fact-checked ranges, measured by the slack table
   (finding 4). If it isn't held then, direct him. It is the beat the pen
   draws in replay 1, so it can't be flaky.
4. **The slow-motion stride.** A sprint's stride at half the rate, as the
   design leans, with acceleration smoothed (finding 7) so the lean doesn't
   step.
5. **The shoves.** Keep them as cues, but give each cue a build-failing
   reach check and a camera-framing test (findings 4 and 12). Today a missed
   shove fails silently.
