# The beats: the timing contract

The port plays the same corner kick as the JavaScript scene it comes from
(roc-js-interpreter's `canvas/corner/corner.js`, shown on the site as the
KavaScript soccer page), on the same clock but for the setup. The setup
is 3 s longer here (BEHAVIOR.md's slower pace: the taker's walk-up and
step back slower, his survey 2.5 s), so each beat from the run-up on lands
3 s later here than there, give or take a frame. The times are worked out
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
  0 to 34.25 and starts again. Every time in the tables is a wall time.
- **Story**: the play's own seconds. The story is written from -10.2 (the
  walk-up) with the kick at 1.2, as at a real corner's pace. The ball's
  flight then plays twice as slowly (`flight_stretch` 2): a story time
  between the kick (1.2) and the goal (2.9) is stretched about the kick,
  and every time after the goal moves 1.7 s later. Live, wall = story + 10.2.
- **Players'**: the story's own until the ball goes in, then stopped for
  the disbelief beat (0.95 s: frozen 0.5, hands 0.45), then 0.95 behind the
  story. The players, the live camera, GOAL and the straps run on it; the
  ball, the net, the crowd and the score run on the story's.

## The live play (wall 0 to 34.25)

| Wall s | Beat |
| ---: | --- |
| 0.00 | Opens on the taker carrying the ball to the corner arc in both hands; camera low by the boards behind him, easing after him. Score bug up: 91:23, +7, ROC 1-1 CPP; the clock never stops, through the replays too. |
| 0.80 | CORNER strap fades in (ROC, 90+2'), out by 3.20. |
| 2.70 | The taker bends and sets the ball on the arc, then steps back. |
| 3.60 | Cut: tight on the box, drifting across the jostling (shoves and shirt pulls at 6.7, 6.9, 7.2, 7.45, 7.7, 8.0, the last four after the next cut). |
| 7.00 | Cut: over the taker's shoulder as he waits, the box packed beyond him. |
| 9.45 | Cut: the wide shot from high behind the corner flag, settling from a little tighter on the taker over 1.1 s. |
| 9.70 | The taker starts his run-up, after a survey of 2.5 s. |
| 11.40 | The kick. The camera follows the ball (a short average of its path), leaning to the goal mouth and zooming in as it nears the box. |
| 11.70 | The decoy and his marker break for the near post. |
| 14.10 | The header: the scorer (red hair and beard) meets it with his forehead at the top of his jump, his marker a step behind and late. Tightest zoom here. |
| 14.30 | The keeper dives, late. |
| 14.80 | The ball is in the net, which bulges. |
| 14.80 | Disbelief: every player's feet still where they were (the ball, net and crowd go on). The attackers react where they stand, each in his own time and over by 16.00: the scorer's hands up first (14.90), the far runner and the screener high-five, the decoy and the ROC edge man a fist each. |
| 15.30 | CPP put their hands on their hips, heads down, still rooted. |
| 15.75 | The play goes on: the attackers run to the taker at the corner flag, arms down until they are out of the penalty area (no celebrating in it), never back to the front of the goal or behind it; the defenders stand hands on hips. |
| 15.80 | Score bug: 1-1 turns to 2-1, the 2 flashing. |
| 16.00 | The camera eases off the ball onto the scorer's celebration over 1.8 s. |
| 16.90 | The keeper, down a second, gets to his knees and is on his feet by 18.30; the post man consoles him, a hand on his shoulder, then both walk out of the goal mouth. |
| 21.05 | Cut: a low camera by the boards behind the goal line, in front of the fans, to watch the line form. |
| 22.65 | The line is set: six of ROC side by side in front of their fans, facing them. |
| 22.65 | Silence: 1.6 s with nothing new on screen. |
| 24.25 | GOAL comes up, its Ls growing one by one (to 20) over 3.6 s; the line, still since 22.65, breaks up and jogs back up the near side toward the halfway line, a man every 0.15 s, wide of the penalty area, arms down; the camera rises a little and follows. |
| 27.85 | GOALLLL...! holds, with its "!". |
| 29.25 | GOAL fades over 0.6 s. |
| 30.35 | The scorer's strap: GOAL, ROC, No. 9, header, 90+2', for 3.2 s. |
| 31.45 | Cut: the fans in the end stand, ROC flags up and waving, the scorers jogging back below; the camera creeps along the tiers. |
| 34.25 | The loop ends, faded to black, and starts again on the walk-up. |

## Where BEHAVIOR.md changes this

- **The pace.** The scene is too rushed. The first step is in (3 s more
  for the setup and the survey, the loop now 34.25 s); later slices may
  slow other beats.
- **The shots before the kick (0.00 to 9.45).** The scene opens in front of
  the goal on the jostle; then one camera is on the taker as he places the
  ball, stays on him as he backs off about six steps and surveys, and
  zooms out to hold every player. The over-the-shoulder cut goes.
- **The disbelief and the hands (11.80, 12.30).** No shared freeze: the
  players' clock still stands still for the beat. The hands are in: the
  scorer reacts first, two attackers high-five, the rest follow each in
  his own time. Still to come: the scorer takes the ball from the net.
- **The line (19.65).** It forms by the taker near the corner flag, along
  the goal line in front of the fans, as the JavaScript scene has it; the
  scorer's route round behind the goal is gone.

## The replays, cut for now

The JavaScript scene follows the live play with two replays, three times
slower, each brought in by a stinger, to a loop of 57.17 s. They are cut
for now (Steve, 2026-12-05), so the loop is the live play alone, 34.25 s,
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
- Every man looks his own (`game/Looks.roc`, the one table): one of three
  skin shades, bald or with hair (a crop or an afro), 0.94 to 1.06 of the
  average height, and his shirt number on his back. On each side no two men
  share a shade and a head of hair.
- Twelve players and a keeper: ROC's taker, scorer, decoy, far runner,
  screener and edge man; CPP's marker, decoy's marker, post man, two
  zonal markers and edge man.

## The pitch

Metres. x runs along the goal line (the goal's middle at 0, the corner flag
at x = 34), z out from the goal line into the pitch, the net behind it at
negative z. The ball sits on the arc at (33.55, 0.45); the header is aimed
at (-2.7, 0.55, -0.3) in the goal.
