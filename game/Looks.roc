## How each player looks, the one table of it: his skin's shade (three
## tones), his hair (bald, or a colour and a style), his height (as a share of
## the average man's, Body.of_height) and the number on his shirt's back.
## Every player can be told apart: on each side no two men share a shade and
## a head of hair, and the three shades are on both sides. The scorer keeps
## his look: fair, red hair and a beard (the only man with either), No. 9, of
## average height. PlayerArt draws all of it; Squads gives each man his body
## from his height.
import Who

Looks := [].{

	## A player's look.
	Look : {
		shade : Shade,
		hair : Hair,
		height : F32,
		number : U64,
	}

	## A skin's shade: white, brown or black.
	Shade : [Fair, Brown, Dark]

	## A head of hair: none, or a colour in a style.
	Hair : [Bald, Hair({ colour : HairColour, style : Style })]

	HairColour : [Black, DarkBrown, Blond, Red]

	## Cropped close over the top and back; a rounded afro; or the scorer's
	## crop with a beard round the jaw.
	Style : [Crop, Afro, CropAndBeard]

	## The table: each man's look. Heights run from 0.94 to 1.06 of the
	## average man (Body.average, 1.8 m or so), the centre-backs and the keeper
	## tall; numbers are the ones men in these roles wear.
	look_of : Who -> Look
	look_of = |who|
		match who {
			# ROC: a winger takes the corner; the No. 9 heads it in; a centre-back
			# up for the set piece screens the keeper; a holding midfielder waits
			# at the edge.
			Taker => { shade: Fair, hair: Bald, height: 0.97, number: 7 }
			Scorer => { shade: Fair, hair: Hair({ colour: Red, style: CropAndBeard }), height: 1.0, number: 9 }
			Decoy => { shade: Dark, hair: Bald, height: 1.03, number: 11 }
			FarRunner => { shade: Brown, hair: Hair({ colour: Black, style: Crop }), height: 0.95, number: 8 }
			Screener => { shade: Dark, hair: Hair({ colour: Black, style: Afro }), height: 1.06, number: 5 }
			EdgeHome => { shade: Brown, hair: Bald, height: 0.98, number: 6 }
			# CPP: the centre-backs mark, the full-backs mark and hold the post,
			# midfielders hold the zones and the edge, the keeper is No. 1.
			Marker => { shade: Dark, hair: Bald, height: 1.05, number: 4 }
			DecoyMarker => { shade: Fair, hair: Hair({ colour: DarkBrown, style: Crop }), height: 0.96, number: 3 }
			PostMan => { shade: Brown, hair: Bald, height: 0.94, number: 2 }
			ZonalA => { shade: Fair, hair: Bald, height: 1.04, number: 5 }
			ZonalB => { shade: Dark, hair: Hair({ colour: Black, style: Crop }), height: 1.02, number: 6 }
			EdgeAway => { shade: Brown, hair: Hair({ colour: Black, style: Afro }), height: 0.97, number: 8 }
			Keeper => { shade: Fair, hair: Hair({ colour: Blond, style: Crop }), height: 1.06, number: 1 }
		}

	## A shade's colour, 0 to 1 a channel. Fair is the scorer's own.
	skin_of : Shade -> { r : F32, g : F32, b : F32 }
	skin_of = |shade|
		match shade {
			Fair => { r: 0.8, g: 0.58, b: 0.46 }
			Brown => { r: 0.5, g: 0.33, b: 0.21 }
			Dark => { r: 0.22, g: 0.13, b: 0.08 }
		}

	## A hair colour, 0 to 1 a channel. Red is the scorer's own.
	hair_of : HairColour -> { r : F32, g : F32, b : F32 }
	hair_of = |colour|
		match colour {
			Black => { r: 0.03, g: 0.025, b: 0.02 }
			DarkBrown => { r: 0.17, g: 0.1, b: 0.05 }
			Blond => { r: 0.72, g: 0.56, b: 0.26 }
			Red => { r: 0.58, g: 0.15, b: 0.03 }
		}
}

## The sides as the cast lists them: ROC's six, then CPP's six and the keeper.
roc_side : List(Who)
roc_side = Who.all.take_first(6)

cpp_side : List(Who)
cpp_side = Who.all.drop_first(6)

## Whether no two men of `side` share a shade and a head of hair.
is_told_apart : List(Who) -> Bool
is_told_apart = |side| {
	looks = side.map(Looks.look_of)
	looks.map_with_index(
		|a, i| looks.drop_first(i + 1).all(|b| a.shade != b.shade or a.hair != b.hair),
	).all(|is_apart| is_apart)
}

## Whether `side` has all three shades.
has_every_shade : List(Who) -> Bool
has_every_shade = |side| {
	shades = side.map(|who| (Looks.look_of(who)).shade)
	[Fair, Brown, Dark].all(|shade| shades.contains(shade))
}

expect roc_side.len() == 6 and cpp_side.len() == 7
expect is_told_apart(roc_side) and is_told_apart(cpp_side)
expect has_every_shade(roc_side) and has_every_shade(cpp_side)

# Two men of a side with the same shade: one bald and the other with hair,
# or both with hair of a different colour or style.
expect [roc_side, cpp_side].all(
	|side| [Fair, Brown, Dark].all(
		|shade| {
			same = side.map(Looks.look_of).keep_if(|l| l.shade == shade)
			same.len() < 2 or same.keep_if(|l| l.hair == Bald).len() == 1
		},
	),
)

# Heights within 6% of the average man; the scorer's the average's own.
expect Who.all.all(|who| ((Looks.look_of(who)).height - 1.0).abs() <= 0.0601)
expect (Looks.look_of(Who.Scorer)).height == 1.0

# The scorer keeps his look: fair, red hair and a beard, No. 9; the only man
# with red hair or a beard.
expect (Looks.look_of(Who.Scorer)).number == 9
expect (Looks.look_of(Who.Scorer)).hair == Hair({ colour: Red, style: CropAndBeard })
expect Who.all.all(
	|who|
		who == Who.Scorer
		or match (Looks.look_of(who)).hair {
			Hair(h) => h.colour != Red and h.style != CropAndBeard
			Bald => Bool.True
		},
)

# Shirt numbers: no two on a side the same; the keeper is No. 1.
expect [roc_side, cpp_side].all(
	|side| {
		numbers = side.map(|who| (Looks.look_of(who)).number)
		numbers.map_with_index(|n, i| !numbers.drop_first(i + 1).contains(n)).all(|is_apart| is_apart)
	},
)
expect (Looks.look_of(Who.Keeper)).number == 1
