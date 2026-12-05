# The beats: the timing contract

The port plays the same corner kick as the JavaScript scene it comes from
(roc-js-interpreter's `canvas/corner/corner.js`, shown on the site as the
KavaScript soccer page), on the same clock. Each beat below lands at the
same second here as there, give or take a frame. The times are worked out
from the story at the top of `corner.js` and the functions under it
(`stretched`, `play`, `player_time`, `timeline`, `banner`, `overlay`,
`stinger_at`, `camera_at`), not measured off a page.

What the players and the camera do in each beat is set by
[BEHAVIOR.md](BEHAVIOR.md), which wins where the two differ. It slows the
scene down and changes the camera before the kick and the celebration, so
the times here record the build as it stands and will move as the code
catches up; "Where BEHAVIOR.md changes this" below lists the rows it
changes.

## Three clocks

- **Wall** (the broadcast's clock): seconds since the loop began. It runs
  0 to 31.25 and starts again. Every time in the tables is a wall time.
- **Story**: the play's own seconds. The story is written from -7.2 (the
  walk-up) with the kick at 1.2, as at a real corner's pace. The ball's
  flight then plays twice as slowly (`flight_stretch` 2): a story time
  between the kick (1.2) and the goal (2.9) is stretched about the kick,
  and every time after the goal moves 1.7 s later. Live, wall = story + 7.2.
- **Players'**: the story's own until the ball goes in, then stopped for
  the disbelief beat (0.95 s: frozen 0.5, hands 0.45), then 0.95 behind the
  story. The players, the live camera, GOAL and the straps run on it; the
  ball, the net, the crowd and the score run on the story's.

## The live play (wall 0 to 31.25)

| Wall s | Beat |
| ---: | --- |
| 0.00 | Opens on the taker carrying the ball to the corner arc in both hands; camera low by the boards behind him, easing after him. Score bug up: 91:23, +7, ROC 1-1 CPP; the clock never stops, through the replays too. |
| 0.80 | CORNER strap fades in (ROC, 90+2'), out by 3.20. |
| 2.20 | The taker bends and sets the ball on the arc, then steps back. |
| 3.30 | Cut: tight on the box, drifting across the jostling (shoves and shirt pulls at 3.7, 4.2, 4.45, 3.9, 4.7, 5.0). |
| 5.30 | Cut: over the taker's shoulder as he waits, the box packed beyond him. |
| 6.45 | Cut: the wide shot from high behind the corner flag, settling from a little tighter on the taker over 1.1 s. |
| 6.50 | The taker starts his run-up. |
| 8.40 | The kick. The camera follows the ball (a short average of its path), leaning to the goal mouth and zooming in as it nears the box. |
| 8.70 | The decoy and his marker break for the near post (both jump at about 9.95, as the ball goes over). |
| 11.10 | The header: the scorer (red hair and beard) meets it with his forehead at the top of his jump, his marker a step behind and late. Tightest zoom here. |
| 11.30 | The keeper dives, late. |
| 11.80 | The ball is in the net, which bulges. |
| 11.80 | Disbelief: every player frozen as he was (the ball, net and crowd go on). |
| 12.30 | Hands: ROC throw theirs up, CPP put theirs on their hips, heads down, still rooted. |
| 12.75 | The play goes on: the attackers run to the taker at the corner flag, never back to the front of the goal or behind it; the defenders stand hands on hips. |
| 12.80 | Score bug: 1-1 turns to 2-1, the 2 flashing. |
| 13.00 | The camera eases off the ball onto the scorer's celebration over 1.8 s. |
| 18.05 | Cut: a low camera by the boards behind the goal line, in front of the fans, to watch the line form. |
| 19.65 | The line is set: six of ROC side by side in front of their fans, facing them. |
| 19.65 | Silence: 1.6 s with nothing new on screen. |
| 21.25 | GOAL comes up, its Ls growing one by one (to 20) over 3.6 s; the line breaks up and jogs back toward the halfway line, a man every 0.15 s; the camera rises a little and follows. |
| 24.85 | GOALLLL...! holds, with its "!". |
| 26.25 | GOAL fades over 0.6 s. |
| 27.35 | The scorer's strap: GOAL, ROC, No. 9, header, 90+2', for 3.2 s. |
| 28.45 | Cut: the fans in the end stand, ROC flags up and waving, the scorers jogging back below; the camera creeps along the tiers. |
| 31.25 | The loop ends, faded to black, and starts again on the walk-up. |

## Where BEHAVIOR.md changes this

- **The pace.** The scene is too rushed; the setup and the taker's survey
  grow most, so every time after them moves later and the loop grows past
  31.25 s.
- **The shots before the kick (0.00 to 6.45).** The scene opens in front of
  the goal on the jostle; then one camera is on the taker as he places the
  ball, stays on him as he backs off about six steps and surveys, and
  zooms out to hold every player. The over-the-shoulder cut goes.
- **The disbelief and the hands (11.80, 12.30).** No shared freeze and no
  hands up together: the scorer reacts first and takes the ball from the
  net, two attackers high-five, the rest follow each in his own time.
- **The line (19.65).** It forms by the taker near the corner flag, along
  the goal line in front of the fans, as the JavaScript scene has it; the
  scorer's route round behind the goal is gone.

## The replays, cut for now

The JavaScript scene follows the live play with two replays, three times
slower, each brought in by a stinger, to a loop of 57.17 s. They are cut
for now (Steve, 2026-12-05), so the loop is the live play alone, 31.25 s,
and starts again after the cut to the fans. They will come back as the
same tracks rendered from other cameras.

## The cast and the colours

- ROC, the scoring side: shirts and socks in the Roc logo's purple,
  0x612BDE, shorts off-white; their fans' second colour is the logo's
  light purple, 0x8257E5. (The source holds this purple; the port keeps
  it.)
- CPP: shirts and socks red (0.55, 0.03, 0.03), shorts near black.
- The keeper in his own kit with gloves.
- The scorer: red hair and beard, the only man on the pitch with either;
  fair skin (0.8, 0.58, 0.46), hair (0.58, 0.15, 0.03); shirt No. 9.
- Twelve players and a keeper: ROC's taker, scorer, decoy, far runner,
  screener and edge man; CPP's marker, decoy's marker, post man, two
  zonal markers and edge man.

## The pitch

Metres. x runs along the goal line (the goal's middle at 0, the corner flag
at x = 34), z out from the goal line into the pitch, the net behind it at
negative z. The ball sits on the arc at (33.55, 0.45); the header is aimed
at (-2.7, 0.55, -0.3) in the goal.
