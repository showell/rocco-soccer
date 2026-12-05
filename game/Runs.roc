## Where each player is: his simulated track (Sim), played back on the
## players' clock. The players' clock is the Written clock stretched for the
## ball's flight and stood still for the disbelief beat, so the playback
## reads the track at the Written time the players' clock stands for.
import Beats
import Play
import PlayersTime
import Sim
import linalg.Vec3

Runs := [].{

	## Where a player is at `t`.
	place_at : Play.Player, PlayersTime -> Vec3.Vec3
	place_at = |p, t| Sim.motion_at(p.who, Beats.written_at(t)).at
}
