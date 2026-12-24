extends RefCounted
## Old flavor boards keep their rules and save migration covered.

const Chapters := preload("res://src/game/chapters.gd")
const Practice := preload("res://tests/retired_weak_practice.gd")
const OldAntimatter := preload("res://tests/retired_antimatter.gd")
const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const F := B.WAVE
const M := B.TRIANGLE
const V := P.NU_M
const W := P.W
const Z := P.Z


static func all() -> Dictionary:
	var continuations := flavor()
	var boards := {"f-strands": continuations[0], "f-dots": continuations[1],
		"f-pilot": pilot(), "f-bottom": pilot(P.BOTTOM)}
	var rehearsal := Practice._board([P.STRANGE, P.UP, P.DOWN], [P.UP, P.DOWN, P.STRANGE, M, V], [W], true)
	rehearsal.optional = true
	rehearsal.bundles = true
	Practice._dots(rehearsal, {"t": [560, 237]})
	Practice._rail(rehearsal, "b", 463, [560], M, V)
	Practice._ends(rehearsal, [["tl", 164, 237, P.UP, "t"], ["tr", 956, 237, P.DOWN]])
	rehearsal.fixed.append(["t", "b0", W])
	boards["f-p2"] = rehearsal
	for id: String in boards:
		boards[id].id = id
		boards[id].chapter = 5
	return boards


static func flavor() -> Array[Dictionary]:
	var strands := OldAntimatter._strand([P.UP, P.CHARM], P.CHARM, [P.UP, P.CHARM], true)
	var flavors := OldAntimatter._strand([P.CHARM, P.STRANGE], P.STRANGE, [P.CHARM, P.STRANGE], true)
	strands.bundles = true
	flavors.bundles = true
	return [strands, flavors]


static func pilot(outgoing := P.STRANGE) -> Dictionary:
	var species := [P.CHARM, P.UP, P.STRANGE, P.BOTTOM]
	var finale := outgoing == P.BOTTOM
	var tools := species + ([F, Z, W] if finale else [])
	# Only W can account for both changing rails. The outgoing flavor is a separate choice.
	var board := Chapters._board(tools, species + [M, V], [F, W, Z] if finale else [F, W], true)
	board.bundles = true
	board.brush = P.CHARM if outgoing == P.STRANGE else P.STRANGE
	Chapters._joints(board, {"top": [560, 238]})
	Chapters._end(board, "topl", 164, 238, P.CHARM, "top", true)
	Chapters._end(board, "topr", 956, 238, outgoing, "", false)
	Chapters._rail(board, "bottom", 460, M, V)
	if not finale:
		Chapters._edge(board, "top", "bottom", W)
	return board
