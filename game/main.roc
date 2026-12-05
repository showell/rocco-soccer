app [init, launch, loaded, step, view] {
	linalg: "../rocco-engine/packages/linalg/main.roc",
	mesh: "../rocco-engine/packages/mesh/main.roc",
	pf: platform "../rocco-engine/platform/main.roc",
	roc: "0.1.0-rc1",
}

import Ball
import Broadcast
import Director
import NetArt
import Overlay
import Parts
import PenArt
import PitchArt
import Play
import PlayerArt
import Pose
import StandArt
import WallTime
import linalg.Quat
import pf.Environment
import pf.Key
import pf.Launch
import pf.Light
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
init = |_config| { model: { wall: Broadcast.loop_start, playing: Playing }, commands: [] }

loaded : Model, Str, Manifest -> Model
loaded = |model, _pack, _manifest| model

## Each step the clock runs on (unless paused), and the step logs the
## broadcast's graphics for the page to draw (Overlay.line_at).
step : Model, Vocabulary.Input, Vocabulary.QueryResults, F32 -> Stepped
step = |model, input, _results, dt| {
	playing = if (Key.pressed(input, Space)) toggled(model.playing) else model.playing
	wall = if (playing == Playing) Broadcast.wall_after(model.wall, dt) else model.wall
	{ model: { wall, playing }, commands: [Log(Overlay.line_at(Broadcast.moment_at(wall)))] }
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
	moment = Broadcast.moment_at(Broadcast.picture_wall_at(model.wall))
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
	ball_look = {
		shape: Sphere,
		tint: {
			r: 0.9,
			g: 0.9,
			b: 0.88,
		},
	}
	ball = { ..Parts.at(
		ball_look,
		{
			pos: ball_at,
			size: {
				x: Play.ball_size,
				y: Play.ball_size,
				z: Play.ball_size,
			},
		},
	), rot: Quat.from_yaw(9.0 * moment.story.to_seconds()) }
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
			Parts.nodes(PlayerArt.player_pieces(p, posed), 1000 + 100 * i)
		},
	)
	# The analyst's pen is drawn in the far-side replay alone.
	pen = if (moment.shot == FarSide) PenArt.pen_parts_at(moment.story) else []
	List.join([
		[Parts.node(ball, 1), Parts.node(PitchArt.flag_cloth_at(moment.story), 2)],
		players.join(),
		Parts.nodes(PitchArt.still_parts, 100000),
		Parts.nodes(NetArt.net_parts_at(moment.story), 110000),
		Parts.nodes(StandArt.stand_parts_at(moment.story), 120000),
		Parts.nodes(pen, 130000),
	])
}
