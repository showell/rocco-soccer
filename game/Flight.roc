## The corner's delivery: its shape, from the spot on the arc to where it
## meets a head, as the JavaScript scene's `ball_at` has it (a parabola over
## the chord, slowed by drag so it drops late, curling in toward the goal).
## The drawn ball (Ball) flies it to the scorer's real forehead; the players
## read it toward where the delivery is aimed (Play.guess_contact), which is
## what a skilled player sees coming: where the ball will be, seconds ahead.
import Beats
import Ease
import Path
import Play
import Story
import StoryTime
import linalg.Vec3

Flight := [].{

	## The delivery from `from` to `to`, `u` of the way through its time
	## (0 at the kick, 1 at the head).
	delivery : { from : Vec3.Vec3, to : Vec3.Vec3 }, F32 -> Vec3.Vec3
	delivery = |ends, u| {
		k = Story.ball.drag
		s = (1.0 - Ease.exp(-k * u)) / (1.0 - Ease.exp(-k))
		chord = Vec3.sub(ends.to, ends.from)
		inward = Path.flat_dir({ x: -chord.z, y: 0.0, z: chord.x }, { x: 0.0, y: 0.0, z: 1.0 })
		curl = Vec3.scale(inward, Story.ball.curl * (F32.pi * s).sin())
		rise = { x: 0.0, y: Story.ball.peak * 4.0 * s * (1.0 - s), z: 0.0 }
		Vec3.add(Vec3.add(ends.from, Vec3.scale(chord, s)), Vec3.add(curl, rise))
	}

	## Where the players expect the ball at story time `t`: on the arc until
	## the kick, then the delivery toward its aim, then on toward the goal.
	expected_at : StoryTime -> Vec3.Vec3
	expected_at = |t| {
		kick = Beats.kick.story
		header = Beats.header.story
		if t <= kick {
			Play.cast.spot
		} else if t <= header {
			Flight.delivery({ from: Play.cast.spot, to: Play.guess_contact }, t.since(kick) / header.since(kick))
		} else {
			v = Ease.clamp01(t.since(header) / Beats.goal.story.since(header))
			Vec3.lerp(Play.guess_contact, Story.aim, v)
		}
	}
}

# The delivery starts at the spot and ends at its aim, and rises between.
expect Flight.delivery({ from: { x: 0.0, y: 0.0, z: 0.0 }, to: { x: 10.0, y: 2.0, z: 0.0 } }, 0.0) == { x: 0.0, y: 0.0, z: 0.0 }
expect Flight.expected_at(Beats.kick.story.plus(0.5)).y > 2.5
