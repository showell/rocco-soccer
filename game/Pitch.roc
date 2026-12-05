## The pitch and the physics the play is played under: the goal, its net's
## shape, the ball and gravity, in metres and seconds. Nothing here draws;
## the ball's flight (Ball), the jumps (Actions) and the pictures of the goal
## and the net (PitchArt, NetArt) all read from it. x runs along the goal
## line (the goal's middle at 0, the corner flag at x = 34), z out from it
## into the pitch, y up; the net is behind the line, at negative z.
Pitch := [].{

	## Gravity's pull, in metres a second squared.
	gravity : F32
	gravity = 9.8

	## The ball's width, in metres.
	ball_size : F32
	ball_size = 0.24

	## The goal's half width and the crossbar's height.
	goal_half : F32
	goal_half = 3.66

	goal_high : F32
	goal_high = 2.44

	## The net: its roof slopes from the crossbar back `roof_depth` and
	## down to `roof_high`, and its back falls from there to the grass
	## `back_depth` behind the line.
	net : {
		roof_high : F32,
		roof_depth : F32,
		back_depth : F32,
	}
	net = {
		roof_high: 2.25,
		roof_depth: 1.0,
		back_depth: 2.0,
	}

	## The net's profile from the crossbar (`v` 0) over the roof and down the
	## back to the grass (`v` 1): its height and its depth (z) there.
	net_profile : F32 -> { y : F32, z : F32 }
	net_profile = |v| {
		shape = Pitch.net
		if v < 0.35 {
			a = v / 0.35
			{
				y: Pitch.goal_high + (shape.roof_high - Pitch.goal_high) * a,
				z: -shape.roof_depth * a,
			}
		} else {
			b = (v - 0.35) / 0.65
			{
				y: shape.roof_high * (1.0 - b),
				z: -shape.roof_depth - (shape.back_depth - shape.roof_depth) * b,
			}
		}
	}

	## The penalty area: `half` metres either side of the goal's middle, and
	## `depth` metres out from the goal line.
	penalty_area : { half : F32, depth : F32 }
	penalty_area = { half: 20.16, depth: 16.5 }

	## How far a place on the ground is outside the penalty area, in metres
	## (the goal behind its line counted in): negative inside it.
	outside_the_area : { x : F32, z : F32 } -> F32
	outside_the_area = |at| (at.x.abs() - Pitch.penalty_area.half).max(at.z - Pitch.penalty_area.depth)

	## Whether a place on the ground is in the penalty area or the goal
	## behind it: the attackers' enemy territory after the goal.
	is_in_the_area : { x : F32, z : F32 } -> Bool
	is_in_the_area = |at| Pitch.outside_the_area(at) <= 0.0

	## How far short of the net's back the ball stops: its own half width and
	## the net's give.
	ball_stops_short : F32
	ball_stops_short = 0.15
}

# The profile runs from the crossbar to the grass at the back.
expect Pitch.net_profile(0.0) == { y: Pitch.goal_high, z: 0.0 }
expect Pitch.net_profile(1.0) == { y: 0.0, z: -Pitch.net.back_depth }

# The area runs from the net to its edge; the corner flag is out of it.
expect Pitch.is_in_the_area({ x: 0.0, z: -1.0 }) and Pitch.is_in_the_area({ x: -20.0, z: 16.0 })
expect !Pitch.is_in_the_area({ x: 23.0, z: 1.9 }) and !Pitch.is_in_the_area({ x: 0.0, z: 17.0 })
