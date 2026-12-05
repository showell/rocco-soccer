## A player's mind in the simulation. Each step he perceives the ball and
## his three nearest as they were a reaction time ago, and he reads the
## ball's flight seconds ahead (Flight), as a skilled player does. From his
## role, the play's phase and what he sees he decides an Intent, and steers
## by it; Sim moves him toward it within his body's limits.
##
## Before the kick the attackers feint, the markers mark and the zonal men
## hold their zones. Once he sees the corner is in the air, he makes a plan,
## once: he goes for the ball if he can reach a point of its flight in time
## and low enough to head, and no teammate can be there sooner; else he
## covers the second ball, an attacker in front of the goal for a
## knock-down or a parry, a defender goal-side of the attacker nearest him.
## A man going for the ball holds until the last moment that gets him
## there, then goes; he pushes aside an opponent standing in his way, once,
## and he jumps only if the ball will be within his reach at the top of his
## jump. The man the set piece is for knows the routine, so his plan is made
## before the kick, and his run starts at its last moment.
import Beats
import Body
import Ease
import Flight
import Path
import Play
import PlayersTime
import Steer
import Story
import Tracks
import Who
import Written
import linalg.Quat
import linalg.Vec3

Mind := [].{

	## A body in the simulation: where he is and how he moves, whether he is
	## in the air (and until which step), whether something outside his legs
	## changed his velocity this step, his plan for the ball in the air, and
	## whether he has spent his one push and his one jump for it. `facing`
	## is the yaw his body faces and `look` his eyes' yaw off it (Steer.yaw_of),
	## his own decisions (Mind.bearing), turned at his body's rates.
	Mover : {
		who : Who,
		motion : Steer.Motion,
		facing : F32,
		look : F32,
		footing : [Grounded, Airborne(U64)],
		nudged : [Own, Nudged],
		plan : Plan,
		push : [Saved, Spent],
		jump : [Saved, Spent],
		consoled : [Waits, Done],
	}

	## His plan once he sees the corner in the air, made once: go for the
	## ball where he meets its flight (`meet`, when it is there, `at`), or
	## cover the second ball.
	Plan : [Unplanned, Chases({ meet : Steer.Plane, at : Written }), Covers]

	## A run so far: the bodies now, and the tracks to here.
	Run : { bodies : List(Mover), tracks : List(F32) }

	## What a body knows at a step: the run so far (his memory of what he
	## saw), the step and its Written time.
	Moment : { run : Run, step : U64, now : Written }

	## What a player means to do now. He follows his path (the story's
	## place for him); the kicker sets up at the ball; an attacker feints,
	## darting off his path and back, before the kick; a marker keeps
	## goal-side of a man; he holds a place (a zone, or where he stands
	## until the last moment for his run); he goes for the ball where he
	## meets its flight; he takes up a second-ball spot; he joins the
	## celebration at his slot in the line by the taker at the near corner
	## (the shortest way, out of the box on the near side); a beaten defender,
	## after his disbelief and a look at his teammates, jogs to his place for
	## the kick-off (Story.kick_off), or goes to console the keeper; the keeper
	## walks out of his goal mouth; or, a keeper who has
	## dived, he lies where he fell.
	Intent : [FollowPath, SetUp, Feint(Steer.Plane), Mark(Who), Hold(Steer.Plane), GoForBall({ meet : Steer.Plane, at : Written }), SecondBall(Steer.Plane), Follows(Steer.Plane), Join(Steer.Plane), WalksBack(Steer.Plane), JogsBack(Steer.Plane), Consoles(Who), Lies]

	## His plan at this step: the one he has, or, the first step he sees
	## the ball in the air, the one he makes.
	planned : Play.Player, { body : Mover, moment : Moment } -> Plan
	planned = |p, at| {
		m = at.moment
		reaction = Body.mobility_of(p.who).reaction
		sees_the_kick = m.now.plus(-reaction) >= Beats.written_at(Beats.kick.players)
		before_the_goal = m.now < Beats.written_at(Beats.goal.players)
		# The man the set piece is for knows the routine before it starts.
		is_rehearsed = p.role == Attacker(HeadsTheBall)
		match at.body.plan {
			Unplanned if (sees_the_kick or is_rehearsed) and before_the_goal => plan_for(p, at)
			plan => plan
		}
	}

	## What he means to do at this step.
	decided : Play.Player, { body : Mover, moment : Moment } -> Intent
	decided = |p, at| {
		m = at.moment
		t = Beats.players_time(m.now)
		reaction = Body.mobility_of(p.who).reaction
		sees_the_kick = m.now.plus(-reaction) >= Beats.written_at(Beats.kick.players)
		in_the_air = sees_the_kick and m.now < Beats.written_at(Beats.goal.players)
		match (p.role, p.line) {
			# Down after his dive, he lies, gets up, waits for his consoler, then
			# walks out of his goal mouth.
			(Goalie, _) if m.now >= Play.dive_from =>
				if Mind.keeper_rise(m.now) < 1.0 {
					Lies
				} else if at.body.consoled == Done {
					WalksBack(keeper_out)
				} else {
					Hold(at.body.motion.at)
				}
			(Defender(_), _) if t.since(Beats.goal.players) >= beaten_after =>
				if p.who == consoler {
					if (at.body.consoled == Waits) Consoles(Who.Keeper) else JogsBack(Story.kick_off(p.who))
				} else {
					match Mind.beaten_phase(p, m.now) {
						Jogs => JogsBack(Story.kick_off(p.who))
						Stares | Looks => Hold(at.body.motion.at)
					}
				}
			(_, InLine(line)) if t >= Beats.goal.players and t < line.jog_from => Join(line.slot)
			# Once the line breaks he jogs back on his path, wide of the area; the
			# scorer's chase for the ball is long over.
			(_, InLine(line)) if t >= line.jog_from => FollowPath
			(Kicker(_), _) if is_setting_up(t) => SetUp
			(Kicker(_), _) | (Goalie, _) => FollowPath
			# The man the set piece is for starts his run before the kick, at
			# the last moment that gets him there.
			(Attacker(HeadsTheBall), _) if !in_the_air =>
				match at.body.plan {
					Chases(chase) =>
						match going_for(p, { chase, body: at.body, now: m.now }) {
							GoForBall(go) => GoForBall(go)
							_ => jostling(p, m.now)
						}
					_ => jostling(p, m.now)
				}
			_ if in_the_air =>
				match at.body.plan {
					Chases(chase) if m.now <= chase.at.plus(0.1) => going_for(p, { chase, body: at.body, now: m.now })
					_ if Mind.follows_the_ball(p, m.now) => closing_in(at.body)
					# His chance gone (or taken), he pulls up where he is.
					Chases(_) => Hold(at.body.motion.at)
					_ => second_ball(p, at)
				}
			# Until he sees the ball is dead, he follows it into the net.
			_ if Mind.follows_the_ball(p, m.now) => closing_in(at.body)
			(Attacker(_), _) => jostling(p, m.now)
			(Defender(Marks(mark)), _) if t >= mark.from and t <= mark.to => Mark(mark.who)
			(Defender(Zone), _) => Hold(zone_held(p, m))
			_ => FollowPath
		}
	}

	## The velocity a player wants at a step: his intent's, and a push out
	## of the way of the men nearest him; though a man going for the ball, or
	## making his rehearsed run onto it, goes through, and only touch stops
	## him. He sets off forward (BEHAVIOR.md rules 1 and 2): a way more than
	## `backward` off where he faces is held to a step's pace while he turns
	## to it, except for the keeper and the taker backing off the ball.
	wanted : Play.Player, { intent : Intent, body : Mover, moment : Moment } -> Steer.Plane
	wanted = |p, at| {
		intent = at.intent
		goes_through = match (intent, p.role, at.body.plan) {
			(GoForBall(_), _, _) => Bool.True
			# His rehearsed run goes through, but in the jostle he keeps his space.
			(_, Attacker(HeadsTheBall), Chases(_)) => at.moment.now >= Story.kick_at
			_ => Bool.False
		}
		away = if (goes_through) { x: 0.0, z: 0.0 } else avoidance(at.body, at.moment)
		want = Steer.plus(steered(p, { intent, body: at.body, moment: at.moment }), away)
		speed = Steer.length(want)
		off = Steer.turn_between(at.body.facing, Steer.yaw_of(want)).abs()
		if Mind.may_back_off(p, at.moment.now) or speed <= backstep or off <= backward {
			want
		} else {
			Steer.scaled(want, backstep / speed)
		}
	}

	## Whether a man may move backward more than a step or two at Written
	## time `now`: the keeper, eyes on the ball, and the taker measuring his
	## run-up, from placing the ball until he walks in (BEHAVIOR.md rule 1).
	may_back_off : Play.Player, Written -> Bool
	may_back_off = |p, now|
		match p.role {
			Goalie => Bool.True
			Kicker(taker) => is_in_ritual(taker, Beats.players_time(now))
			_ => Bool.False
		}

	## Where a man means to face and to look at a step (BEHAVIOR.md rules 3
	## and 4): his own decision, from his intent, the way he wants to go and
	## the ball. Sim turns him toward it at his body's rates.
	Bearing : { face : [Toward(Steer.Plane), Keeps], eyes : [On(Steer.Plane), Ahead] }

	## His bearing: the story's moments first (the taker on the ball, the
	## scorer on the goal, the line on the fans), then face first where he is
	## going, else the ball; while it is live never more than the head's and
	## shoulders' reach off it. His eyes are on the ball while it is live,
	## glance between it and a man before the kick, and go where his body
	## goes once it is dead.
	bearing : Play.Player, { intent : Intent, want : Steer.Plane, body : Mover, moment : Moment } -> Bearing
	bearing = |p, at| {
		now = at.moment.now
		t = Beats.players_time(now)
		me = at.body.motion.at
		ball = Steer.flat(ball_seen(now))
		to_ball = Steer.minus(ball, me)
		# He knows the ball is dead a reaction after it is in the net.
		is_dead = now.plus(-Body.mobility_of(p.who).reaction) >= Story.goal_at
		is_live = now >= Story.kick_at and !is_dead
		toward = |place| Toward(Steer.minus(place, me))
		# A beaten defender, as he stands after the goal: his eyes on the ball
		# in the net, then on a teammate (Mind.beaten_phase).
		beaten_now =
			match p.role {
				Defender(_) if p.who != consoler and now >= Story.goal_at => Beaten(Mind.beaten_phase(p, now))
				_ => Unbeaten
			}
		face = match (at.intent, p.role, at.body.footing) {
			(Lies, _, _) => Keeps
			(_, Goalie, _) if now < Story.goal_at => Toward(to_ball)
			(SetUp, _, _) => Toward(Steer.flat(Play.cast.chord))
			(_, Kicker(taker), _) if is_in_ritual(taker, t) => Toward(to_ball)
			(_, Attacker(HeadsTheBall), _) if is_heading(t) => toward(Steer.flat(Story.aim))
			# From the header, every head and body follows the ball into the net.
			(_, _, Grounded) if Mind.follows_the_ball(p, now) => Toward(to_ball)
			(_, _, Grounded) if beaten_now == Beaten(Stares) => Toward(to_ball)
			(_, _, Grounded) if beaten_now == Beaten(Looks) =>
				match teammate_seen(p, at.moment) {
					Ok(mate) => toward(mate)
					Err(_) => Keeps
				}
			(Join(slot), _, _) if distance(me, slot) < 1.0 and Steer.length(at.body.motion.vel) < backstep => Toward(Story.line.face)
			(_, _, Airborne(_)) => Keeps
			_ => travel_face(at.want, { look: at.body.look, vel: at.body.motion.vel, to_ball, is_dead })
		}
		eyes =
			if is_dead {
				match beaten_now {
					Beaten(Stares) => On(ball)
					Beaten(Looks) => On(teammate_seen(p, at.moment) ?? ball)
					_ => Ahead
				}
			} else if is_live {
				if Mind.is_glancing(p, now) {
					On(glanced_at(p, at.moment))
				} else {
					# He reads the flight, as for his run: his eyes go where the ball
					# will be a moment on, so a ball crossing close never leaves them.
					On(Steer.flat(ball_seen(now.plus(eyes_lead))))
				}
			} else {
				On(glanced_at(p, at.moment))
			}
		{ face, eyes }
	}

	## A beaten defender after the goal (BEHAVIOR.md, "The run to the
	## taker"): he stares at the ball in the net in disbelief, then, hands on
	## hips, looks at his teammates, then jogs to his own place for the
	## kick-off; each man on his own timing, so nothing is at once.
	beaten_phase : Play.Player, Written -> [Stares, Looks, Jogs]
	beaten_phase = |p, now| {
		since = now.since(Story.goal_at)
		stares_for = beaten.stare + beaten.stagger * ((p.index * 3) % 7).to_f32()
		looks_for = beaten.look + beaten.stagger * ((p.index * 5) % 7).to_f32()
		if since < stares_for {
			Stares
		} else if since < stares_for + looks_for {
			Looks
		} else {
			Jogs
		}
	}

	## Whether a man glances off the ball while it is live, BEHAVIOR.md's
	## two exceptions to rule 4: a marker at his man and a zonal man at the
	## runner nearest his zone, each for `away` seconds of every `every`, in
	## his own rhythm.
	is_glancing : Play.Player, Written -> Bool
	is_glancing = |p, now|
		match p.role {
			# From the header on, nobody looks off the ball (BEHAVIOR.md's
			# header beat).
			_ if now >= Story.header_at => Bool.False
			Defender(Marks(_)) | Defender(Zone) => {
				every = live_glance.every + live_glance.stagger * (p.index % 3).to_f32()
				Ease.cycle_time(now.to_seconds() + glance.offset * p.index.to_f32(), every) < live_glance.away
			}
			_ => Bool.False
		}

	## Whether a man follows the ball into the net at Written time `now`:
	## from a reaction after the header until a reaction after the goal, when
	## he sees it is dead (BEHAVIOR.md's header beat).
	follows_the_ball : Play.Player, Written -> Bool
	follows_the_ball = |p, now| {
		seen = now.plus(-Body.mobility_of(p.who).reaction)
		p.role != Goalie and seen >= Story.header_at and seen < Story.goal_at
	}

	## How far apart, centre to centre, two men can be for one to put a hand
	## on the other (a shove, a shirt pull): arm's length and the two bodies.
	touch_reach : F32
	touch_reach = 1.3

	## The keeper after his dive, in Written seconds: he lies still `lies`
	## after he lands, gets to his knees over `kneels`, and stands over
	## `stands` (BEHAVIOR.md's run to the taker).
	keeper_up : { lies : F32, kneels : F32, stands : F32 }
	keeper_up = { lies: 1.0, kneels: 0.7, stands: 0.7 }

	## How far up the keeper is at Written time `t`: 0 down, 0.5 on his
	## knees, 1 on his feet.
	keeper_rise : Written -> F32
	keeper_rise = |t| {
		u = t.since(Play.dive_from.plus(Body.dive_time + Mind.keeper_up.lies))
		k = Mind.keeper_up.kneels
		if u <= 0.0 {
			0.0
		} else if u < k {
			0.5 * Ease.smoothstep(u / k)
		} else {
			(0.5 + 0.5 * Ease.smoothstep((u - k) / Mind.keeper_up.stands)).min(1.0)
		}
	}

	## Whether the post man has consoled his keeper by this step: the keeper
	## on his feet and the two within reach for `console_for` seconds.
	is_consoled : Moment -> Bool
	is_consoled = |m|
		Mind.keeper_rise(m.now) >= 1.0 and List.repeat({}, 5).map_with_index(|_, i| console_for * i.to_f32() / 4.0).all(
			|ago| distance(seen_place(m, { who: Who.Keeper, ago }), seen_place(m, { who: consoler, ago })) <= Mind.touch_reach,
		)

	## The most a man's eyes turn off his body's facing: the head about 70
	## degrees, the shoulders the rest (BEHAVIOR.md rule 4).
	look_most : F32
	look_most = 100.0 * F32.pi / 180.0

	## The most the head alone turns off the chest.
	head_most : F32
	head_most = 70.0 * F32.pi / 180.0

	## Where a player's path puts him at Written time `t`.
	path_place : Play.Player, Written -> Vec3.Vec3
	path_place = |p, t| {
		pt = Beats.players_time(t)
		match p.line {
			InLine(line) if pt > line.jog_from => Path.point_at(line.jog, pt)
			_ => Path.point_at(p.path, pt)
		}
	}

	## How fast a player's path moves at Written time `t`, per Written second.
	path_velocity : Play.Player, Written -> Steer.Plane
	path_velocity = |p, t| {
		ahead = Mind.path_place(p, t.plus(0.02))
		behind = Mind.path_place(p, t.plus(-0.02))
		{ x: (ahead.x - behind.x) / 0.04, z: (ahead.z - behind.z) / 0.04 }
	}

	## Where the ball will be at Written time `t`, as the players read it.
	ball_at : Written -> Vec3.Vec3
	ball_at = |t| Flight.expected_at(Beats.story_time(t))

	## How high a man can meet the ball with his head, jumping.
	reach_height : Body.Measures -> F32
	reach_height = |body| body.jumping_head + 0.2

	## Whether a man jostles in the box before the kick: the attackers, the
	## markers and the zonal men (not the taker, the keeper or the man on the
	## post).
	is_in_the_box : Play.Player -> Bool
	is_in_the_box = |p|
		match p.role {
			Attacker(_) | Defender(Marks(_)) | Defender(Zone) => Bool.True
			_ => Bool.False
		}

	## Whether a place is in front of the goal (goal_front).
	is_in_front : Steer.Plane -> Bool
	is_in_front = |at| at.x.abs() <= goal_front.half and at.z >= 0.0 and at.z <= goal_front.depth

	## Whether he leaves the ground for the ball at this step: he is going
	## for it, his jump is unspent, and at the top of a jump taken now (his
	## run carrying him on) the ball, as he reads it, will be within reach of
	## his head, above what he can head standing and no higher than he can
	## leap.
	jumps_now : Play.Player, { body : Mover, moment : Moment } -> Bool
	jumps_now = |p, at| {
		match (at.body.plan, at.body.jump, at.body.footing) {
			(Chases(chase), Saved, Grounded) => {
				top = at.moment.now.plus(Body.jump_air / 2.0)
				ball = Mind.ball_at(top)
				carried = Steer.plus(at.body.motion.at, Steer.scaled(at.body.motion.vel, Body.jump_air / 2.0))
				is_near = distance(carried, Steer.flat(ball)) <= jump_reach
				is_high = ball.y > p.body.jumping_head - leap and ball.y <= Mind.reach_height(p.body)
				top <= chase.at.plus(0.2) and is_near and is_high
			}
			_ => Bool.False
		}
	}

	## The man he pushes at this step, if any: going for the ball, before it
	## comes, with his push unspent, he pushes aside the opponent who stands
	## in his way to the meeting point within arm's reach. Touch reads the
	## present: the bodies as they stand now.
	pushes : Play.Player, { body : Mover, bodies : List(Mover), now : Written } -> [Pushes({ who : Who, kick : Steer.Plane }), Holds]
	pushes = |p, at| {
		me = at.body.motion.at
		match (at.body.plan, at.body.push, at.body.footing) {
			(Chases(chase), Saved, Grounded) if chase.at.since(at.now) > 0.0 => {
				way = Steer.unit_or(Steer.minus(chase.meet, me), { x: 0.0, z: -1.0 })
				across = { x: -way.z, z: way.x }
				in_the_way = at.bodies.keep_if(
					|o| {
						gap = Steer.minus(o.motion.at, me)
						ahead = Steer.dot(gap, way)
						o.who != p.who and (Play.player(o.who)).side != p.side and ahead > 0.0 and Steer.dot(gap, across).abs() < arm and Steer.length(gap) <= arm + 0.5
					},
				).first()
				match in_the_way {
					Ok(o) => {
						side = if (Steer.dot(Steer.minus(o.motion.at, me), across) < 0.0) -1.0 else 1.0
						Pushes({ who: o.who, kick: Steer.scaled(across, side * push_speed) })
					}
					Err(_) => Holds
				}
			}
			_ => Holds
		}
	}
}

