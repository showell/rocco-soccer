# The corner kick as players play it: the behavior contract

This document says what every player and the camera do in each beat of
the corner kick, and why. Coding agents implement it, and a reviewer checks
frames against it. The owner decided every rule here; where the code or
another document disagrees, this document wins and the code is what has to
change.

It names behavior, not seconds. [BEATS.md](BEATS.md) records the clock the
build plays on today; the times below are rough guides to proportion and
order. The owner's verdict on the current scene is that "the whole scene
feels too rushed", so the pace is slower than today's throughout, and a
player's timing comes from what he sees and decides, not from a script.

Places are pitch metres, as in BEATS.md: x along the goal line (the goal's
middle at 0, the near post about 3.7, the far post about -3.7, the corner
flag at 34), z out from the goal line (the six-yard line 5.5, the penalty
spot 11, the box's edge 16.5).

## The cast

| Side | Player | His job at this corner |
| --- | --- | --- |
| ROC | Taker | takes the corner from the near-side arc |
| ROC | Scorer (No. 9, red hair and beard) | attacks the ball and heads it in |
| ROC | Decoy | runs to the near post and drags his marker with him |
| ROC | Far runner | sets the pick on the scorer's marker, then attacks the far post |
| ROC | Screener | stands on the keeper's toes |
| ROC | ROC edge man | stays at the edge of the box for the clearance |
| CPP | Marker | marks the scorer, man to man |
| CPP | Decoy's marker | marks the decoy, man to man |
| CPP | Post man | holds the near post |
| CPP | Zonal A, Zonal B | hold their zones: the near corner of the six-yard box and the middle of the six-yard line |
| CPP | CPP edge man | marks the ROC edge man at the edge of the box, near the D |
| CPP | Keeper | holds his line and claims what he can |

The defence is a hybrid, as most are. In the owner's words: "The true
zonal defenders stay more in their zone, while most other players mark a
man." The zonal men and the post man defend space; the marker, the
decoy's marker and the CPP edge man each defend a man.

## Rules for every body, all the time

1. **A man goes face first.** A man moving more than two steps turns toward
   where he is going and walks or runs that way; he backpedals or
   sidesteps only a step or two. There are two exceptions. A man watching
   the ball come toward him who has to move backward to reach the best spot
   backs up with his eyes on the ball. The taker backs away from the ball
   about six steps before his run-up, facing it.
2. **A man sets off forward.** Apart from those two exceptions, nobody sets
   off walking backward.
3. **Facing is his own decision.** A player decides where his body faces
   and turns it at a human rate; it is never worked out from his velocity.
   Nobody turns more than about 90 degrees in a tenth of a second unless he
   is in the air for the ball.
4. **The head follows the ball.** In the owner's words: "Players almost
   always watch the ball as it's moving. They can twist their head to watch
   the ball to a certain degree." The head turns up to about 70 degrees off
   the chest either way; past that the shoulders and then the body turn
   too. Before the kick, while the ball is still, a head may be on the
   taker, on his man or surveying his zone. Once the ball is dead, the head
   goes where the body goes.
5. **Nobody stands flat-footed near the box** for more than about a second
   while the ball is live: he checks, shifts his weight, turns his head.
6. **Touching has a reason.** Teammates don't touch in live play.
   Opponents touch only when marking, picking or contesting. A shove or a
   shirt pull is always between a marker and his man, or a picker and the
   man he picks, never at air.
7. **Pace has a reason.** Sprints are for the ball, jogs for position and
   for the run to the taker after the goal, walks for the beaten side after
   the goal.
8. **Raised arms mean joy and belong to ROC.** A beaten man's hands go to
   his hips and his head goes down. No CPP player raises his arms above his
   head.
9. **Nothing is choreographed.** No two players start the same gesture or
   the same run in the same instant. Each reacts after his own reaction
   time, to what he has seen.

## The beats

The table gives the order and a rough guide to each beat's share of the
scene. The times are today's wall seconds from BEATS.md, for orientation
only; the scene as a whole slows down, and the setup and the survey grow
most.

| Beat | Today (wall s) | Its pace |
| --- | ---: | --- |
| The jostle before the kick | 0 to about 3 | unhurried; long enough to read who marks whom |
| The taker's ritual: placing and stepping back | about 2 to 5 | slow and deliberate |
| The survey | about 5 to 6.5 | the longest held moment before the kick; tension |
| The run-up and the strike | about 6.5 to 8.4 | a few calm strides |
| The flight | 8.4 to 11.1 | the ball's flight, slowed as today |
| The header | about 11.1 | a single moment |
| The goal and the reactions | 11.8 to about 13 | staggered, never at once |
| The run to the taker | about 13 to 19.5 | a jog, the scorer with the ball |
| The line and the walk back | about 19.5 to the end | as today |

### The jostle before the kick

**The camera** is in front of the goal, looking out at the box: "a little
pre jostling where the camera is in front of the goal". The taker walks the
ball to the corner meanwhile, off camera or small in the back of the frame.

**What each man does, and why.** Everyone is on or near his starting spot
(the table below) and keeps working for position, as rehearsed; nobody
drifts. Attackers are restless: they check one way and spin the other, and
lean on their markers to win half a yard. The marker, the decoy's marker
and the CPP edge man stay goal-side of their men with a hand on them,
watching the taker over the shoulder. The owner: "In the open jostling the
offensive players are dancing around while the defenders just stand in one
place." So the markers move with their men: they mirror the feints a
reaction late, shuffle, keep goal-side with a hand on, and re-set their
feet. The zonal men shift their weight across their zones and turn their
heads and shoulders. Nobody on CPP stands still while the attackers dance. Zonal A and Zonal B stand in their
zones and turn their heads to keep the taker and the runners in view. The
screener stands on the keeper's toes; the keeper shoves him and shouts.
Apart from a marker and his man, or the screener and the keeper, no two
players stand within 2 m.

| Player | Starting spot |
| --- | --- |
| Scorer | the penalty spot, a little toward the far post |
| Decoy | about 8 m out on the near side |
| Far runner | about 7 m out, wide of the far post, near the scorer's marker |
| Screener | a stride in front of the keeper |
| ROC edge man | the edge of the box |
| Marker, decoy's marker | goal-side of their men, touching them |
| Post man | the near post |
| Zonal A, Zonal B | the near corner of the six-yard box, the middle of the six-yard line |
| CPP edge man | the edge of the box near the D, beside the ROC edge man |
| Keeper | the middle of his goal, a step off his line |

**NEVER:** a man alone in space with nothing to do; a push at nobody; a
defender facing his own goal; a knot of players at one post with the
middle of the box empty; four men standing flat-footed facing the camera.

### The taker's ritual: placing the ball and stepping back

**The camera** is on the taker as he is about to place the ball, close
enough to watch "him doing his slow ritual". It stays on him, without a
cut, through the step back and the survey.

**The taker** carries the ball in both hands, leans all the way down and
sets it on his chosen spot on the arc, his hands on it to the grass. He
may turn it once to settle it. Then he backs away from it, facing it,
about six steps; this is the one walk back that breaks rule 1, because he
is measuring his run-up. Then he stops "to take his breath and survey the
activity in the box".

**Everyone else** goes on with the jostle; the box doesn't pause for him.

**NEVER:** the ball dropped or tossed onto the spot; the taker standing
upright as he places it; a quick march back at full stride; the taker
turning his back on the ball to walk away from it.

### The survey

**The camera**, the same camera with no cut, zooms out from the taker
until it holds every player in the frame: the taker in the foreground and
the whole box beyond him.

**The taker** stands still, breathing, eyes on the box. This beat carries
the tension of the scene. In the owner's words: "It's not a brief look. He
is waiting for the play to develop so that he knows the optimal place to
kick the ball." His head moves from group to group as the runners shift.
When he has seen what he wants, he raises an arm to signal and holds it
about a second.

**The box** keeps moving while he waits, and this is where the hybrid
defence is readable. The scorer and the far runner work their feints; the
marker and the decoy's marker stay with their men; the far runner drifts
toward the scorer's marker, getting ready to pick him; the zonal men hold
their zones and survey; the keeper talks to his defenders and keeps an eye
on the screener.

**NEVER:** a glance and an instant run-up; a frame without the taker
while the camera is pulled out; a cut in the middle of the zoom.

### The run-up and the strike

**The camera** holds the wide frame through the run-up and the strike.

**The taker**, already facing the ball from his step back, walks in
smoothly over a few strides. About 1.5 m from the ball he makes a small
stutter step, then plants his standing foot beside the ball and strikes it
with a full swing of the kicking leg and a follow-through. His arms swing
out for balance.

**The box**: as the taker starts in, the attackers make their first real
movement, a feint away from where they will run.

**NEVER:** a sprint at the ball; the taker standing upright beside the
ball as it leaves, with no swing; the ball leaving before his foot reaches
it.

### The flight

**The camera** zooms into the action in front of the goal as soon as the
ball is launched. The ball stays in the frame at all times from here to
the net. The taker need not; his job is done.

**The attackers.** Within a reaction of the kick, every man reads the
ball. The far runner sets his pick: he steps into the path of the scorer's
marker, shoulder on, so the marker has to go round him; then he rolls off
and attacks the far post for anything that gets through. The scorer holds
a beat, then attacks the spot where he will meet the ball at full pace. The
decoy sprints to the near post and drags the decoy's marker with him. The
screener holds the keeper. The ROC edge man stays at the edge for the
clearance. The taker steps forward off the arc and watches.

**The marker** chases the scorer, a step late because of the feint and the
pick.

**The zonal men don't go to the ball.** In the owner's words: "The zonal
men don't move toward the ball. They're in the zone for a reason. All
their movement is with their head to survey where the danger may come from
after the strike. They may take a step or two toward the action or a
nearby man, but that's all." Zonal A and Zonal B stay in their zones,
their heads moving between the ball and the runners near them.

**The rest of CPP.** The post man stays on his post. The CPP edge man
steps in to block a cut-back. The keeper shuffles across his line on his
toes, facing the ball; if the ball's line makes him go back toward his far
post, he backpedals with his eyes on it (rule 1's exception).

Men who can't reach the ball take spots for a knock-down or a parry.

**NEVER:** a zonal man running at the ball; a man stopping to watch with
his back to the ball; a jump at a ball out of reach; a head that loses the
ball.

### The header

**The camera** is at its tightest on the meeting point, the ball in frame.

**The scorer** gets to the spot he wants and goes up. In the owner's
words: "He doesn't jump forward as much as he jumps UP. He gets to the
spot he wants and propels himself off both feet." So his run ends before
the jump, he takes off from both feet nearly where he stands, and he meets
the ball with his forehead at the top of the jump, his neck snapping
forward to direct it. His marker jumps late, shoulder to shoulder with
him. The keeper is set on his toes as the ball is struck and dives a moment
later, too late.

**Everyone else**, the moment the header is struck: "every player's head
and lean should follow the ball into the net." Each head turns with the
ball (within rule 4's range, the shoulders following past it), and each
body leans after it. "Players who are far away from the ball should be
moving toward the ball at this point since they can see it's most likely
to go in or just a small ricochet": the far runner, the decoy, the ROC edge
man and the CPP edge man take a few steps toward the goal mouth.

**NEVER:** a long forward dive or a one-footed leap at the header; the
keeper standing upright with one arm out; a player whose head stays where
it was as the ball goes past him.

### The goal and the reactions

**The camera** stays on the goal mouth: the net bulging, the scorer, the
keeper on the ground.

**The keeper** lands on his side and stays down a moment.

**The reactions vary**, each man's after his own reaction time; nothing is
simultaneous. In the owner's words: "When every attacker simultaneously
raises both hands in the air, it feels choreographed. The scorer is the
most confident that the ball is going into the net, so he should react
first with hands up and go to grab the ball." So:

- The scorer reacts first: hands up as he lands, then he goes into the net
  for the ball. He is the nearest man to it, so this is a step or two on
  from where he landed, not a run back.
- Two other attackers, the far runner and the screener, who are near each
  other at the far side of the goal, turn to each other and high-five.
- The decoy and the ROC edge man react a beat later, each his own way: a
  fist, a shout, a hand to the head.
- The taker, at the corner, raises his arms.
- CPP's hands go to their hips and their heads go down, one man after
  another. Some stand still a moment; nobody celebrates.

**NEVER:** every attacker's arms going up in the same instant; any CPP arm
above the head; the whole cast frozen in one shared pause.

### The run to the taker

**The camera** eases off the ball onto the attackers as they run to the
taker, and then, as now, cuts to the low camera by the boards behind the
goal line, in front of the fans, to watch the line form.

**The attackers** go to the taker. In the owner's words: "After the goal,
the offensive players should run to the kicker and make their little
line. They would never ever run back to the area in front of the goal."
Each man jogs from where he is, face first, the shortest way toward the
taker at the near corner, spreading out as men do. The scorer, with the
ball in his hands, comes out of the goal on the near-post side and joins
them. They make their little line along the goal line near the corner
flag, in front of the fans, facing them.

**The keeper** lies still about a second, gets to his knees, and stands.
He does not fetch the ball; the scorer has it.

**The post man** walks to the keeper and consoles him with a hand on his
shoulder.

**The other defenders**, in the owner's words: "After the ball goes in,
they should pause for a moment and stare at the ball in disbelief and then
kind of look at each other for a moment with hands on hips. And then slowly
jog back to their individual positions." So each, on his own timing (nothing
at once): a pause, his head on the ball in the net; then hands to hips, his
head turning to look at a teammate; then a slow jog, face first, to his own
place for the kick-off. "Soccer players don't stand 8 m apart from each
other when they're about to have a kickoff. They're spread out all over
their side of the pitch." CPP kick off, so they take a formation across
their own half (x across the width, the touchlines at ±34; z out from their
goal line, halfway at 52.5; `Story.kick_off`):

| Player | Role at the kick-off | Spot (x, z) |
| --- | --- | --- |
| Zonal B | left back | (-26, 30) |
| Marker | centre back | (-9, 27) |
| Zonal A | centre back | (9, 27) |
| Decoy's marker | right back | (26, 30) |
| Post man (after consoling) | midfield | (-6, 41) |
| CPP edge man | striker, on the ball at the centre spot | (0.6, 51.8) |
| Keeper | back in his goal | |

**NEVER:** an attacker running behind the goal or to the fans in the other
corner; an attacker crossing the front of the goal or looping round the
box after he has left it; CPP running, walking backward, or walking out in
a column or a tight knot; a CPP man standing in the goal or the keeper
lying in the net to the end.

### The line and the walk back

**The camera** is the low camera behind the goal line, in front of the
fans; once the line breaks it rises a little and follows the men jogging
back.

**The attackers** stand still side by side in their line, facing the
fans, the scorer among them with the ball. When GOAL comes up they break
one by one, turn face first and jog back toward halfway, spreading out.

**CPP** are standing in their kick-off places by then, apart, and the
keeper is back in his goal.

**NEVER:** a staggered clump in mid-stride where the line should be; the
scorer apart from the line; CPP still in the box.

## What a reviewer checks

Each statement can be checked from a sequence of frames. "Live" means
from the kick until the ball is in the net.

1. The scene opens with the camera in front of the goal, looking out at
   the box, while the players jostle.
2. The camera is on the taker as he places the ball, and the same camera,
   with no cut, stays on him through his step back and zooms out until
   every player is in the frame.
3. The taker sets the ball down with both hands from a full bend; it is
   never dropped.
4. The taker backs away from the ball about six steps, facing it.
5. The taker stands still surveying the box for a held moment, clearly
   longer than a glance, and raises an arm before his run-up.
6. While he waits, the box moves: no player near the box stands
   flat-footed for more than about a second.
7. Apart from a marker and his man, the screener and the keeper, or a
   picker and the man he picks, no two players stand within 2 m before the
   kick.
8. Every push or shirt pull is between a marker and his man or a picker
   and the man he picks.
9. The taker strikes the ball with a full swing and a follow-through,
   after a small stutter step; he is never upright beside the ball as it
   leaves.
10. From the kick on, the camera zooms in on the goal mouth, and the ball
    is in every frame until it is in the net.
11. During the flight, every player's head is turned toward the ball,
    except a marker glancing at his man or a zonal man glancing at a runner
    near his zone.
12. At least one attacker sets a pick: he stands in a defender's path and
    the defender has to go round him.
13. Zonal A and Zonal B are each within two steps of their starting zones
    in every frame from the kick to the header.
14. No player moving more than two steps moves backward, except a man
    watching the ball come toward him, and the taker's step back.
15. No player's body turns more than about 90 degrees between two frames a
    tenth of a second apart, unless he is in the air.
16. The scorer's jump is mostly upward: he takes off from both feet and
    lands close to where he took off, and his head meets the ball at the
    top of the jump.
17. The keeper is not standing upright with one arm out at the header; he
    dives.
18. From the header to the goal, every player's head and lean are toward
    the ball, and the players far from it have moved toward it.
19. After the goal, the scorer raises his hands first; no two attackers
    raise their arms in the same frame.
20. Two attackers other than the scorer high-five each other.
21. The scorer takes the ball out of the net and carries it to the line.
22. No CPP player's hands are above his head at any time after the goal;
    their hands go to their hips.
23. After the goal, no attacker runs into the area in front of the goal or
    behind the goal; all run toward the taker at the near corner.
24. The attackers' line stands near the corner flag along the goal line,
    facing the fans, the scorer in it.
25. One CPP defender stands beside the keeper with a hand on his shoulder.
26. After the goal each other CPP outfield player first stands with his
    head on the ball in the net, then with hands on hips looks at a
    teammate, then jogs slowly (2 to 3.5 m/s), face first, to his kick-off
    spot in the table above, each starting at his own moment; none of them
    is in the box when GOAL comes up, and they end spread over their half,
    the outside backs near the touchlines and the striker at the centre spot.
28. In the jostle, each marker moves with his man, a reaction late, never
    more than 3 m from him; no CPP marker or zonal man
    stands still for a second.
27. The keeper gets up and is back in his goal by the end; no CPP player
    stands in the goal beside a lying keeper.
