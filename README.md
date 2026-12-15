# Rocco Soccer

A corner kick shown as a TV broadcast, built on
[Rocco](https://github.com/Pixelsprout/rocco-engine), Braeden Foster's 3D
engine whose games are written in Roc. It is a port of the corner-kick
scene in [roc-js-interpreter](https://github.com/showell/roc-js-interpreter)
(`canvas/corner/`, plain JavaScript and its KavaScript twin, drawing
flat-shaded polygons on a canvas): the same play, the same broadcast and
the same timing. The port need not match it pixel for pixel. Later rounds
aim at more realistic-looking players and better physics, so the story,
the clock, the director and the looks are kept apart, each free to grow.

The code was written by AI agents (Claude), under Steve Howell's supervision.

**Its roots:** the scene began as a KavaScript demo, the corner kick that
shows off KavaScript (a typed JavaScript) in roc-js-interpreter's canvas
demos. This port keeps that scene's story and timing, but it now mostly has
its own physics: the players and the ball are simulated here, not replayed
from the JavaScript scene's paths. **The instant replay is meant to come
back:** it is turned off only until the physics is refined a bit more, and
turning it on again is the plan.

**Where it stands:** the live play, 34.25 seconds, is ported, and its
players are now simulated (the awareness design, in `game/Sim.roc` and
`game/Mind.roc`): each perceives the ball and his three nearest a reaction
late, reads the delivery's flight seconds ahead, decides an intent and
moves within his body's limits. The attackers feint before the kick; in
the air the men who can reach the ball go for it at the last moment, push
a man in their way and jump only for a ball within reach, and the rest
take up second-ball spots. The story's paths still place the jostle and
the line, and the ball still flies its keyed path. It
has the walk-up, the jostling in the box, the kick, the header, the disbelief, the
celebration, the line-up, GOAL, the scorer's strap and the fans, with the
score bug and the director's cuts on time. The JavaScript scene's two
replays are cut for now (Steve, 2026-12-05), so the loop is the live play
alone.

**The broadcast's graphics** (GOAL, the score bug, the straps, the fade at
the loop's ends) are drawn by the page on a 2D canvas over Rocco's, because
Rocco's UI has one upright font with no italic, no outline and no slanted
shapes. The game decides all of it, its colours included: `game/Overlay.roc`
works out what shows and how strongly. The game logs one `palette` line
when it starts (the picture's size and the colours) and one `gfx` line
each step, both `name=value` fields; the page takes them out of the
console and only draws them. It holds the layout (where each graphic sits,
its letters' sizes) and no times, colours or field order of its own, and
`scripts/build_web.shale` checks that every name it reads is one the game
writes.

## The timing contract

[docs/BEATS.md](docs/BEATS.md) lists every beat with the second it lands
at on the broadcast's clock: the walk-up and the jostling, the kick with
the ball's flight two times slower, the header, the second of disbelief,
the celebration and the line-up, GOAL with its growing Ls, the score going
from 1-1 to 2-1. The
port holds to those times; `game/Broadcast.roc`'s tests hold the loop's
totals to them.

## The behavior contract

[docs/BEHAVIOR.md](docs/BEHAVIOR.md) says what every player and the camera
do in each beat and why, with a numbered list a reviewer checks frames
against. It wins over BEATS.md where they differ: it slows the scene down,
reworks the camera before the kick, and sends the attackers after the goal
to the taker at the corner, never back in front of the goal.

## Players who notice each other: the awareness research

The next step past directed beats is behavior that emerges: each player
looks around, sees the ball and the others, and picks his own move, so the
play reads as believable without a script timing every body. The real
question is how to make it easy for agents to produce believable behavior.
[docs/awareness/](docs/awareness/) holds that work. Its
[design.md](docs/awareness/design.md) (revision 3) gives the model, the
types, the slices and plausibility tests in place of timing tests.
[facts.md](docs/awareness/facts.md) checks the design's numbers against
published studies. [adversary.md](docs/awareness/adversary.md) and
[rough-cut-review.md](docs/awareness/rough-cut-review.md) are the reviews
that shaped revision 3. Its rough cut and the Intent on a predicted
flight are built; the later slices are not.

## Running it

The page needs WebGPU: Chrome or Edge, Safari 26, or Firefox 141 or later on
Windows (on Linux, only with `dom.webgpu.enabled` set). It has to be served
from `localhost` or `https://`. Space pauses and resumes the broadcast.
While it is paused, the left and right arrows step back and on a frame (ten
with shift), wrapping round the loop. A counter in the bottom right corner
always shows the frame on air, 0 to 2054 at 60 a second from the loop's
start (`Broadcast.frame_at`), and says "paused" while it is.

1. `git submodule update --init --recursive`
2. Install Rocco's pinned tools once, from `rocco-engine/`:
   `sh scripts/toolchain.sh install` and `sh scripts/toolchain.sh install-emsdk`.
3. Get the web host. While the pin is Safari Walk's, copy its checkout's six
   stamped host files (`host.o`, `index.html`, `index.js`,
   `reference.wasm`, `rocco.js` and the stamp `built-from`, from
   `rocco-engine/platform/targets/wasm32/`) into the same folder here;
   building it, `shale scripts/build_web_host.shale`, takes over ten minutes
   on a two-core box. `scripts/check_web_host.shale` holds the host to the
   pin either way.
4. Build the page: `shale scripts/build_web.shale` (it runs the game's tests
   first). It writes `build/web/`, a static folder.
5. Serve it: `shale scripts/serve.shale` serves `build/web` at
   <http://localhost:9420/>; `shale scripts/stop_serve.shale` stops it.

`shale scripts/capture_frames.shale label=NAME` loads the page in headless
Firefox with WebGPU forced on and saves a frame, with the graphics over it,
as the game's own clock passes each beat of `beats=` (seconds and names,
`docs/BEATS.md`'s), into `build:shots/rocco-soccer/`. It reads the clock
from the game's graphics line, so on this box's software rendering, about a
frame a second, each frame still lands on its beat; it prints the game's
wall time at each.

Rocco is the submodule `rocco-engine`, at the same commit of the
`walk/v0.17` branch of [showell/rocco-engine](https://github.com/showell/rocco-engine)
that [Safari Walk](https://github.com/showell/safari-walk) builds on: Rocco
v0.17.1 and a few commits of the fork's own. The game builds with Roc
`0.1.0_RC1`, the pin in `roc-version`, which every script reads.

## Publishing

`shale scripts/build_publish.shale` builds the page from a clean checkout
into `~/build/scratch/rocco-soccer/publish/`, a self-contained folder for
the site to copy in whole: the page's files with zstd and gzip copies of
the wasm and its loader, and a PROVENANCE naming this repository's commit
and the engine pin. Every URL in it is relative and it loads nothing from
anywhere else, so it works under COOP same-origin and COEP require-corp.

## Layout

The story stays readable at the top, as the JavaScript's does; a module that
only draws things ends in `Art`.

| Module | What it holds |
| --- | --- |
| `game/main.roc` | the Model (the broadcast's clock and pause), Space and the arrows' frame steps, the graphics' line each step, and the Scene |
| `game/Story.roc` | the play's story: its times, the director's shots, the line-up, the announcer, the score bug, the straps, the ball's flight, the replays |
| `game/Who.roc` | who each player is, a closed set: every name in the story is checked by the compiler |
| `game/Looks.roc` | how each player looks, the one table: skin shade, hair, height and shirt number |
| `game/Squads.roc` | the players: who each is (side, kit, look, body), his role (Kicker, Attacker, Defender with his mark, Goalie), his path, his jumps, and the shoves |
| `game/Written.roc`, `game/StoryTime.roc`, `game/PlayersTime.roc`, `game/WallTime.roc` | a type for each clock: the story as written, the story stretched for the flight, the players' clock, and the broadcast's wall clock |
| `game/Beats.roc` | the one place a time crosses between clocks: the flight's stretch, the players' clock stood still for the disbelief beat, and the beats on both clocks |
| `game/Broadcast.roc` | the broadcast's clock: the live play on the wall clock, round and round |
| `game/Play.roc` | the story read once: the players with their times stretched, their names resolved and the line-up's jog back |
| `game/Path.roc` | the paths' curve through their keys |
| `game/Sim.roc` | the players simulated, the awareness design's rough cut: each step, every player perceives, decides and moves within his limits, and bodies that touch are kept apart; baked into one flat list of floats when the game is built; and its plausibility tests |
| `game/Mind.roc` | a player's mind in the simulation: his plan for the ball in the air, made once from its predicted flight, and his intent each step (follow his path, feint, mark, hold, go for the ball, a second-ball spot, join the celebration), from his role, the play's phase and what he saw a reaction ago; his jump and his push |
| `game/Flight.roc` | the corner's delivery: its shape, and where the players expect the ball seconds ahead |
| `game/Steer.roc` | the steering pieces and the move step, held to the body's limits, and the contact between bodies |
| `game/Tracks.roc` | how the simulated tracks are laid out in their flat list |
| `game/Runs.roc` | where each player is: his simulated track, played back on the players' clock |
| `game/Gait.roc` | the run's stride clock and the feet set down on it |
| `game/Pose.roc` | a player's state and his pose: the run, the keeper's crouch and dive |
| `game/Actions.roc` | the story's actions in a pose: the walk-up, the kick, the jumps and the header |
| `game/Moves.roc` | the pose's contact and feeling: shirt pulls, shoves, the celebration, the dismay, the disbelief, the eyes on the ball |
| `game/Body.roc` | a player's body measures, carried by each player and made to his height, which the rig, the moves and the drawn body read |
| `game/Rig.roc` | the skeleton: the pose's type and where its joints are |
| `game/Pitch.roc` | the pitch and the physics, drawing nothing: gravity, the ball's size, the goal and its net's shape |
| `game/Ball.roc` | the ball: carried, set down, the delivery, the header's contact and the net |
| `game/Director.roc` | the camera on air at each moment: in front of the goal on the jostle, then one corner camera from the taker's placing to the line-up; its tests hold the ball and the players in the frame and the moves smooth |
| `game/Framing.roc` | where a point of the pitch lands in the 16:9 picture through a camera |
| `game/Teams.roc` | the sides' colours, on the screen and in the kit, the one home for them |
| `game/Overlay.roc` | the broadcast's graphics: what shows when; its tests hold every row of docs/BEATS.md a frame either side |
| `game/GraphicsLine.roc` | the graphics as the named lines the page draws, the one place the names are written |
| `game/Parts.roc` | a piece of the picture, a primitive set down, and its builders |
| `game/PlayerArt.roc` | how the players look: the body on the rig, the kits, the hair, the shirt numbers |
| `game/PitchArt.roc` | how the pitch looks: the grass, the lines, the goal's frame, the flag and the boards |
| `game/NetArt.roc` | how the net looks, bulging where the ball strikes it |
| `game/StandArt.roc` | how the stands look: the tiers, the crowd and the fans' flags |
| `game/web/index.html` | the page: Rocco's, letterboxed at 16:9, with the graphics' canvas over it |

## Licence and credits

Rocco Soccer is under the Universal Permissive License (UPL), Version 1.0,
as Rocco is: see [LICENSE](LICENSE).

| Part | Source | Licence |
| --- | --- | --- |
| Rocco, the engine (the `rocco-engine` submodule) | [Rocco](https://github.com/Pixelsprout/rocco-engine), by Braeden Foster, through the fork [showell/rocco-engine](https://github.com/showell/rocco-engine) | UPL 1.0, Rocco's licence |
| The play, the broadcast and their timing | roc-js-interpreter's `canvas/corner/`, by the same hands as this repository | this repository's |
