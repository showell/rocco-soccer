app [init, launch, loaded, step, view] {
	linalg: "../rocco-engine/packages/linalg/main.roc",
	mesh: "../rocco-engine/packages/mesh/main.roc",
	pf: platform "../rocco-engine/platform/main.roc",
	roc: "0.1.0-rc1",
}

import Ball
import Beats
import Broadcast
import Director
import NetArt
import GraphicsLine
import Parts
import PitchArt
import Play
import PlayerArt
import Pose
import StandArt
import Who
import WallTime
import pf.Environment
import pf.Input
import pf.Key
import pf.Launch
import pf.Light
import pf.QueryResults
import pf.Scene
import pf.Vocabulary exposing [Command, Manifest]

## The broadcast so far: `wall` is the broadcast's clock, in seconds since
## the loop began (docs/BEATS.md's wall times), and `playing` says whether
## it runs. Space stops and starts it.
Model : { wall : WallTime, playing : [Playing, Paused] }

## The picture is 960 by 540 (16:9), as the JavaScript scene's is.
launch : Vocabulary.Config -> Vocabulary.Launch
launch = |_config| {
	..Launch.default,
	window: {
		..Launch.default.window,
		title: "Rocco Soccer",
		width: 960,
		height: 540,
	},
	step_hz: 60,
}

init : Vocabulary.Config -> { model : Model, commands : List(Command) }
init = |_config| {
	model: { wall: Broadcast.loop_start, playing: Playing },
	commands: [Log(GraphicsLine.palette_line)],
}

loaded : Model, Str, Manifest -> Model
loaded = |model, _pack, _manifest| model

## Each step the clock runs on (unless paused), and the step logs the
## broadcast's graphics for the page to draw (GraphicsLine.line_at). While
## paused, the left and right arrows step back and on a frame (ten with
## shift), wrapping round the loop.
step : Model, Vocabulary.Input, Vocabulary.QueryResults, F32 -> Stepped
step = |model, input, _results, dt| {
	playing = if (Key.pressed(input, Space)) toggled(model.playing) else model.playing
	wall = match playing {
		Playing => Broadcast.wall_after(model.wall, dt)
		Paused => {
			by = frames_stepped(input)
			if (by == 0) model.wall else Broadcast.stepped(model.wall, by)
		}
	}
	{ model: { wall, playing }, commands: [Log(GraphicsLine.line_at(Broadcast.moment_at(wall), playing))] }
}

## The frames the arrows step by this step: right on, left back, ten at a
## time with either shift held.
frames_stepped : Vocabulary.Input -> I64
frames_stepped = |input| {
	size = if (Key.held(input, LeftShift) or Key.held(input, RightShift)) 10 else 1
	on = if (Key.pressed(input, Right)) size else 0
	back = if (Key.pressed(input, Left)) size else 0
	on - back
}

## A step's answer: the model and the commands for the host.
Stepped : { model : Model, commands : List(Command) }

toggled : [Playing, Paused] -> [Playing, Paused]
toggled = |playing|
	match playing {
		Playing => Paused
		Paused => Playing
	}

## A sunny afternoon: a pale sky, a sky light for the shaded sides and the
## sun high over the near stand, behind the broadcast camera's right
## shoulder.
view : Model -> Vocabulary.Scene
view = |model| {
	moment = Broadcast.moment_at(model.wall)
	lights = [
		Light(
			Light.ambient({
				r: 0.34,
				g: 0.37,
				b: 0.44,
			}),
		),
		Light(
			Light.sun(
				{
					x: -0.45,
					y: -0.8,
					z: 0.35,
				},
				{
					r: 3.2,
					g: 3.0,
					b: 2.5,
				},
			),
		),
	]
	{
		..Scene.empty,
		camera: Director.camera_at(moment),
		nodes: List.join([lights, scene_nodes(moment)]),
		environment: {
			..Environment.default,
			clear: {
				r: 0.47,
				g: 0.56,
				b: 0.67,
			},
			tone_map: Neutral,
		},
	}
}