## The ball as a man sees it at Written time `t`: in its flight, and in
## the net once it is there.
ball_seen : Written -> Vec3.Vec3
ball_seen = |t| if (t < Story.goal_at) Mind.ball_at(t) else Story.aim

## After the header, a man far from the goal mouth jogs a few steps toward
## it (BEHAVIOR.md: "Players who are far away from the ball should be moving
## toward the ball"); a nearer man pulls up where he is.
closing_in : Mind.Mover -> Mind.Intent
closing_in = |b| {
	me = b.motion.at
	aim = Steer.flat(Story.aim)
	if distance(me, aim) > closes.far {
		Follows(Steer.plus(me, Steer.scaled(Steer.unit_or(Steer.minus(aim, me), { x: 0.0, z: 0.0 }), closes.ahead)))
	} else {
		Follows(me)
	}
}

## Closing in after the header: past `far` metres from the goal he makes for
## a place `ahead` metres on toward it, at `pace` m/s, a jog.
closes : { far : F32, ahead : F32, pace : F32 }
closes = { far: 8.0, ahead: 3.0, pace: 3.0 }

## How long the post man keeps his hand on the keeper's shoulder.
console_for : F32
console_for = 1.2

## Where the keeper walks to once consoled: out of his goal mouth, to the
## six-yard line.
keeper_out : Steer.Plane
keeper_out = { x: 1.5, z: 5.5 }

