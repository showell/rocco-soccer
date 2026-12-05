# The beats: the timing contract

The port plays the same corner kick as the JavaScript scene it comes from
(roc-js-interpreter's `canvas/corner/corner.js`, shown on the site as the
KavaScript soccer page), on the same clock. Each beat below lands at the
same second here as there, give or take a frame. The times are worked out
from the story at the top of `corner.js` and the functions under it
(`stretched`, `play`, `player_time`, `timeline`, `banner`, `overlay`,
`stinger_at`, `camera_at`), not measured off a page.

## Three clocks

- **Wall** (the broadcast's clock): seconds since the loop began. It runs
  0 to 57.17 and starts again. Every time in the tables is a wall time.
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
| 12.30 | Hands: ROC throw theirs up, CPP put theirs on their heads, still rooted. |
| 12.75 | The play goes on: the scorer runs off toward the corner flag, arms out; teammates follow, fists up; the defenders stand hands on hips. |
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
| 30.70 | The first stinger: red, gold and navy bands wipe across with a spinning ball and REPLAY; the picture under them holds still. |

## The replays (wall 31.25 to 57.17)

Each replay runs story 0.7 to 5.02 (the goal, plus 0.12, plus 0.3 of
lingering on the net) three times slower: 12.96 s each. A REPLAY badge
with the camera's name takes the score's place, blinking, and the clock
runs on beside it.

| Wall s | Beat |
| ---: | --- |
| 31.25 | The cut, under the navy band. Replay 1, FAR SIDE: from the far side of the box, high, the ball coming at us. |
| 31.25 | The analyst's pen: the scorer's run drawn on the grass behind him as a dashed yellow line (from story 0.9, wall 31.85), a yellow ring under him, a red ring under the marker he loses, and a dashed white line between them; it lifts once the ball is headed. |
| 32.75 | The kick. |
| 40.85 | The header. |
| 41.00 | HEADER strap with the header's speed in km/h, measured at a real pace. |
| 42.95 | In the net; lingers to 44.21. |
| 43.66 | The second stinger. |
| 44.21 | The cut. Replay 2, BEHIND THE GOAL: low behind the net off the far post, drifting across, between the scorer's head and the ball. |
| 45.71 | The kick. |
| 53.81 | The header. |
| 55.91 | In the net; lingers. |
| 57.17 | The loop ends; the walk-up starts again. |

## The stinger

1.1 s of wall clock, its cut at the middle. Three slanted bands, red
(196, 22, 30), gold (255, 198, 28) and navy (12, 22, 50), come in from the
left 0.07 apart; the navy covers the screen from 0.46 to 0.54 of the way
through, and they leave to the right, navy first. A ball spins in the
middle and REPLAY shows from 0.34 to 0.74. Under the bands the picture
stands still: the shot as the stinger began until the cover, then the
replay's first frame.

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
