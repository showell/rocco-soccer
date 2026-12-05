## How the simulated tracks are laid out: one flat list of floats, a step
## of 1/60 s of Written time after another, each step the thirteen players in
## Who.all's order, each player `fields` floats. Sim writes it; the minds
## (Mind) read back what they saw, and the playback (Sim.motion_at) reads
## where everyone is.
Tracks := [].{

	## A step, in seconds of Written time.
	step_seconds : F32
	step_seconds = 1.0 / 60.0

	## The players a step holds.
	players : U64
	players = 13

	## The floats kept for each player at each step: his place (x, z), his
	## velocity (x, z), whether he is in the air (1) or on the ground (0),
	## whether something outside his own legs changed his velocity that
	## step (1: a touch, a shove, a take-off or a landing), the yaw his body
	## faces (Steer.yaw_of) and his look, the yaw of his eyes off his body's
	## (the head, and the shoulders past its reach).
	fields : U64
	fields = 8

	## The fields, by name, in that order.
	place_x : U64
	place_x = 0

	place_z : U64
	place_z = 1

	vel_x : U64
	vel_x = 2

	vel_z : U64
	vel_z = 3

	air : U64
	air = 4

	nudged : U64
	nudged = 5

	facing : U64
	facing = 6

	look : U64
	look = 7

	## Where `field` of the player at `who` (his place in Who.all) at `step`
	## is in the list.
	offset : {
		step : U64,
		who : U64,
		field : U64,
	} -> U64
	offset = |at| (at.step * Tracks.players + at.who) * Tracks.fields + at.field
}
