## The ball, from the JavaScript scene's `ball_at` and `header_contact`:
## carried to the corner arc and set down, still there until the kick, then
## the delivery (a parabola over the chord, slowed by drag so it drops late,
## curling in toward the goal), off the scorer's forehead into the net,
## caught by it and dropping to the grass. Its times are the story's clock.
import Beats
import Ease
import Path
import Play
import Pose
import Rig
import Runs
import Story
import linalg.Quat
import linalg.Vec3

Ball := [].{

	## Where the ball is at story time `t`.
	ball_at : F32 -> Vec3.Vec3
	ball_at = |t| {
		hit = Ball.contact
		spot = Play.cast.spot
		aim = Story.aim
		if t <= Beats.kick_at {
			walked_up_at(t)
		} else if t <= Beats.header_at {
			u = (t - Beats.kick_at) / (Beats.header_at - Beats.kick_at)
			k = Story.ball.drag
			s = (1.0 - Ease.exp(-k * u)) / (1.0 - Ease.exp(-k))
			chord = Vec3.sub(hit, spot)
			inward = Path.flat_dir(
				{
					x: -chord.z,
					y: 0.0,
					z: chord.x,
				},
				{
					x: 0.0,
					y: 0.0,
					z: 1.0,
				},
			)
			curl = Vec3.scale(inward, Story.ball.curl * (F32.pi * s).sin())
			rise = {
				x: 0.0,
				y: Story.ball.peak * 4.0 * s * (1.0 - s),
				z: 0.0,
			}
			Vec3.add(Vec3.add(spot, Vec3.scale(chord, s)), Vec3.add(curl, rise))
		} else if t <= Beats.goal_at {
			v = (t - Beats.header_at) / (Beats.goal_at - Beats.header_at)
			Vec3.add(
				Vec3.lerp(hit, aim, v),
				{
					x: 0.0,
					y: -0.12 * 4.0 * v * (1.0 - v),
					z: 0.0,
				},
			)
		} else {
			tau = t - Beats.goal_at
			on = Path.flat_dir(
				Vec3.sub(aim, hit),
				{
					x: 0.0,
					y: 0.0,
					z: -1.0,
				},
			)
			caught = 1.0 - Ease.exp(-7.0 * tau)
			fall = (aim.y - hit.y) / (Beats.goal_at - Beats.header_at)
			y = (aim.y + fall * 0.14 * caught - 4.9 * tau * tau).max(Play.ball_size / 2.0)
			at = Vec3.add(aim, Vec3.scale(on, 1.3 * caught))
			{
				x: at.x,
				y,
				z: at.z.max(-1.85),
			}
		}
	}

	## Where the ball meets the scorer's forehead: his head's middle at the
	## header, and a ball's width ahead of it along his gaze.
	contact : Vec3.Vec3
	contact = {
		scorer = Play.player_at(Play.cast.scorer)
		posed = Pose.pose_at(
			scorer,
			{
				t: Beats.header_at,
				story: Beats.header_at,
				ball: Unseen,
			},
		)
		pose = posed.pose
		mid = Rig.tilted(pose, Rig.head_mid(pose))
		gaze = Quat.rotate(
			{
				x: 0.0,
				y: 0.0,
				z: 1.0,
			},
			Rig.head_turn(pose),
		)
		local = Vec3.add(mid, Vec3.scale(gaze, 0.11 + Play.ball_size / 2.0))
		Vec3.add(posed.state.root, Quat.rotate(local, posed.state.turn))
	}

	## The header's speed in km/h at a real pace: from the forehead to where
	## the ball crosses the line, over the time it takes before the flight is
	## slowed for the broadcast.
	header_speed : F32
	header_speed = {
		metres = Vec3.length(Vec3.sub(Ball.ball_at(Beats.goal_at), Ball.contact))
		seconds = (Beats.goal_at - Beats.header_at) / Story.flight_stretch
		metres / seconds * 3.6
	}
}

## When the taker sets the ball down on the arc.
set_down_at : F32
set_down_at = Play.cast.players.map(places_of).join().first() ?? Story.start

## A taker's time to set the ball down, as a list of none or one.
places_of : Play.Player -> List(F32)
places_of = |p|
	match p.role {
		Taker(role) => [role.places]
		_ => []
	}

## Before the kick: carried in front of the taker at his chest, set down on
## the arc at his `places` time, and there until he kicks it.
walked_up_at : F32 -> Vec3.Vec3
walked_up_at = |t| {
	taker = Play.player_at(Play.cast.taker)
	spot = Play.cast.spot
	down = set_down_at
	if t >= down + 0.55 {
		spot
	} else {
		root = Runs.place_at(taker, t.min(down))
		ahead = Path.flat_dir(
			Vec3.sub(spot, root),
			{
				x: 1.0,
				y: 0.0,
				z: 0.0,
			},
		)
		held = {
			x: root.x + 0.4 * ahead.x,
			y: 1.02,
			z: root.z + 0.4 * ahead.z,
		}
		Vec3.lerp(
			held,
			spot,
			Ease.smoothstep((t - down) / 0.55),
		)
	}
}

# The ball touches the scorer's head at the header and is in the net at the goal.
expect Vec3.length(Vec3.sub(Ball.ball_at(Beats.header_at), Ball.contact)) < 0.001
expect Ball.ball_at(Beats.goal_at).z < 0.0
expect Ball.contact.y > 1.8 and Ball.contact.y < 3.2
