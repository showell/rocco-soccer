## How the simulated tracks are laid out: one flat list of floats, a step
## of 1/60 s of Written time after another, each step the thirteen players in
## Who.all's order, each player `fields` floats. Sim writes it; the minds
## (Intent) read back what they saw, and the playback (Sim.motion_at) reads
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
	## and whether something outside his own legs changed his velocity that
	## step (1: a touch, a shove, a take-off or a landing).
	fields : U64
	fields = 6

	## Where `field` of the player at `who` (his place in Who.all) at `step`
	## is in the list.
	offset : {
		step : U64,
		who : U64,
		field : U64,
	} -> U64
	offset = |at| (at.step * Tracks.players + at.who) * Tracks.fields + at.field
}
