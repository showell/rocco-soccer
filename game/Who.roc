## Who each player is: the closed set of the cast, so a name the story
## gives (a shadow's, a shove's, the line-up's, the pen's) is checked by the
## compiler, and nothing is looked up by a string that might be misspelt.
Who := [
	Taker,
	Scorer,
	Decoy,
	FarRunner,
	Screener,
	EdgeHome,
	Marker,
	DecoyMarker,
	PostMan,
	ZonalA,
	ZonalB,
	EdgeAway,
	Keeper,
].{

	is_eq : _

	## Every player, in the cast's order: ROC's six, then CPP's six and
	## their keeper. A player's place here is his index (draw ids, his
	## stride table, his skin).
	all : List(Who)
	all = [
		Taker,
		Scorer,
		Decoy,
		FarRunner,
		Screener,
		EdgeHome,
		Marker,
		DecoyMarker,
		PostMan,
		ZonalA,
		ZonalB,
		EdgeAway,
		Keeper,
	]

	## A player's place in `all`.
	index : Who -> U64
	index = |who|
		match who {
			Taker => 0
			Scorer => 1
			Decoy => 2
			FarRunner => 3
			Screener => 4
			EdgeHome => 5
			Marker => 6
			DecoyMarker => 7
			PostMan => 8
			ZonalA => 9
			ZonalB => 10
			EdgeAway => 11
			Keeper => 12
		}
}

# `index` and `all` agree.
expect Who.all.map_with_index(|who, i| Who.index(who) == i).all(|is_same| is_same)
expect Who.all.len() == 13