## A step's pace, in m/s: the most a man moves backward on his own while he
## turns to where he is going.
backstep : F32
backstep = 1.0

## How far off his facing a way is backward, in radians (110 degrees).
backward : F32
backward = 110.0 * F32.pi / 180.0

## The pace past which a man is going somewhere and faces that way, in m/s.
travel : F32
travel = 0.8

## The pace past which a run still carries a man the way he was going: he
## faces it until he has slowed to a step's pace, then turns.
carried_speed : F32
carried_speed = 1.2

## Whether the taker is about his ritual at `t`: from just before he
## places the ball, while he backs off it and surveys, until he walks in.
is_in_ritual : { places : PlayersTime, walks_in : PlayersTime }, PlayersTime -> Bool
is_in_ritual = |taker, t| t.since(taker.places) > -0.6 and t < taker.walks_in

## Whether the scorer is turning to the goal for his header at `t`.
is_heading : PlayersTime -> Bool
is_heading = |t| {
	since = t.since(Beats.header.players)
	since > -0.6 and since < 0.25
}

## Face first: where he is going when he goes with purpose (where his run
## still carries him while it is fast and against what he wants, so he
## turns once he has slowed), else the ball; until the goal never further
## off the ball than his eyes turn, so no defender faces his own goal and
## a man backing up for the ball does it with his eyes on it; once it is
## dead, where he stands.
travel_face : Steer.Plane, { look : F32, vel : Steer.Plane, to_ball : Steer.Plane, is_dead : Bool } -> [Toward(Steer.Plane), Keeps]
travel_face = |want, at|
	if Steer.length(want) > travel {
		is_carried = Steer.length(at.vel) > carried_speed and Steer.dot(at.vel, want) < 0.0
		way = if (is_carried) at.vel else want
		if !at.is_dead {
			# Going away from the ball he turns side on, with the ball on the
			# side his eyes are already turned to, so he never swings his back
			# across it.
			ball_yaw = Steer.yaw_of(at.to_ball)
			most = Mind.look_most
			off = Steer.turn_between(ball_yaw, Steer.yaw_of(way))
			side = if (at.look < 0.0) 1.0 else -1.0
			held = if (off.abs() < most) off else side * most
			Toward(Steer.direction_of(ball_yaw + held))
		} else {
			Toward(way)
		}
	} else if at.is_dead {
		Keeps
	} else {
		Toward(at.to_ball)
	}

