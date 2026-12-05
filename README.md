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

**Where it stands:** the skeleton. The pitch, its lines, the goal and its
net, the corner flag and the boards stand under a pale sky, and the
broadcast's clock runs its 57.17-second loop with the director's cuts on
time (the opening shots, the wide shot, the line-up camera, the fans and
the two replay cameras). No players, ball or broadcast graphics yet.

## The timing contract

[docs/BEATS.md](docs/BEATS.md) lists every beat with the second it lands
at on the broadcast's clock: the walk-up and the jostling, the kick with
the ball's flight two times slower, the header, the second of disbelief,
the celebration and the line-up, GOAL with its growing Ls, the score going
from 1-1 to 2-1, the stingers and the two replays three times slower. The
port holds to those times; `game/Broadcast.roc`'s tests hold the loop's
totals to them.

## Running it

The page needs WebGPU: Chrome or Edge, Safari 26, or Firefox 141 or later on
Windows (on Linux, only with `dom.webgpu.enabled` set). It has to be served
from `localhost` or `https://`. Space pauses and resumes the broadcast.

1. `git submodule update --init --recursive`
2. Install Rocco's pinned tools once, from `rocco-engine/`:
   `sh scripts/toolchain.sh install` and `sh scripts/toolchain.sh install-emsdk`.
3. Build the web host: `shale scripts/build_web_host.shale`. Run it again
   whenever the rocco-engine pin moves; `scripts/check_web_host.shale` holds
   the host to the pin.
4. Build the page: `shale scripts/build_web.shale` (it runs the game's tests
   first). It writes `build/web/`, a static folder.
5. Serve it: `shale scripts/serve.shale` serves `build/web` at
   <http://localhost:9420/>; `shale scripts/stop_serve.shale` stops it.

Rocco is the submodule `rocco-engine`, at the same commit of the
`walk/v0.17` branch of [showell/rocco-engine](https://github.com/showell/rocco-engine)
that [Safari Walk](https://github.com/showell/safari-walk) builds on: Rocco
v0.17.1 and a few commits of the fork's own. The game builds with Roc
`0.1.0_RC1` (`scripts/build_web.shale`'s `roc=`).

## Layout

The story stays readable at the top, as the JavaScript's does; a module that
only draws things ends in `Art`.

| Module | What it holds |
| --- | --- |
| `game/main.roc` | the Model (the broadcast's clock and pause), Space, and the Scene each step |
| `game/Story.roc` | the play's story: its times, the director's shots, the line-up, the announcer, the replays |
| `game/Broadcast.roc` | the broadcast's clock: the flight's stretch, the players' clock, and the live play and replays on the wall clock |
| `game/Director.roc` | the camera on air at each moment |
| `game/PitchArt.roc` | how the pitch looks: the grass, the lines, the goal and its net, the flag and the boards |

## Licence and credits

Rocco Soccer is under the Universal Permissive License (UPL), Version 1.0,
as Rocco is: see [LICENSE](LICENSE).

| Part | Source | Licence |
| --- | --- | --- |
| Rocco, the engine (the `rocco-engine` submodule) | [Rocco](https://github.com/Pixelsprout/rocco-engine), by Braeden Foster, through the fork [showell/rocco-engine](https://github.com/showell/rocco-engine) | UPL 1.0, Rocco's licence |
| The play, the broadcast and their timing | roc-js-interpreter's `canvas/corner/`, by the same hands as this repository | this repository's |
