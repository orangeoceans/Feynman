extends RefCounted
## Later chapters share the opening's board format. Edges store tail, head, kind.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Opening := preload("res://src/game/opening_levels.gd")
const Antimatter := preload("res://src/game/antimatter_levels.gd")
const Practice := preload("res://src/game/practice_levels.gd")
const E := B.CIRCLE
const M := B.TRIANGLE
const S := B.SOLID
const F := B.WAVE
const N := P.NU_E
const V := P.NU_M
const D := P.DASH
const W := P.W
const Z := P.Z
const G := P.CURL
const Q := P.QUARK

# Stable keys describe the puzzles, not their positions in the campaign.
const IDS := [
	["o-solid-continuation", "o-wave-continuation", "o-photon-stub", "o-corner", "o-emission",
		"o-annihilation", "o-staircase", "o-box", "o-five-vertex", "o-diamond", "o-three-rings",
		"o-arc", "o-nested"],
	["a-arrow", "a-opposite-pair", "a-exchange", "a-three-rails", "a-fold", "a-mirror",
		"a-ring", "a-weave", "a-triangle"],
	["w-muon", "w-dashed", "w-first-dash", "w-swap", "w-split", "w-charged-rails",
		"w-neutral", "w-p1", "w-sideways", "w-p2", "w-photon", "w-radiate", "w-radiate-z",
		"w-radiation-choice", "w-p3", "w-p3-z"],
	["s-bridge", "s-fork", "s-four", "s-capacities", "s-rail", "s-p1", "s-p2", "s-mixed", "s-branch", "s-p3"],
	["c-swap", "c-choose", "c-p1", "c-pass", "c-tag", "c-retag", "c-p2", "c-fork-example", "c-fork", "c-backward", "c-p3"],
	["f-strands", "f-dots", "f-pilot", "f-p1", "f-p2", "f-p3", "f-bottom"],
]
const OPTIONAL := [
	"w-dashed", "w-sideways", "s-bridge", "c-p1", "c-fork-example", "f-p1", "f-p2",
]


static func all() -> Array[Dictionary]:
	var boards: Array[Dictionary] = []
	var chapters := [Opening.all(), Antimatter.all(), weak(), strong(), color(), flavor()]
	var practice := Practice.all()
	for i in chapters.size():
		var core := 0
		for id: String in IDS[i]:
			var board: Dictionary
			if practice.has(id):
				board = practice[id]
				board.practice = true
			else:
				board = chapters[i][core]
				core += 1
			board.id = id
			board.chapter = i
			if id in OPTIONAL:
				board.optional = true
			boards.append(board)
	return boards


static func weak() -> Array[Dictionary]:
	var muon := _board([F, S], [E, M], [F])
	_rail(muon, "upper", 238, E)
	_joints(muon, {"lower": [560, 460]})
	_end(muon, "lowerl", 164, 460, M, "lower")
	_end(muon, "lowerr", 956, 460, M, "", false)

	var dashed := _strand([S, D], N, [E, N])
	var first_dash := _decay("", true)
	first_dash.tools = [S, D]
	var split := _decay()

	var swap := _board([F, S, W], [E, M, N, V], [F, W])
	_rail(swap, "top", 238, V, M)
	_rail(swap, "bottom", 460, E, N)

	var charged := B.bridge(M, E)
	var neutral := _board([F, W, Z], [E, V], [F, W, Z])
	_rail(neutral, "top", 238, V)
	_rail(neutral, "bottom", 460, E)

	var sideways := _board([F, W, Z], [E, M], [F, W, Z])
	sideways.brush = Z
	_pair_sides(sideways, E, M)
	_starter(sideways, "z", "a", 561, Z)

	var radiate := _decay("e")
	var again := _decay("w")
	return [muon, dashed, first_dash, swap, split, charged, neutral, sideways, radiate,
		again, _decay("w", false, Z), _radiation_choice()]


static func strong() -> Array[Dictionary]:
	var bridge := _board([G], [Q], [G])
	_rail(bridge, "top", 238, Q)
	_rail(bridge, "bottom", 460, Q)

	var fork := _board([G], [Q], [G])
	_joints(fork, {"a": [410, 350], "b": [710, 350]})
	_end(fork, "tl", 164, 220, G, "a")
	_end(fork, "bl", 164, 480, G, "a")
	_end(fork, "tr", 956, 220, G)
	_end(fork, "br", 956, 480, G)
	_starter(fork, "curl", "a", 554, G)

	var four := _board([G], [Q], [G])
	_joints(four, {"a": [560, 350]})
	four.nodes.a.capacity = 4
	for end: Array in [["tl", 164, 220], ["bl", 164, 480], ["tr", 956, 220], ["br", 956, 480]]:
		_end(four, end[0], end[1], end[2], G)

	var rail := _board([S, G], [Q], [G])
	_rail(rail, "top", 238, Q)
	_rail(rail, "bottom", 460, G)

	var mixed := _strong_attachment(false)
	var branch := _strong_attachment(true)
	return [bridge, fork, four, _capacities(), rail, mixed, branch]