## Where his eyes are before the kick: on the ball mostly, and in his own
## rhythm on a man for `away` seconds of every `every` (and `stagger` more
## for each man in turn): a marker on his man, the rest on the opponent
## nearest him as he saw him. The taker, once he has set the ball down,
## surveys the attackers in the box, one after another, `survey` seconds
## on each.
glanced_at : Play.Player, Mind.Moment -> Steer.Plane
glanced_at = |p, m| {
	spot = Steer.flat(Play.cast.spot)
	t = m.now.to_seconds()
	reaction = Body.mobility_of(p.who).reaction
	match p.role {
		Kicker(taker) =>
			if Beats.players_time(m.now).since(taker.places) > glance.settled {
				k = Ease.floor(Ease.cycle_time(t, glance.survey * 5.0) / glance.survey).to_u64_wrap()
				runner = [Who.Scorer, Who.Decoy, Who.FarRunner, Who.Screener, Who.EdgeHome].get(k) ?? Who.Scorer
				seen_place(m, { who: runner, ago: reaction })
			} else {
				spot
			}
		_ => {
			every = glance.every + glance.stagger * (p.index % 5).to_f32()
			into = Ease.cycle_time(t + glance.offset * p.index.to_f32(), every)
			if into >= glance.away {
				spot
			} else {
				match p.role {
					Defender(Marks(mark)) => seen_place(m, { who: mark.who, ago: reaction })
					_ => nearest_opponent(p, { moment: m, ago: reaction }) ?? spot
				}
			}
		}
	}
}

