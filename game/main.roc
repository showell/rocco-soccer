app [init, launch, loaded, step, view] {
	linalg: "../rocco-engine/packages/linalg/main.roc",
	mesh: "../rocco-engine/packages/mesh/main.roc",
	pf: platform "../rocco-engine/platform/main.roc",
	roc: "0.1.0-rc1",
}

import Broadcast
import Director
import PitchArt
import pf.Key
import pf.Launch
import pf.Light
import pf.Scene
import pf.Vocabulary exposing [Command, Manifest]

## The broadcast so far: `wall` is the broadcast's clock, in seconds since
## the loop began (docs/BEATS.md's wall times), and `playing` says whether
## it runs. Space stops and starts it.
Model : { wall : F32, playing : [Playing, Paused] }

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
init = |_config| { model: { wall: 0.0, playing: Playing }, commands: [] }

loaded : Model, Str, Manifest -> Model
loaded = |model, _pack, _manifest| model

step : Model,
Vocabulary.Input,
Vocabulary.QueryResults,
F32 -> {
	model : Model,
	commands : List(Command),
}
step = |model, input, _results, dt| {
	playing = if (Key.pressed(input, Space)) toggled(model.playing) else model.playing
	wall = if (playing == Playing) Broadcast.wall_after(model.wall, dt) else model.wall
	{ model: { wall, playing }, commands: [] }
}

toggled : [Playing, Paused] -> [Playing, Paused]
toggled = |playing|
	match playing {
		Playing => Paused
		Paused => Playing
	}

## The sunny afternoon: a pale sky behind the stadium, a sky light for the
## shaded sides and the sun high to one side.
view : Model -> Vocabulary.Scene
view = |model| {
	nodes = List.concat(
		[
			Light(
				Light.ambient({
					r: 0.32,
					g: 0.36,
					b: 0.42,
				}),
			),
			Light(
				Light.sun(
					{
						x: -0.35,
						y: -0.85,
						z: 0.4,
					},
					{
						r: 3.6,
						g: 3.4,
						b: 3.0,
					},
				),
			),
		],
		PitchArt.pitch_draws,
	)
	{
		..Scene.empty,
		camera: Director.camera_at(Broadcast.moment_at(model.wall)),
		nodes,
		environment: {
			..Scene.empty.environment,
			clear: {
				r: 0.42,
				g: 0.55,
				b: 0.72,
			},
		},
	}
}