static func _capacities() -> Dictionary:
	var board := _board([G], [Q], [G])
	_joints(board, {"a": [385, 350], "b": [725, 350]})
	board.nodes.b.capacity = 4
	_edge(board, "a", "b", G)
	_end(board, "l1", 164, 228, G, "a")
	_end(board, "l2", 164, 472, G)
	_end(board, "r1", 956, 190, G, "b")
	_end(board, "r2", 956, 350, G)
	_end(board, "r3", 956, 510, G)
	return board


static func color() -> Array[Dictionary]:
	var swap := _color_board(["rg"])
	_rail(swap, "top", 238, "qr", "qg")
	_rail(swap, "bottom", 460, "qg", "qr")

	var choose := _color_board(["rg", "rb", "gb"])
	_rail(choose, "top", 238, "qr", "qb")
	_rail(choose, "bottom", 460, "qb", "qr")

	var pass_down := _color_board(["rg", "rb"])
	_joints(pass_down, {"tl": [420, 190], "ml": [420, 350], "mr": [700, 350], "br": [700, 510]})
	_end(pass_down, "t0", 164, 190, "qr", "tl", true)
	_end(pass_down, "t1", 956, 190, "qg", "tl", false)
	_end(pass_down, "m0", 164, 350, "qg", "ml", true)
	_end(pass_down, "m1", 956, 350, "qb", "mr", false)
	_end(pass_down, "b0", 164, 510, "qb", "br", true)
	_end(pass_down, "b1", 956, 510, "qr", "br", false)
	_edge(pass_down, "ml", "mr", "qr")

	var backward := _color_board([F, "bg", "rg", "rb"])
	_photon_pair(backward)
	_joints(backward, {"q": [738, 246], "f": [808, 350]})
	_edge(backward, "b", "q", "qg")
	_end(backward, "rt", 956, 190, "qb", "q", false)
	_end(backward, "rb", 956, 513, "qg", "b", true)
	_end(backward, "g1", 956, 310, "gr", "f", false)
	_end(backward, "g2", 956, 400, "rb", "f", false)
	var example := _color_fork()
	_starter(example, "known", "a", 544, "rb")
	return [swap, choose, pass_down, _tag(false), _tag(true), example, _color_fork(), backward]


static func _tag(transfers: bool) -> Dictionary:
	var board := _color_board(P.COLORED_QUARKS)
	if transfers:
		board.brush = "qb"
		_joints(board, {"a": [405, 350], "b": [637, 350]})
		_end(board, "tl", 164, 225, "qb", "a", true)
		_end(board, "bl", 164, 475, "qr", "a", false)
		_edge(board, "b", "a", "rb")
	else:
		_photon_pair(board)
	_end(board, "rt", 956, 225, "qb", "b", false)
	B.node(board, "rb", 956, 480, B.TERMINAL, Q)
	board.nodes.rb.outgoing = true
	board.tag = ["rb", "b"]
	return board


static func _color_fork() -> Dictionary:
	var board := _color_board(["rg", "rb", "gb"])
	_joints(board, {"a": [412, 350], "b": [708, 350]})
	_end(board, "tl", 164, 218, "rg", "a", true)
	_end(board, "bl", 164, 482, "gb", "a", true)
	_end(board, "tr", 956, 218, "rg", "b", false)
	_end(board, "br", 956, 482, "gb", "b", false)
	return board


static func flavor() -> Array[Dictionary]:
	var strands := _strand([P.UP, P.CHARM], P.CHARM, [P.UP, P.CHARM], true)
	var flavors := _strand([P.CHARM, P.STRANGE], P.STRANGE, [P.CHARM, P.STRANGE], true)
	strands.bundles = true
	flavors.bundles = true
	return [strands, flavors, pilot(), pilot(P.BOTTOM)]


static func pilot(outgoing := P.STRANGE) -> Dictionary:
	var species := [P.CHARM, P.UP, P.STRANGE, P.BOTTOM]
	var finale := outgoing == P.BOTTOM
	var tools := species + ([F, Z, W] if finale else [])
	# Only W can account for both changing rails. The outgoing flavor is a separate choice.
	var board := _board(tools, species + [M, V], [F, W, Z] if finale else [F, W], true)
	board.bundles = true
	board.brush = P.CHARM if outgoing == P.STRANGE else P.STRANGE
	_joints(board, {"top": [560, 238]})
	_end(board, "topl", 164, 238, P.CHARM, "top", true)
	_end(board, "topr", 956, 238, outgoing, "", false)
	_rail(board, "bottom", 460, M, V)
	if not finale:
		_edge(board, "top", "bottom", W)
	return board


static func _strand(tools: Array, kind: String, species: Array, directed := false) -> Dictionary:
	var board := B.continuation(tools[0], kind)
	board.merge({"tools": tools, "species": species, "forces": [], "directed": directed}, true)
	if directed:
		board.nodes.l.outgoing = true
		board.nodes.r.outgoing = false
	return board