## How far ahead a man's eyes read the ball's flight, in Written seconds.
eyes_lead : F32
eyes_lead = 0.08

## The glances off a live ball (Mind.is_glancing), in Written seconds.
live_glance : { every : F32, stagger : F32, away : F32 }
live_glance = { every: 0.9, stagger: 0.15, away: 0.2 }

## The glances before the kick (glanced_at), in seconds.
glance : { every : F32, stagger : F32, offset : F32, away : F32, settled : F32, survey : F32 }
glance = { every: 2.4, stagger: 0.35, offset: 0.77, away: 0.9, settled: 1.0, survey: 0.8 }

## The opponent nearest a man, as he saw him `ago` seconds back (not the
## taker, who is out at the corner).
nearest_opponent : Play.Player, { moment : Mind.Moment, ago : F32 } -> Try(Steer.Plane, [NoneSeen])
nearest_opponent = |p, look| {
	me = seen_place(look.moment, { who: p.who, ago: 0.0 })
	Who.all.keep_if(|w| (Play.player(w)).side != p.side and w != Who.Taker).map(|w| seen_place(look.moment, { who: w, ago: look.ago })).sort_with(|a, b| compare_floats(distance(me, a) - distance(me, b))).first().map_err(|_| NoneSeen)
}

## How far from under the ball a man can be at the top of his jump and
## still head it.
jump_reach : F32
jump_reach = 0.8

## How much higher than his head standing a man needs the ball before he
## jumps for it.
leap : F32
leap = 0.5

## Arm's length, from a man's centre.
arm : F32
arm = 0.8

## How hard a push in the air knocks a man aside, in m/s.
push_speed : F32
push_speed = 3.0

## Where an attacker works for position before the kick: darting off his
## spot and back, again and again, each dart a new way and each man on his
## own rhythm, to lose his marker; the scorer's last dart is away from his
## run.
feint_place : Play.Player, Written -> [Feints(Steer.Plane), Still]
feint_place = |p, now| {
	since = Beats.players_time(now).since(Beats.kick.players) - feint.from
	cycle = feint.span + feint.stagger * (p.index % 4).to_f32()
	count = Ease.floor(since / cycle)
	u = since / cycle - count
	if since <= 0.0 or since >= -feint.from - feint.ends {
		Still
	} else {
		last = Ease.floor((-feint.from - feint.ends) / cycle) - 1.0
		angle = match p.role {
			Attacker(HeadsTheBall) if count >= last => F32.pi
			_ => 1.7 * p.index.to_f32() + 2.4 * count
		}
		place = spot_of(p, now)
		reach = feint.size * (F32.pi * u).sin()
		dart = |a| { x: place.x + feint.size * a.cos(), z: place.z + feint.size * a.sin() }
		# A dart that would take him into a teammate's space goes the other way.
		is_crowded = |at| Play.cast.players.any(|o| o.who != p.who and o.side == p.side and Mind.is_in_the_box(o) and distance(at, spot_of(o, now)) < teammate_space)
		way = if (is_crowded(dart(angle))) angle + F32.pi else angle
		Feints({ x: place.x + reach * way.cos(), z: place.z + reach * way.sin() })
	}
}

## Working for position before the kick: from `from` players' seconds
## before it until `ends` before it, darts of `span` seconds (and
## `stagger` more for each man in turn), each `size` metres out.
feint : { from : F32, ends : F32, span : F32, stagger : F32, size : F32 }
feint = { from: -9.0, ends: 0.2, span: 0.9, stagger: 0.12, size: 1.1 }

## Where a man in the box means to be before the kick: where his path will
## take him a moment ahead (he gets there with pace, not in time with it),
## and the box spread out from its middle.
spot_of : Play.Player, Written -> Steer.Plane
spot_of = |p, now| {
	ahead = Steer.flat(Mind.path_place(p, now.plus(jostle.lead)))
	{ x: jostle.middle.x + (ahead.x - jostle.middle.x) * jostle.spread, z: jostle.middle.z + (ahead.z - jostle.middle.z) * jostle.spread }
}

## The jostle before the kick: how far ahead on his path a man makes for,
## in seconds; the box's middle; and how much wider than the story's places
## the box spreads.
jostle : { lead : F32, middle : Steer.Plane, spread : F32 }
jostle = { lead: 0.8, middle: { x: 0.0, z: 10.0 }, spread: 1.2 }

## An attacker before the kick: on his path, feinting in his turn.
jostling : Play.Player, Written -> Mind.Intent
jostling = |p, now|
	match feint_place(p, now) {
		Feints(place) => Feint(place)
		Still => FollowPath
	}

