## The ball, from the JavaScript scene's `ball_at` and `header_contact`:
## carried to the corner arc and set down, still there until the kick, then
## the delivery (a parabola over the chord, slowed by drag so it drops late,
## curling in toward the goal), off the scorer's forehead into the net,
## caught by it and dropping to the grass. Its times are the story's clock.
import Beats
import Ease
import Path
import Pitch
import Play
import PlayersTime
import Pose
import Rig
import Runs
import Story
import StoryTime
import Who
import linalg.Quat
import linalg.Vec3

Ball := [].{

	## Where the ball is at story time `t`.
	ball_at : StoryTime -> Vec3.Vec3
	ball_at = |t| {
		hit = Ball.contact
		spot = Play.cast.spot
		aim = Story.aim
		kick = Beats.kick.story
		header = Beats.header.story
		goal = Beats.goal.story
		if t <= kick {
			walked_up_at(t)
		} else if t <= header {
			u = t.since(kick) / header.since(kick)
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
		} else if t <= goal {
			v = t.since(header) / goal.since(header)
			Vec3.add(
				Vec3.lerp(hit, aim, v),
				{
					x: 0.0,
					y: -0.12 * 4.0 * v * (1.0 - v),
					z: 0.0,
				},
			)
		} else {
			tau = t.since(goal)
			on = Path.flat_dir(
				Vec3.sub(aim, hit),
				{
					x: 0.0,
					y: 0.0,
					z: -1.0,
				},
			)
			caught = 1.0 - Ease.exp(-7.0 * tau)
			fall = (aim.y - hit.y) / goal.since(header)
			dropped = Pitch.gravity / 2.0 * tau * tau
			y = (aim.y + fall * 0.14 * caught - dropped).max(Pitch.ball_size / 2.0)
			at = Vec3.add(aim, Vec3.scale(on, 1.3 * caught))
			{
				x: at.x,
				y,
				z: at.z.max(Pitch.ball_stops_short - Pitch.net.back_depth),
			}
		}
	}

	## Where the ball meets the scorer's forehead: his head's middle at the
	## header, and a ball's width ahead of it along his gaze.
	contact : Vec3.Vec3
	contact = {
		scorer = Play.player(Who.Scorer)
		posed = Pose.pose_at(
			scorer,
			{
				t: Beats.header.players,
				story: Beats.header.story,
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
		local = Vec3.add(mid, Vec3.scale(gaze, 0.11 + Pitch.ball_size / 2.0))
		Vec3.add(posed.state.root, Quat.rotate(local, posed.state.turn))
	}

}

## How the ball is lowered onto its spot, from and to seconds after the
## taker's `places` time: slowly, with care.
lowered : { from : F32, to : F32 }
lowered = { from: -0.2, to: 0.6 }

## When the taker sets the ball down on the arc.
set_down_at : PlayersTime
set_down_at = places_of(Play.player(Who.Taker))

## A taker's time to set the ball down.
places_of : Play.Player -> PlayersTime
places_of = |p|
	match p.role {
		Kicker(role) => role.places
		_ => crash "Ball.places_of: Who.Taker is no Kicker in Squads"
	}

## Before the kick: carried in front of the taker at his chest, lowered
## with his lean onto its spot in front of him around his `places` time, and
## there until he kicks it.

walked_up_at : StoryTime -> Vec3.Vec3
walked_up_at = |story| {
	t = Beats.players_at(story)
	taker = Play.player(Who.Taker)
	spot = Play.cast.spot
	down = set_down_at
	if t.since(down) >= lowered.to {
		spot
	} else {
		root = Runs.place_at(taker, t.earlier(down))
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
			Ease.smoothstep((t.since(down) - lowered.from) / (lowered.to - lowered.from)),
		)
	}
}

# The ball touches the scorer's head at the header and is in the net at the goal.
expect Vec3.length(Vec3.sub(Ball.ball_at(Beats.header.story), Ball.contact)) < 0.001
expect Ball.ball_at(Beats.goal.story).z < 0.0
expect Ball.contact.y > 1.8 and Ball.contact.y < 3.2

# The header happens: the ball meets the scorer's forehead, which is over his
# simulated place (within a stride), at the top of his jump.
expect {
	scorer = Play.player(Who.Scorer)
	root = Runs.place_at(scorer, Beats.header.players)
	gap = Vec3.length(Vec3.sub({ ..Ball.contact, y: 0.0 }, root))
	gap < 0.6 and Ball.contact.y > 1.8
}

# It goes in: once in, the ball is over the line, between the posts and
# under the bar.
expect {
	at = Ball.ball_at(Beats.goal.story.plus(0.05))
	at.z < 0.0 and at.x.abs() < Pitch.goal_half and at.y < Pitch.goal_high
}
