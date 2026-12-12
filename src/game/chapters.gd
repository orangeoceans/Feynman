extends RefCounted
## Later chapters share the opening's board format. Edges store tail, head, kind.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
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
	["o-solid-continuation", "o-wave-continuation", "o-photon", "o-turn", "o-electron",
		"o-bridge", "o-solid", "o-p1", "o-place", "o-second-dot", "o-p2", "o-loop", "o-loop-rail", "o-p3"],
	["a-arrow", "a-repair", "a-pair", "a-flip", "a-diagonals", "a-bridge", "a-crossed", "a-electron-pair",
		"a-p1", "a-p2", "a-p3"],
	["w-muon", "w-dashed", "w-first-dash", "w-swap", "w-split", "w-charged-rails",
		"w-neutral", "w-p1", "w-sideways", "w-p2", "w-photon", "w-radiate", "w-radiation-choice", "w-p3"],
	["s-bridge", "s-fork", "s-four", "s-capacities", "s-rail", "s-p1", "s-p2", "s-mixed", "s-branch", "s-p3"],
	["c-swap", "c-choose", "c-p1", "c-pass", "c-tag", "c-retag", "c-p2", "c-fork-example", "c-fork", "c-backward", "c-p3"],
	["f-strands", "f-dots", "f-pilot", "f-p1", "f-p2", "f-p3", "f-bottom"],
]
const LEGACY_IDS := [
	"o-bridge", "", "w-muon", "", "o-loop", "o-loop-rail",
	"a-repair", "a-pair", "a-flip", "a-bridge", "a-crossed", "",
	"w-split", "w-swap", "w-neutral", "w-sideways", "w-photon", "w-radiate",
	"s-bridge", "s-fork", "s-four", "s-rail", "s-mixed", "s-branch",
	"c-swap", "c-choose", "c-pass", "c-tag", "c-fork", "c-backward", "f-pilot",
]
const OPTIONAL := [
	"o-wave-continuation", "o-turn", "o-p1", "o-place", "o-p3", "a-arrow", "a-crossed", "a-p1",
	"w-dashed", "w-sideways", "s-bridge", "c-p1", "c-fork-example", "f-p1", "f-p2",
]


static func all() -> Array[Dictionary]:
	var boards: Array[Dictionary] = []
	var chapters := [B.opening(), crossing(), weak(), strong(), color(), flavor()]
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


static func crossing() -> Array[Dictionary]:
	var repair := _board([S], [E], [F], true)
	_rail(repair, "top", 238, E)
	_joints(repair, {"b": [560, 460]})
	_end(repair, "bl", 164, 460, E, "b", false)
	_end(repair, "br", 956, 460, E, "", true)
	_edge(repair, "top", "b", F)

	var pair := _board([S, F], [E], [F], true)
	_joints(pair, {"a": [410, 350], "b": [710, 350]})
	_end(pair, "tl", 164, 230, E, "", true)
	_end(pair, "bl", 164, 470, E, "", false)
	_end(pair, "tr", 956, 230, E, "b", false)
	_end(pair, "br", 956, 470, E, "b", true)
	_edge(pair, "a", "b", F)

	var bridge := _board([S, F], [E], [F], true)
	_joints(bridge, {"a": [405, 350], "b": [715, 350]})
	_end(bridge, "tl", 164, 230, E, "a", true)
	_end(bridge, "bl", 164, 470, F, "a")
	_end(bridge, "tr", 956, 230, E, "b", false)
	_end(bridge, "br", 956, 470, F, "b")

	var crossed := _board([S, F], [E], [F], true)
	crossed.brush = F
	_joints(crossed, {"a": [405, 350], "b": [715, 350]})
	_end(crossed, "tl", 164, 230, E, "a")
	_end(crossed, "bl", 164, 483, E, "b", false)
	_end(crossed, "tr", 956, 227, F)
	_end(crossed, "br", 956, 470, F, "b", false)
	_edge(crossed, "a", "b", E)

	var build := _board([S, F], [E], [F], true)
	build.brush = F
	_joints(build, {"a": [676, 252], "b": [676, 448]})
	_end(build, "tl", 164, 232, F, "a")
	_end(build, "bl", 164, 470, F)
	_end(build, "tr", 956, 218, E, "a", false)
	_end(build, "br", 956, 482, E, "", true)
	_edge(build, "b", "a", E)
	var arrow := _strand([S], E, [E], true)
	return [arrow, repair, pair, _routes(false), _routes(true), bridge, crossed, build]


static func _routes(diagonals: bool) -> Dictionary:
	var board := _board([S] if diagonals else [S, F], [E], [F], true)
	var top := 227 if diagonals else 271
	var sites := {"a": [745 if diagonals else 624, top], "b": [745 if diagonals else 624, 483]}
	if not diagonals:
		sites["c"] = [810, top]
	_joints(board, sites)
	_end(board, "tl", 164, top, E)
	_end(board, "bl", 164, 483, E, "", not diagonals)
	_end(board, "tr", 956, top, E, "a" if diagonals else "c", diagonals)
	_end(board, "br", 956, 483, E, "b", false)
	if diagonals:
		_edge(board, "a", "b", F)
	else:
		_edge(board, "a", "c", E)
		B.node(board, "p", 810, 147, B.TERMINAL, F)
		B.node(board, "pp", 810, 194, B.PORT)
		_edge(board, "pp", "p", F)
	return board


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
		again, _radiation_choice()]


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
	var dots := _strand([P.CHARM, P.STRANGE], P.STRANGE, [P.CHARM, P.STRANGE], true)
	strands.bundles = true
	dots.bundles = true
	return [strands, dots, pilot(), pilot(P.BOTTOM)]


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


static func _decay(radiation := "", charged_ready := false) -> Dictionary:
	var board := _board([S, D, F, W] if radiation else [S, D, W], [E, M, N, V], [F, W])
	_joints(board, {"a": [405, 286], "b": [635, 389]})
	_end(board, "ml", 164, 286, M, "a")
	_end(board, "mr", 956, 198, V, "a", false)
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
		_end(board, "pr", 956, 541, F)
		board.brush = F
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
	_end(board, "zr", 956, 305, Z)
	_end(board, "pr", 956, 395, F)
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