## A zonal man's place: his zone, shaded toward the ball, and stepped
## toward the attacker nearest it as he saw him a reaction ago, to stand in
## his way (`zone_step` at most).
zone_held : Play.Player, Mind.Moment -> Steer.Plane
zone_held = |p, m| {
	# His zone is where he stands for the kick; his path's later places are
	# the walk back after the goal, not his zone.
	zone = spot_of(p, if (m.now < Story.kick_at) m.now else Story.kick_at)
	toward = Steer.unit_or(Steer.minus(Steer.flat(Play.cast.spot), zone), { x: 0.0, z: 0.0 })
	# Before the kick he never stands still: he shifts his weight along his
	# line, toward the ball and back, in his own rhythm.
	sway =
		if m.now < Story.kick_at {
			phase = 2.0 * F32.pi * m.now.to_seconds() / (zone_sway.every + 0.2 * (p.index % 3).to_f32()) + p.index.to_f32()
			Steer.scaled(toward, zone_sway.size * phase.sin())
		} else {
			{ x: 0.0, z: 0.0 }
		}
	reaction = Body.mobility_of(p.who).reaction
	attackers = Play.cast.players.keep_if(|o| o.side == Roc and o.who != Who.Taker).map(|o| seen_place(m, { who: o.who, ago: reaction }))
	held = |shift| {
		shaded = Steer.plus(Steer.plus(zone, Steer.scaled(toward, 0.4)), shift)
		nearest = attackers.sort_with(|a, b| compare_floats(distance(shaded, a) - distance(shaded, b))).first()
		match nearest {
			Ok(man) => Steer.plus(shaded, Steer.capped(Steer.scaled(Steer.minus(man, shaded), 0.6), zone_step))
			Err(_) => shaded
		}
	}
	# A shift that would take him into a teammate's space he holds back.
	mates = Play.cast.players.keep_if(|o| o.who != p.who and o.side == p.side and o.role != Goalie).map(|o| seen_place(m, { who: o.who, ago: reaction }))
	swayed = held(sway)
	if (mates.any(|o| distance(swayed, o) < teammate_space)) held({ x: 0.0, z: 0.0 }) else swayed
}

## A zonal man's weight shift before the kick, toward the ball and back
## along his line: `size` metres either way,
## once every `every` seconds or so.
zone_sway : { size : F32, every : F32 }
zone_sway = { size: 0.4, every: 1.6 }

## How far a zonal man steps out of his zone toward an attacker.
zone_step : F32
zone_step = 1.6

## Going for the ball, timed to the last moment: he holds where he stands
## while he has time in hand, then goes, to surprise his man.
going_for : Play.Player, { chase : { meet : Steer.Plane, at : Written }, body : Mind.Mover, now : Written } -> Mind.Intent
going_for = |p, at| {
	needs = time_to(p, { from: at.body.motion.at, to: at.chase.meet })
	if (at.chase.at.since(at.now) > needs + in_hand) Hold(at.body.motion.at) else GoForBall(at.chase)
}

## The time a man keeps in hand when he times his run to the last moment.
in_hand : F32
in_hand = 0.2

## Whether the kicker is setting up at the ball for his kick at `t`.
is_setting_up : PlayersTime -> Bool
is_setting_up = |t| {
	since = t.since(Beats.kick.players)
	since > -0.6 and since < 0.12
}

## His plan, made when he first sees the ball in the air. The man the set
## piece is for goes for the header; any other man goes for the ball if he
## can meet its flight within reach and no teammate can be there sooner;
## the kicker and the keeper keep to their own.
plan_for : Play.Player, { body : Mind.Mover, moment : Mind.Moment } -> Mind.Plan
plan_for = |p, at| {
	m = at.moment
	match p.role {
		Kicker(_) | Goalie => Covers
		Attacker(HeadsTheBall) => {
			at_header = Beats.written_at(Beats.header.players)
			Chases({ meet: Steer.flat(Mind.ball_at(at_header)), at: at_header })
		}
		_ =>
			match meeting(p, { from: at.body.motion.at, moment: m }) {
				Meets(chase) if is_first_of_his_side(p, { chase, moment: m, from: at.body.motion.at }) => Chases(chase)
				_ => Covers
			}
	}
}

## The first point of the ball's flight he can reach in time and head: low
## enough for his jump, and no farther than he can run, at a directed pace
## after his reaction, by the time the ball is there.
meeting : Play.Player, { from : Steer.Plane, moment : Mind.Moment } -> [Meets({ meet : Steer.Plane, at : Written }), Misses]
meeting = |p, at| {
	limits = Body.mobility_of(p.who)
	reach = Mind.reach_height(p.body)
	header = Beats.written_at(Beats.header.players)
	count = (header.since(at.moment.now) / look_ahead_step).max(0.0).to_u64_wrap() + 1
	found = List.repeat({}, count).map_with_index(|_, i| at.moment.now.plus(look_ahead_step * i.to_f32())).keep_if(
		|t| {
			ball = Mind.ball_at(t)
			run = t.since(at.moment.now) - limits.reaction - 0.3
			ball.y <= reach and distance(at.from, Steer.flat(ball)) <= (directed * limits.top * run).max(0.0)
		},
	).first()
	match found {
		Ok(t) => Meets({ meet: Steer.flat(Mind.ball_at(t)), at: t })
		Err(_) => Misses
	}
}

## How finely he reads the ball's flight ahead, in Written seconds.
look_ahead_step : F32
look_ahead_step = 0.05

## Whether no teammate he sees can reach `meet` sooner than he can.
is_first_of_his_side : Play.Player, { chase : { meet : Steer.Plane, at : Written }, moment : Mind.Moment, from : Steer.Plane } -> Bool
is_first_of_his_side = |p, near| {
	mine = time_to(p, { from: near.from, to: near.chase.meet })
	Who.all.keep_if(|w| w != p.who).all(
		|w| {
			mate = Play.player(w)
			is_outfield = match mate.role {
				Kicker(_) | Goalie => Bool.False
				_ => Bool.True
			}
			if mate.side != p.side or !is_outfield {
				Bool.True
			} else {
				seen = seen_place(near.moment, { who: w, ago: Body.mobility_of(p.who).reaction })
				time_to(mate, { from: seen, to: near.chase.meet }) >= mine - 0.15
			}
		},
	)
}

## How long a man needs to run flat out from one place to another from a
## standing start: his reaction, then the run. His drive falls to nothing
## at top speed, so he covers top·(t - τ(1 - e^(-t/τ))) in t, τ = top/drive;
## a few rounds of t = d/top + τ(1 - e^(-t/τ)) solve it.
time_to : Play.Player, { from : Steer.Plane, to : Steer.Plane } -> F32
time_to = |p, way| {
	limits = Body.mobility_of(p.who)
	tau = limits.top / limits.drive
	flat = distance(way.from, way.to) / limits.top
	run = List.repeat({}, 4).fold(flat + tau, |t, _| flat + tau * (1.0 - Ease.exp(-t / tau)))
	limits.reaction + run
}