## Everything in the picture at a moment, each kind with its own draw ids.
scene_nodes : Broadcast.Moment -> List(Vocabulary.Node)
scene_nodes = |moment| {
	ball_at = Ball.ball_at(moment.story)
	ball = PitchArt.ball_part(ball_at, 9.0 * moment.story.to_seconds())
	players = Play.cast.players.map_with_index(
		|p, i| {
			posed = Pose.pose_at(
				p,
				{
					t: moment.players,
					story: moment.story,
					ball: Seen(ball_at),
				},
			)
			Parts.nodes(PlayerArt.player_pieces(p, posed), player_ids + player_id_span * i)
		},
	)
	List.join([
		[Parts.node(ball, 1), Parts.node(PitchArt.flag_cloth_at(moment.story), 2)],
		players.join(),
		Parts.nodes(PitchArt.still_parts, pitch_ids),
		Parts.nodes(NetArt.net_parts_at(moment.story), net_ids),
		Parts.nodes(StandArt.stand_parts_at(moment.story), stand_ids),
	])
}

## Where each kind's draw ids start. The ball is 1 and the corner flag's
## cloth 2; each player has `player_id_span` ids from `player_ids` on; the
## tests below hold every kind inside its range at its fullest.
player_ids : U64
player_ids = 1000

player_id_span : U64
player_id_span = 100

pitch_ids : U64
pitch_ids = 100000

net_ids : U64
net_ids = 110000

stand_ids : U64
stand_ids = 120000

# Each kind fits its range: the players (the scorer has the most pieces)
# below the pitch's, the pitch below the net's, the net below the stands',
# the stands at their fullest have the rest.
expect {
	scorer = Play.player(Who.Scorer)
	pieces = PlayerArt.player_pieces(
		scorer,
		Pose.pose_at(
			scorer,
			{
				t: Beats.start.players,
				story: Beats.start.story,
				ball: Unseen,
			},
		),
	).len()
	pieces <= player_id_span and player_ids + player_id_span * Who.all.len() <= pitch_ids
}
expect pitch_ids + PitchArt.still_parts.len() <= net_ids

## A step of the game with `keys` pressed (and `held` held), a 60th of a
## second long, from `model`.
stepped_with : Model, { pressed : List(Key), held : List(Key) } -> Model
stepped_with = |model, keys| {
	input = { ..Input.empty, pressed: keys.pressed.map(Key.code), held: List.concat(keys.held, keys.pressed).map(Key.code) }
	(step(model, input, QueryResults.empty, 1.0 / 60.0)).model
}

paused_at : U64 -> Model
paused_at = |frame| { wall: Broadcast.frame_start(frame), playing: Paused }

frame_of : Model -> U64
frame_of = |model| Broadcast.frame_at(model.wall)

# Paused, the arrows step a frame, ten with either shift, wrapping round.
expect frame_of(stepped_with(paused_at(637), { pressed: [Right], held: [] })) == 638
expect frame_of(stepped_with(paused_at(637), { pressed: [Left], held: [] })) == 636
expect frame_of(stepped_with(paused_at(637), { pressed: [Right], held: [LeftShift] })) == 647
expect frame_of(stepped_with(paused_at(637), { pressed: [Left], held: [RightShift] })) == 627
expect frame_of(stepped_with(paused_at(0), { pressed: [Left], held: [] })) == 2054
expect frame_of(stepped_with(paused_at(2054), { pressed: [Right], held: [] })) == 0
# Paused with no key, or with up or down, the picture holds still.
expect stepped_with(paused_at(637), { pressed: [], held: [] }) == paused_at(637)
expect stepped_with(paused_at(637), { pressed: [Up, Down], held: [] }) == paused_at(637)
# Playing, the arrows do nothing: the clock runs on its 60th of a second.
expect {
	playing = { wall: Broadcast.frame_start(637), playing: Playing }
	stepped_with(playing, { pressed: [Left], held: [] }) == stepped_with(playing, { pressed: [], held: [] })
}
# Space pauses and resumes.
expect stepped_with({ wall: Broadcast.loop_start, playing: Playing }, { pressed: [Space], held: [] }).playing == Paused
expect stepped_with(paused_at(637), { pressed: [Space], held: [] }).playing == Playing
expect net_ids + NetArt.net_parts_at(Beats.goal.story).len() <= stand_ids
