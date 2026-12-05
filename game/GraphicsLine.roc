## The broadcast's graphics as the lines the page reads (game/web/index.html):
## Overlay decides what shows; this writes it down, every field by name, in
## the one place the names are written. The page reads `gfx.<name>` and
## `palette.<name>`, and scripts/build_web.shale holds its names to the ones
## written here.
import Broadcast
import Overlay
import Stinger
import Story
import Teams

GraphicsLine := [].{

	## The graphics at a moment as the line the page reads: `gfx`, then each
	## field as `name=value`, separated by `|`. These names are the page's
	## (game/web/index.html reads `gfx.<name>`; scripts/build_web.shale holds
	## the two to each other).
	line_at : Broadcast.Moment -> Str
	line_at = |moment| {
		g = Overlay.graphics_at(moment)
		flash = g.flash
		score_fill = hex_of({
			r: 255.0,
			g: 242.0 - 32.0 * flash,
			b: 246.0 - 200.0 * flash,
		})
		stinger = match g.stinger {
			NoStinger => [
				field("bands", "none"),
				field("ball_show", "0"),
				field("ball_spin", "0"),
			]
			Stinger(u) => {
				edges = Stinger.edges_at(
					u,
					picture,
				).map(|e| "${e.back.to_str()},${e.front.to_str()}")
				ball = Stinger.ball_at(u)
				[
					field("bands", Str.join_with(edges, ";")),
					field("ball_show", ball.show.to_str()),
					field("ball_spin", ball.spin.to_str()),
				]
			}
		}
		fields = List.concat(
			[
				field("goal", g.goal.text),
				field("goal_alpha", g.goal.alpha.to_str()),
				field("clock", g.clock),
				field("added", g.added),
				field("home", Story.bug.home),
				field("score", g.score),
				field("away", Story.bug.away),
				field("score_fill", score_fill),
				field("score_scale", (1.0 + 0.12 * flash).to_str()),
				field("badge", g.badge),
				field("blink", if (g.is_blinking) "1" else "0"),
				field("word", g.stinger_word.to_str()),
				field("strap_title", g.strap.title),
				field("strap_line", g.strap.line),
				field("strap_alpha", g.strap.alpha.to_str()),
				field("fade", g.fade.to_str()),
				field("wall", moment.wall.to_seconds().to_str()),
			],
			stinger,
		)
		Str.join_with(List.prepend(fields, "gfx"), "|")
	}

	## The graphics' picture size and colours, as the line the page reads
	## once, when the game starts: `palette`, then `name=value` fields
	## (the page reads `palette.<name>`).
	palette_line : Str
	palette_line = {
		fields = [
			field("width", GraphicsLine.picture.width.to_str()),
			field("height", GraphicsLine.picture.height.to_str()),
			field("home_fill", hex_of_u64(Teams.roc_screen)),
			field("away_fill", hex_of_u64(Teams.cpp_screen)),
			field("badge_fill", hex_of_u64(Teams.cpp_screen)),
			field("strap_title_fill", hex_of_u64(Teams.roc_screen)),
			field("white", "#ffffff"),
			field("black", "#000000"),
			field("dark", "#10161f"),
			field("light", "#f2f4f6"),
			field("gold", "#ffd21f"),
			field("goal_edge", "#2e1270"),
			field("band_red", "#c4161e"),
			field("band_gold", "#ffc61c"),
			field("band_navy", "#0c1632"),
			field("ball_white", "#f0f0ec"),
			field("ball_patch", "#0e0e12"),
			field("word_drop", hex_of_u64(Teams.cpp_screen)),
		]
		Str.join_with(List.prepend(fields, "palette"), "|")
	}

	## The graphics' picture: the JavaScript scene's fixed 960 by 540, which
	## the page scales to the window with the 3D picture under it.
	picture : { width : F32, height : F32 }
	picture = { width: 960.0, height: 540.0 }

}

## A field of a line the page reads.
field : Str, Str -> Str
field = |name, value| "${name}=${value}"

## A colour of 0 to 255 a channel as `#rrggbb`, each channel rounded.
hex_of : {
	r : F32,
	g : F32,
	b : F32,
} -> Str
hex_of = |c| {
	byte = |v| (v + 0.5).max(0.0).min(255.0).to_u64_wrap()
	hex_of_u64(byte(c.r) * 65536 + byte(c.g) * 256 + byte(c.b))
}

## A colour given as 0xRRGGBB as `#rrggbb`.
hex_of_u64 : U64 -> Str
hex_of_u64 = |colour| {
	places = [1048576, 65536, 4096, 256, 16, 1]
	digits = places.map(|place| hex_digit((colour // place) % 16))
	"#${Str.join_with(digits, "")}"
}

hex_digit : U64 -> Str
hex_digit = |d|
	match ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "a", "b", "c", "d", "e", "f"].get(d) {
		Ok(digit) => digit
		Err(_) => crash "Overlay.hex_digit: a digit past 15"
	}

expect hex_of_u64(0x612BDE) == "#612bde"
expect hex_of({
	r: 255.0,
	g: 210.0,
	b: 46.0,
}) == "#ffd22e"