## The second ball: an attacker goes in front of the goal, between the
## posts, for a knock-down or a parry; a zonal man holds his zone
## (BEHAVIOR.md: "They're in the zone for a reason"), so he never follows
## the screener onto his own keeper; any other defender goes goal-side of
## the attacker nearest him, as he saw them.
second_ball : Play.Player, { body : Mind.Mover, moment : Mind.Moment } -> Mind.Intent
second_ball = |p, at| {
	me = at.body.motion.at
	match p.side {
		Roc => SecondBall({ x: me.x.max(-rebound_width).min(rebound_width), z: me.z.max(rebound_near).min(rebound_far) })
		Cpp if p.role == Defender(Zone) => Hold(zone_held(p, at.moment))
		Cpp => {
			reaction = Body.mobility_of(p.who).reaction
			attackers = Who.all.keep_if(|w| (Play.player(w)).side == Roc and w != Who.Taker)
			nearest = attackers.sort_with(|a, b| compare_floats(distance(me, seen_place(at.moment, { who: a, ago: reaction })) - distance(me, seen_place(at.moment, { who: b, ago: reaction })))).first()
			match nearest {
				Ok(who) => Mark(who)
				Err(_) => FollowPath
			}
		}
	}
}

## Where the second-ball spots lie: between the posts' width, and from 2.5
## to 6 m out from the goal line.
rebound_width : F32
rebound_width = 3.0

rebound_near : F32
rebound_near = 2.5

rebound_far : F32
rebound_far = 6.0

## The velocity an intent wants.
steered : Play.Player, { intent : Mind.Intent, body : Mind.Mover, moment : Mind.Moment } -> Steer.Plane
steered = |p, at| {
	limits = Body.mobility_of(p.who)
	me = at.body.motion
	arrive = |target, cap| Steer.arriving(me, { target, cap, braking: limits.braking })
	match at.intent {
		FollowPath => following(p, { body: at.body, now: at.moment.now, moment: at.moment })
		SetUp => setting_up(p, { body: at.body, now: at.moment.now })
		Feint(place) => arrive(place, limits.top)
		Mark(who) => marking(p, { who, body: at.body, moment: at.moment })
		Hold(place) => arrive(place, directed * limits.top)
		GoForBall(chase) => attacking(me, { chase, now: at.moment.now, top: limits.top })
		SecondBall(spot) => arrive(spot, directed * limits.top)
		Follows(place) => arrive(place, closes.pace)
		# The shortest way to his slot by the taker at the near corner: out of
		# the box on the near side, never round it or behind the goal. The
		# scorer runs flat out; the rest follow.
		Join(slot) => arrive(slot, if (p.role == Attacker(HeadsTheBall)) limits.top else directed * limits.top)
		WalksBack(place) => arrive(place, walk)
		JogsBack(place) => arrive(place, jog)
		Consoles(who) => {
			fallen = seen_place(at.moment, { who, ago: limits.reaction })
			arrive({ x: fallen.x, z: fallen.z + console_gap }, walk)
		}
		Lies => { x: 0.0, z: 0.0 }
	}
}

## Attacking the ball: at the meeting point when the ball is, on the move,
## at the pace that gets him there then (flat out if he is late).
attacking : Steer.Motion, { chase : { meet : Steer.Plane, at : Written }, now : Written, top : F32 } -> Steer.Plane
attacking = |me, at| {
	gap = Steer.minus(at.chase.meet, me.at)
	left = at.chase.at.since(at.now).max(Tracks.step_seconds)
	Steer.scaled(Steer.unit_or(gap, { x: 0.0, z: 0.0 }), at.top.min(Steer.length(gap) / left))
}

## Following his path: a still place arrived at, braking in time; a moving
## one tracked.
following : Play.Player, { body : Mind.Mover, now : Written, moment : Mind.Moment } -> Steer.Plane
following = |p, at| {
	limits = Body.mobility_of(p.who)
	before_kick = Beats.players_time(at.now) < Beats.kick.players
	place = Steer.flat(Mind.path_place(p, at.now))
	going = Mind.path_velocity(p, at.now)
	if before_kick and Mind.is_in_the_box(p) {
		Steer.arriving(at.body.motion, { target: Steer.plus(spot_of(p, at.now), mirrored(p, at.moment)), cap: limits.top, braking: limits.braking })
	} else if Steer.length(going) < 0.05 {
		Steer.arriving(at.body.motion, { target: place, cap: limits.top, braking: limits.braking })
	} else {
		Steer.tracking(at.body.motion, { target: place, target_vel: going, cap: limits.top })
	}
}

## A marker in the jostle mirrors his man: off his own spot as his man was
## off his, a reaction ago, so every feint and shuffle is answered a beat
## late (BEHAVIOR.md: "In the open jostling the offensive players are
## dancing around while the defenders just stand in one place"). Anyone
## else keeps to his spot.
mirrored : Play.Player, Mind.Moment -> Steer.Plane
mirrored = |p, m|
	match p.role {
		Defender(Marks(mark)) => {
			now = m.now
			reaction = Body.mobility_of(p.who).reaction
			seen = now.plus(-reaction)
			man = Play.player(mark.who)
			off = match feint_place(man, seen) {
				Feints(place) => Steer.minus(place, spot_of(man, seen))
				Still => { x: 0.0, z: 0.0 }
			}
			# A dart that would take him into a teammate's space he lets go.
			mine = Steer.plus(spot_of(p, now), off)
			is_crowded = Play.cast.players.any(|o| o.who != p.who and o.side == p.side and o.role != Goalie and distance(mine, seen_place(m, { who: o.who, ago: reaction })) < mirror_room)
			if (is_crowded) { x: 0.0, z: 0.0 } else off
		}
		_ => { x: 0.0, z: 0.0 }
	}

## How near a teammate a marker's mirrored dart may take him, in metres:
## the 2 m BEHAVIOR.md rule 7 keeps teammates apart, and a margin.
mirror_room : F32
mirror_room = 2.2