static func _board(tools: Array, species: Array, forces: Array, directed := false) -> Dictionary:
	var board := B.make(tools, tools[0])
	board.merge({"species": species, "forces": forces, "directed": directed})
	return board


static func _color_board(tools: Array) -> Dictionary:
	var board := _board(tools, [E] + P.COLORED_QUARKS, [F], true)
	board.color = true
	return board


static func _joints(board: Dictionary, positions: Dictionary) -> void:
	for id in positions:
		B.node(board, id, positions[id][0], positions[id][1], B.JUNCTION)


static func _edge(board: Dictionary, tail: String, head: String, kind: String) -> void:
	board.fixed.append([tail, head, kind])


static func _starter(board: Dictionary, tip: String, anchor: String, x: float, kind: String) -> void:
	B.node(board, tip, x, board.nodes[anchor].at.y, B.PORT)
	_edge(board, anchor, tip, kind)


static func _end(board: Dictionary, id: String, x: float, y: float, kind: String,
		anchor := "", outgoing := true) -> void:
	B.node(board, id, x, y, B.TERMINAL, kind)
	board.nodes[id].outgoing = outgoing
	if anchor.is_empty():
		anchor = id + "p"
		B.node(board, anchor, x + (104 if x < 560 else -104), y, B.PORT)
	_edge(board, id if outgoing else anchor, anchor if outgoing else id, kind)


static func _rail(board: Dictionary, id: String, y: float, incoming: String, outgoing := "") -> void:
	_joints(board, {id: [560, y]})
	_end(board, id + "l", 164, y, incoming, id, true)
	_end(board, id + "r", 956, y, outgoing if not outgoing.is_empty() else incoming, id, false)


static func _pair_sides(board: Dictionary, left: String, right: String) -> void:
	_joints(board, {"a": [405, 350], "b": [715, 350]})
	_end(board, "tl", 164, 225, left, "a", true)
	_end(board, "bl", 164, 475, left, "a", false)
	_end(board, "tr", 956, 225, right, "b", false)
	_end(board, "br", 956, 475, right, "b", true)


static func _decay(radiation := "", charged_ready := false, radiated_boson := F) -> Dictionary:
	var board := _board([S, D, radiated_boson, W] if radiation else [S, D, W], [E, M, N, V], [radiated_boson, W])
	_joints(board, {"a": [405, 286], "b": [635, 389]})
	_end(board, "ml", 164, 286, M, "a")
	# Cross the muon antineutrino to the initial state for real Z production.
	_end(board, "mr", 164 if radiated_boson == Z else 956, 198, V, "a", false)
	if radiation == "w":
		_joints(board, {"c": [519, 337]})
		_edge(board, "a", "c", W)
	else:
		_edge(board, "a", "b", W)
	_end(board, "nr", 956, 348, N, "b" if radiation else "", false)
	if radiation == "e":
		_joints(board, {"c": [801, 430]})
		_edge(board, "b", "c", E)
	_end(board, "er", 956, 470, E, "c" if radiation == "e" else ("b" if radiation or charged_ready else ""), false)
	if radiation:
		_end(board, "pr", 743 if radiated_boson == Z else 956, 541, radiated_boson)
		board.brush = radiated_boson
	return board


static func _radiation_choice() -> Dictionary:
	var board := _board([F, Z], [E, N], [F, Z])
	_joints(board, {"a": [405, 216], "b": [405, 484], "c": [666, 216], "d": [666, 484]})
	_end(board, "tl", 164, 216, E, "a")
	_end(board, "tr", 956, 216, E, "c", false)
	_end(board, "bl", 164, 484, N, "b")
	_end(board, "br", 956, 484, N, "d", false)
	_edge(board, "a", "c", E)
	_edge(board, "b", "d", N)
	_edge(board, "a", "b", Z)
	_end(board, "zr", 956, 395, Z)
	_end(board, "pr", 956, 305, F)
	return board


static func _strong_attachment(branch: bool) -> Dictionary:
	var board := _board([S, F, G], [E, Q], [F, G])
	board.brush = G
	_joints(board, {"a": [405, 350], "b": [642, 350], "c": [789, 421], "d": [289, 286]})
	_end(board, "tl", 164, 221, E, "d", true)
	_edge(board, "d", "a", E)
	_end(board, "ph", 164, 350, F, "d" if branch else "")
	_end(board, "bl", 164, 479, E, "a", false)
	_edge(board, "a", "b", F)
	_end(board, "tr", 956, 221, Q, "b", false)
	_edge(board, "b", "c", Q)
	_end(board, "br", 956, 506, Q, "c", true)
	if branch:
		_joints(board, {"f": [779, 300]})
		_end(board, "g1", 956, 270, G, "f")
		_end(board, "g2", 956, 348, G)
	else:
		_end(board, "g1", 956, 347, G)
	return board


static func _photon_pair(board: Dictionary) -> void:
	_joints(board, {"a": [405, 350], "b": [637, 350]})
	_end(board, "tl", 164, 225, E, "a", true)
	_end(board, "bl", 164, 475, E, "a", false)
	_edge(board, "a", "b", F)
