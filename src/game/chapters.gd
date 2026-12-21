extends RefCounted
## Later chapters share the opening's board format. Edges store tail, head, kind.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Opening := preload("res://src/game/opening_levels.gd")
const Antimatter := preload("res://src/game/antimatter_levels.gd")
const Strong := preload("res://src/game/strong_levels.gd")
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

# Stable keys describe the puzzles, not their positions in the campaign.
const IDS := [
	["o-solid-continuation", "o-wave-continuation", "o-photon-stub", "o-corner", "o-emission",
		"o-annihilation", "o-staircase", "o-box", "o-five-vertex", "o-diamond", "o-three-rings",
		"o-arc", "o-nested"],
	["a-arrow", "a-opposite-pair", "a-exchange", "a-three-rails", "a-fold", "a-mirror",
		"a-ring", "a-weave", "a-triangle"],
	["w-muon", "w-dashed", "w-first-dash", "w-swap", "w-split", "w-charged-rails",
		"w-p1", "w-photon", "w-radiate", "w-p3", "w-z-first", "w-z-gauge-rails", "w-z-neutrino-rails",
		"w-photon-vertex", "w-z-gauge-loop", "w-z-neutrino-loop", "w-radiation-choice", "w-z-finale"],
	["s-photon-exchange", "s-three-photon-rails", "s-quark-annihilation", "s-color-transfer",
		"s-color-cascade", "s-quark-radiation", "s-color-relay", "s-quark-loops"],
	["c-split", "c-four-gluons", "c-double-arc", "c-fusion", "c-diamond"],
	["f-strands", "f-dots", "f-pilot", "f-p1", "f-p2", "f-p3", "f-bottom"],
]
const OPTIONAL := [
	"w-dashed", "f-p1", "f-p2",
]


static func all() -> Array[Dictionary]:
	var boards: Array[Dictionary] = []
	var chapters := [Opening.all(), Antimatter.all(), weak(), Strong.strong(), Strong.color(), flavor()]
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
	var levels: Array[Dictionary] = [muon, dashed, first_dash, swap, split, charged, _decay("e"), _decay("w")]
	levels.append_array(_z_levels())
	return levels


static func _z_levels() -> Array[Dictionary]:
	var first := _board([Z, W], [E], [W, Z], true)
	_joints(first, {"a": [460, 350]})
	_end(first, "tl", 164, 218, E, "a")
	_end(first, "bl", 164, 482, E, "a", false)
	B.node(first, "r", 956, 350, B.TERMINAL, Z)
	first.guide = ["a", "r"]

	var gauge_rails := _board([Z, W], [], [F, W, Z], true)
	gauge_rails.w_charge = true
	_joints(gauge_rails, {"tl": [412, 238], "tr": [708, 238], "bl": [412, 460], "br": [708, 460]})
	_end(gauge_rails, "l1", 164, 238, W, "tl", false)
	_end(gauge_rails, "r1", 956, 238, W, "tr")
	_end(gauge_rails, "l2", 164, 460, W, "bl")
	_end(gauge_rails, "r2", 956, 460, W, "br", false)
	_edge(gauge_rails, "tr", "tl", W)
	_edge(gauge_rails, "bl", "br", W)
	_edge(gauge_rails, "tl", "bl", F)

	var neutrino_rails := _board([F, W, Z], [N], [F, W, Z], true)
	_rail(neutrino_rails, "top", 238, N)
	_rail(neutrino_rails, "bottom", 460, N)

	return [first, gauge_rails, neutrino_rails, _photon_vertex(), _z_gauge_loop(),
		_z_neutrino_loop(), _radiation_choice(), _z_finale()]


static func _photon_vertex() -> Dictionary:
	var board := _board([F, W, Z], [], [F, W, Z])
	board.brush = Z
	_joints(board, {"j": [560, 250]})
	B.node(board, "l", 164, 250, B.TERMINAL, W)
	B.node(board, "r", 956, 250, B.TERMINAL, W)
	_end(board, "p", 560, 515, F, "j", false)
	return board


static func _z_gauge_loop() -> Dictionary:
	var board := _board([S, D, W, Z], [E, N], [F, W, Z], true)
	board.w_charge = true
	_joints(board, {"a": [306, 350], "left": [448, 350], "t": [560, 186],
		"right": [672, 350], "d": [560, 514], "b": [814, 350]})
	_end(board, "tl", 140, 218, E, "a")
	_end(board, "br", 980, 482, N, "b", false)
	B.node(board, "bl", 140, 482, B.TERMINAL, E)
	board.nodes.bl.outgoing = false
	B.node(board, "tr", 980, 218, B.TERMINAL, N)
	board.nodes.tr.outgoing = true
	_edge(board, "t", "d", F)
	_edge(board, "t", "left", W)
	_edge(board, "d", "right", W)
	return board


static func _z_neutrino_loop() -> Dictionary:
	var board := _board([D, Z], [N], [Z], true)
	_joints(board, {"a": [450, 350], "t": [670, 228], "b": [670, 472]})
	B.node(board, "l", 164, 350, B.TERMINAL, Z)
	_end(board, "tr", 956, 228, N, "t")
	_end(board, "br", 956, 472, N, "b", false)
	return board


static func _z_finale() -> Dictionary:
	var board := _board([S, D, Z], [E, N], [F, Z], true)
	_joints(board, {
		"n_in": [284, 146], "n_t": [444, 146], "n_tr": [604, 146], "box_tl": [764, 146], "box_tr": [924, 146],
		"e_in": [284, 274], "e_t": [444, 274], "n_m": [604, 274], "box_bl": [764, 274], "box_br": [924, 274],
		"loop_tl": [124, 402], "loop_tr": [284, 402], "e_m": [444, 402], "n_r": [604, 402], "n_out": [764, 402],
		"loop_bl": [124, 530], "loop_br": [284, 530], "e_b": [444, 530], "e_br": [604, 530], "e_out": [764, 530],
	})
	_end(board, "nl", 124, 146, N, "n_in")
	_end(board, "el", 124, 274, E, "e_in")
	_end(board, "nr", 924, 402, N, "n_out", false)
	_end(board, "er", 924, 530, E, "e_out", false)
	board.fixed.append_array([["box_bl", "box_tr", F], ["e_m", "e_br", F], ["loop_bl", "loop_tr", Z]])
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


static func _joints(board: Dictionary, positions: Dictionary) -> void:
	for id in positions:
		B.node(board, id, positions[id][0], positions[id][1], B.JUNCTION)


static func _edge(board: Dictionary, tail: String, head: String, kind: String) -> void:
	board.fixed.append([tail, head, kind])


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
	_joints(board, {"a": [370, 232], "b": [370, 468], "c": [750, 232], "d": [750, 468]})
	_end(board, "tl", 164, 232, E, "a")
	_end(board, "tr", 956, 232, E, "c", false)
	_end(board, "bl", 164, 468, N, "b")
	_end(board, "br", 956, 468, N, "d", false)
	_edge(board, "a", "c", E)
	_edge(board, "b", "d", N)
	_end(board, "zr", 145, 350, Z)
	_end(board, "pr", 975, 350, F)
	board.nodes.zr.radiation_exit = true
	board.nodes.pr.radiation_exit = true
	return board
