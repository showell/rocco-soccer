## The two sides' colours, the one home for them: ROC wear the Roc logo's
## purple (0x612BDE), their fans its light purple (0x8257E5); CPP wear red.
## `screen` is a colour as the broadcast's graphics show it (sRGB hex), and
## `kit` as the 3D scene lights it (linear). CPP's graphics red is the
## JavaScript scene's bug red, a little brighter than its lit kit.
import Parts

Teams := [].{

	## ROC's purple, on the screen and in the kit.
	roc_screen : U64
	roc_screen = 0x612BDE

	roc_kit : Parts.Rgb
	roc_kit = Parts.from_hex(Teams.roc_screen)

	## ROC's light purple, the fans' second colour.
	roc_light_screen : U64
	roc_light_screen = 0x8257E5

	roc_light_kit : Parts.Rgb
	roc_light_kit = Parts.from_hex(Teams.roc_light_screen)

	## CPP's red, on the screen and in the kit.
	cpp_screen : U64
	cpp_screen = 0xB3121B

	cpp_kit : Parts.Rgb
	cpp_kit = {
		r: 0.55,
		g: 0.03,
		b: 0.03,
	}
}