## The kicker's set-up: from his path onto the place behind the ball his
## kick is struck from.
setting_up : Play.Player, { body : Mind.Mover, now : Written } -> Steer.Plane
setting_up = |p, at| {
	t = Beats.players_time(at.now)
	set_up = Vec3.sub({ ..Play.cast.spot, y: 0.0 }, Quat.rotate(kick_ball_from_root, Path.facing_turn(Play.cast.chord)))
	near = Ease.window(t.since(Beats.kick.players), { from: -0.6, to: 0.12, fade_in: 0.45, fade_out: 0.3 })
	place = Vec3.lerp(Mind.path_place(p, at.now), set_up, near)
	going = Steer.scaled(Mind.path_velocity(p, at.now), 1.0 - near)
	Steer.tracking(at.body.motion, { target: Steer.flat(place), target_vel: going, cap: Body.mobility_of(p.who).top })
}

## Marking: goal-side of the man as he saw him a reaction ago, moving as
## he saw him move.
marking : Play.Player, { who : Who, body : Mind.Mover, moment : Mind.Moment } -> Steer.Plane
marking = |p, at| {
	reaction = Body.mobility_of(p.who).reaction
	seen = seen_place(at.moment, { who: at.who, ago: reaction })
	before = seen_place(at.moment, { who: at.who, ago: reaction + 0.1 })
	moving = { x: (seen.x - before.x) / 0.1, z: (seen.z - before.z) / 0.1 }
	to_goal = Path.flat_dir({ x: -seen.x, y: 0.0, z: -seen.z }, { x: 0.0, y: 0.0, z: -1.0 })
	target = { x: seen.x + to_goal.x * goal_side, z: seen.z + to_goal.z * goal_side }
	Steer.tracking(at.body.motion, { target, target_vel: moving, cap: Body.mobility_of(p.who).top })
}

## How long after the goal, on the players' clock, the beaten defenders
## turn away.
beaten_after : F32
beaten_after = 0.3

## The defender who goes to console his keeper: the man on the post, the
## nearest to him.
consoler : Who
consoler = Who.PostMan

## How far from the fallen keeper the consoler stands, out on the pitch.
console_gap : F32
console_gap = 0.75

## A walk, in m/s (facts.md).
walk : F32
walk = 1.4

## A beaten defender's beats after the goal, in Written seconds: he stares
## at the ball for `stare`, looks round at his teammates for `look`, each
## `stagger` more for each man in his own turn (Mind.beaten_phase).
beaten : { stare : F32, look : F32, stagger : F32 }
beaten = { stare: 1.1, look: 1.4, stagger: 0.17 }

## A slow jog, in m/s.
jog : F32
jog = 3.0

## The teammate nearest a man, as he saw him a reaction ago: an outfield
## man of his side.
teammate_seen : Play.Player, Mind.Moment -> Try(Steer.Plane, [NoneSeen])
teammate_seen = |p, m| {
	reaction = Body.mobility_of(p.who).reaction
	me = seen_place(m, { who: p.who, ago: 0.0 })
	Play.cast.players.keep_if(|o| o.who != p.who and o.side == p.side and o.role != Goalie).map(|o| seen_place(m, { who: o.who, ago: reaction })).sort_with(|a, b| compare_floats(distance(me, a) - distance(me, b))).first().map_err(|_| NoneSeen)
}

## The front of the goal, which the scoring side leaves after the goal and
## keeps out of: `half` metres either side of the goal's middle and from the
## line `depth` metres out.
goal_front : { half : F32, depth : F32 }
goal_front = { half: 5.5, depth: 10.0 }

## How far goal-side of his man a marker keeps.
goal_side : F32
goal_side = 0.6

## A directed run's share of a man's top speed (facts.md: match peaks are
## about 0.85 to 0.9 of a sprint test's).
directed : F32
directed = 0.85

## A push away from the three nearest men as he saw them a reaction ago,
## when they are inside his personal space.
avoidance : Mind.Mover, Mind.Moment -> Steer.Plane
avoidance = |b, m| {
	reaction = Body.mobility_of(b.who).reaction
	others = Who.all.keep_if(|w| w != b.who).map(|w| seen_place(m, { who: w, ago: reaction }))
	me = b.motion.at
	nearest = others.sort_with(|a, c| compare_floats(distance(me, a) - distance(me, c))).take_first(3)
	# Before the kick, teammates keep apart (BEHAVIOR.md: no two players
	# within 2 m but for a marker and his man, the screener and the keeper).
	side = (Play.player(b.who)).side
	mates =
		if m.now < Story.kick_at {
			Who.all.keep_if(|w| w != b.who and (Play.player(w)).side == side).map(|w| seen_place(m, { who: w, ago: reaction }))
		} else {
			[]
		}
	Steer.plus(Steer.separation(me, { others: nearest, space: personal_space }), Steer.scaled(Steer.separation(me, { others: mates, space: teammate_space }), teammate_push))
}

## The room teammates keep between them before the kick, in metres.
teammate_space : F32
teammate_space = 2.6

## How much harder than a stranger a teammate is kept off: before the kick
## the spacing is rehearsed, not a reflex.
teammate_push : F32
teammate_push = 3.0

## The room a player keeps round him, in metres.
personal_space : F32
personal_space = 0.9

## Where `who` was `ago` seconds before this step, as the tracks recorded
## him (his start before the tracks begin).
seen_place : Mind.Moment, { who : Who, ago : F32 } -> Steer.Plane
seen_place = |m, look| {
	back = (look.ago / Tracks.step_seconds + 0.5).to_u64_wrap()
	step = if (m.step > back) m.step - back else 0
	base = Tracks.offset({ step, who: Who.index(look.who), field: Tracks.place_x })
	{ x: m.run.tracks.get(base) ?? 0.0, z: m.run.tracks.get(base + 1) ?? 0.0 }
}

## Where the ball sits from the taker's root as he strikes it, in his frame.
kick_ball_from_root : Vec3.Vec3
kick_ball_from_root = { x: -0.1, y: 0.0, z: 0.56 }

distance : Steer.Plane, Steer.Plane -> F32
distance = |a, b| Steer.length({ x: a.x - b.x, z: a.z - b.z })

compare_floats : F32 -> [Before, Same, After]
compare_floats = |d| if (d < 0.0) Before else if (d > 0.0) After else Same
