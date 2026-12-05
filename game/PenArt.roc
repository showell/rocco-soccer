## The analyst's pen, drawn on the grass in the first replay, from the
## JavaScript scene's `emit_pen`: the scorer's run as a dashed yellow
## trail, a yellow ring under him, a red ring under the marker he loses and
## a dashed white line between them, the gap he made. It all fades once the
## ball is headed: Rocco's draws have no alpha, so a fading stroke thins.
import Beats
import Ease
import Parts
import Play
import Runs
import Story
import StoryTime
import linalg.Vec3

PenArt := [].{

	## The pen's strokes at story time `t`.
	pen_parts_at : StoryTime -> List(Parts.Part)
	pen_parts_at = |t| {
		from = Beats.story_time(Story.pen.from)
		lifting = Ease.smoothstep((t.since(Beats.header.story) - 0.15) / 0.35)
		ink = Ease.smoothstep(t.since(from) / 0.3) * (1.0 - lifting)
		if ink <= 0.004 {
			[]
		} else {
			who = Play.player(Story.pen.who)
			now = Beats.players_at(t)
			here = Runs.place_at(who, now)
			marker = Runs.place_at(Play.player(Story.pen.lost), now)
			List.join([
				trail(who, { from, to: t, ink }),
				ring({ at: here, radius: 0.75 }, { tint: yellow, ink }),
				ring({ at: marker, radius: 0.65 }, { tint: red, ink }),
				gap({ from: marker, to: here }, ink),
			])
		}
	}
}

yellow : Parts.Rgb
yellow = {
	r: 1.0,
	g: 0.78,
	b: 0.04,
}

red : Parts.Rgb
red = {
	r: 1.0,
	g: 0.3,
	b: 0.25,
}

white : Parts.Rgb
white = {
	r: 0.95,
	g: 0.95,
	b: 0.95,
}

## A stroke of the pen on the grass from one place to another.
stroke : { from : Vec3.Vec3, to : Vec3.Vec3 }, { width : F32, tint : Parts.Rgb } -> Parts.Part
stroke = |ends, look| {
	lifted = { from: { ..ends.from, y: 0.03 }, to: { ..ends.to, y: 0.03 } }
	rod = Parts.rod(
		{
			shape: Cube,
			width: look.width,
			tint: look.tint,
		},
		lifted,
	)
	{
		..rod,
		size: { ..rod.size, z: 0.01 },
		casts_shadow: Bool.False,
	}
}

## The run since `from`, every other step of 0.06 s drawn, so it dashes.
trail : Play.Player,
{
	from : StoryTime,
	to : StoryTime,
	ink : F32,
} -> List(Parts.Part)
trail = |who, run| {
	# The steps of 0.06 s to `to`, every other one drawn, from the first.
	steps = (run.to.since(run.from) / 0.06).max(0.0).to_u64_wrap()
	indices((steps + 1) // 2).map(
		|k| {
			a = run.from.plus(0.12 * k.to_f32())
			place = |s| Runs.place_at(who, Beats.players_at(s))
			ends = { from: place(a), to: place(a.plus(0.06)) }
			stroke(ends, { width: 0.12 * run.ink, tint: yellow })
		},
	)
}

## A ring of twenty strokes round a place.
ring : { at : Vec3.Vec3, radius : F32 }, { tint : Parts.Rgb, ink : F32 } -> List(Parts.Part)
ring = |circle, look| {
	on_ring = |k| {
		angle = 2.0 * F32.pi * k.to_f32() / 20.0
		Vec3.add(
			circle.at,
			{
				x: circle.radius * angle.cos(),
				y: 0.0,
				z: circle.radius * angle.sin(),
			},
		)
	}
	indices(20).map(
		|k| stroke(
			{ from: on_ring(k), to: on_ring(k + 1) },
			{ width: 0.09 * look.ink, tint: look.tint },
		),
	)
}

## The gap from the marker to the scorer, dashed in four.
gap : { from : Vec3.Vec3, to : Vec3.Vec3 }, F32 -> List(Parts.Part)
gap = |ends, ink|
	[0.0, 2.0, 4.0, 6.0].map(
		|g| {
			dash = {
				from: Vec3.lerp(ends.from, ends.to, g / 8.0),
				to: Vec3.lerp(ends.from, ends.to, (g + 1.0) / 8.0),
			}
			stroke(dash, { width: 0.08 * ink, tint: white })
		},
	)

## The numbers 0 up to `n`, not counting `n`.
indices : U64 -> List(U64)
indices = |n| List.repeat({}, n).map_with_index(|_, i| i)

# The pen is down after the scorer starts his run and gone after the header.
expect PenArt.pen_parts_at(StoryTime.from_seconds(0.5)).len() == 0
# At 2.0 s: nine dashes of trail (18 steps of 0.06 s since 0.9), two rings
# of twenty and the gap's four dashes.
expect PenArt.pen_parts_at(StoryTime.from_seconds(2.0)).len() == 9 + 20 + 20 + 4
expect PenArt.pen_parts_at(Beats.header.story.plus(0.6)).len() == 0
