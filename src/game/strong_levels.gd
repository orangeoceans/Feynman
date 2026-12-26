extends RefCounted
## Strong Force and Gluons.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Path := preload("res://src/game/stroke_path.gd")
const F := B.WAVE
const RED := "qr"
const GREEN := "qg"
const BLUE := "qb"
const RG := "rg"
const RB := "rb"
const GB := "gb"


static func strong() -> Array[Dictionary]:
	return [
		B.named("s-photon-exchange", _exchange()),
		B.named("s-three-photon-rails", _three_rails()),
		B.named("s-quark-annihilation", _annihilation()),
		B.named("s-color-transfer", _transfer()),
		B.named("s-color-cascade", _cascade()),
		B.named("s-quark-radiation", _radiation()),
		B.named("s-color-relay", _relay()),
		B.named("s-quark-loops", _loops()),
		B.named("s-color-tree", _color_tree()),
		B.named("s-photon-ring", _photon_ring()),
	]


static func gluons() -> Array[Dictionary]:
	return [
		B.named("c-split", _split()),
		B.named("c-four-gluons", _four_gluons()),
		B.named("c-double-arc", _double_arc()),
		B.named("c-fusion", _fusion()),
		B.named("c-diamond", _diamond()),
		B.named("c-weave", _gluon_weave()),
		B.named("c-switchyard", _switchyard()),
		B.named("c-coupled-rings", _coupled_rings()),
	]


static func _exchange() -> Dictionary:
	var board := _board([F], {"t": [560, 238], "b": [560, 462]})
	_rail(board, "t", "t", 238, RED)
	_rail(board, "b", "b", 462, RED, true)
	return board


static func _three_rails() -> Dictionary:
	var board := _board([F], {"t": [390, 184], "ml": [390, 350], "mr": [730, 350], "b": [730, 516]})
	_rail(board, "t", "t", 184, RED)
	_end(board, "mlt", 144, 350, BLUE, "ml", true)
	_end(board, "mrt", 976, 350, BLUE, "mr")
	_rail(board, "b", "b", 516, GREEN)
	board.fixed.append(["ml", "mr", BLUE])
	return board


static func _annihilation() -> Dictionary:
	var board := _board([F, RED, BLUE], {"a": [386, 350], "b": [734, 350]})
	_end(board, "tl", 150, 179, RED, "a", true)
	_end(board, "bl", 150, 521, RED, "")
	_end(board, "tr", 970, 179, BLUE, "", true)
	_end(board, "br", 970, 521, BLUE, "b")
	return board


static func _transfer() -> Dictionary:
	var board := _board([RG, RB, GB], {"a": [386, 350], "b": [734, 350]})
	_end(board, "tl", 150, 179, RED, "a", true)
	_end(board, "bl", 150, 521, BLUE, "a")
	_end(board, "tr", 970, 179, BLUE, "b", true)
	_end(board, "br", 970, 521, RED, "b")
	return board


static func _cascade() -> Dictionary:
	var board := _board([RG, RB, GB], {"t": [388, 142], "ml": [388, 350], "mr": [732, 350], "b": [732, 558]})
	_end(board, "tl", 144, 142, RED, "t", true)
	_end(board, "tr", 976, 142, GREEN, "t")
	_end(board, "mlt", 144, 350, GREEN, "ml", true)
	_end(board, "mrt", 976, 350, BLUE, "mr")
	_end(board, "bl", 144, 558, BLUE, "b", true)
	_end(board, "br", 976, 558, RED, "b")
	board.fixed.append(["ml", "mr", RED])
	return board


static func _radiation() -> Dictionary:
	var board := _board([F, GREEN, RED, BLUE, RG], {"a": [336, 350], "b": [590, 350], "c": [728, 438]})
	_end(board, "tl", 147, 193, BLUE, "a", true)
	_end(board, "bl", 147, 507, BLUE, "a")
	_end(board, "tr", 968, 190, GREEN, "", true)
	_end(board, "qr", 968, 380, RED, "")
	var tip: Vector2 = board.nodes.c.at.lerp(Vector2(991, 552), 0.36)
	B.node(board, "gp", tip.x, tip.y, B.PORT)
	_end(board, "g", 991, 552, "gr", "gp")
	return board


static func _relay() -> Dictionary:
	var board := _board([F, RED, GREEN, BLUE, RG, RB, GB], {
		"lt": [254, 132], "lu": [384, 266], "ld": [384, 434], "lb": [254, 568],
		"a": [450, 350], "b": [670, 350],
		"rt": [866, 132], "ru": [736, 266], "rd": [736, 434], "rb": [866, 568],
	})
	for spec: Array in [["lt", RED, true], ["lu", GREEN, true], ["ld", GREEN, false], ["lb", RED, false]]:
		_end(board, spec[0] + "e", 140, board.nodes[spec[0]].at.y, spec[1], spec[0], spec[2])
	for spec: Array in [["rt", BLUE, false], ["ru", GREEN, false], ["rd", GREEN, true], ["rb", BLUE, true]]:
		_end(board, spec[0] + "e", 980, board.nodes[spec[0]].at.y, spec[1], spec[0], spec[2])
	return board


static func _loops() -> Dictionary:
	var board := _board([F, RED, GREEN, BLUE, RG, RB, GB], {})
	_round_loop(board, Vector2(300, 223), 96.0, PI, ["al", "at", "ar", "ab"])
	_round_loop(board, Vector2(560, 440), 94.0, deg_to_rad(220.0), ["cl", "cb", "cr"], false)
	_round_loop(board, Vector2(820, 223), 96.0, PI, ["bl", "bt", "br", "bb"])
	_end(board, "l", 106, 450, "br", "al", true)
	_end(board, "low", 350, 568, GB, "cb", true)
	_end(board, "r", 1014, 450, "gr", "br")
	return board


static func _color_tree() -> Dictionary:
	var board := _board([RED, GREEN, BLUE, RG, RB, GB], {
		"lu": [257, 207], "ld": [257, 493], "top": [560, 154], "ru": [863, 207], "rd": [863, 493],
		"left": [360, 350], "hub": [560, 350], "right": [760, 350],
	})
	_end(board, "lu_in", 107, 223, RED, "lu", true)
	B.node(board, "lu_out", 367, 135, B.TERMINAL, P.QUARK)
	_end(board, "ld_in", 107, 477, GREEN, "ld", true)
	B.node(board, "ld_out", 367, 565, B.TERMINAL, P.QUARK)
	_end(board, "top_in", 454, 135, BLUE, "top", true)
	B.node(board, "top_out", 666, 135, B.TERMINAL, P.QUARK)
	_end(board, "ru_in", 1013, 223, BLUE, "ru", true)
	B.node(board, "ru_out", 753, 135, B.TERMINAL, P.QUARK)
	_end(board, "rd_in", 1013, 477, GREEN, "rd", true)
	B.node(board, "rd_out", 753, 565, B.TERMINAL, P.QUARK)
	return board


static func _photon_ring() -> Dictionary:
	# Green-blue exchange cannot change the red arc, so a photon is still necessary.
	var board := _board([F, RED, GREEN, BLUE, GB], {})
	_round_loop(board, Vector2(560, 350), 192.0, -PI * 0.5, ["t", "ur", "dr", "b", "dl", "ul"])
	_end(board, "tl", 107, 177, "gr", "ul")
	_end(board, "tr", 1013, 177, RG, "ur")
	B.node(board, "bl", 107, 523, B.TERMINAL, P.CURL)
	B.node(board, "br", 1013, 523, B.TERMINAL, P.CURL)
	board.fixed.append(["t", "ur", RED, Path.authored(board, "t", "ur", RED)])
	return board


static func _split() -> Dictionary:
	var board := _board([RG, RB, GB], {"a": [540, 350]})
	B.node(board, "l", 140, 350, B.TERMINAL, P.CURL)
	_end(board, "tr", 967, 164, "gr", "a")
	_end(board, "br", 967, 536, RB, "a")
	return board


static func _four_gluons() -> Dictionary:
	var board := _board([RG, RB, GB], {"a": [560, 350]})
	board.nodes.a.capacity = 4
	_end(board, "bl", 164, 534, "gr", "a", true)
	_end(board, "tr", 956, 166, "gr", "a")
	B.node(board, "tl", 164, 166, B.TERMINAL, P.CURL)
	B.node(board, "br", 956, 534, B.TERMINAL, P.CURL)
	return board


static func _double_arc() -> Dictionary:
	var radius := 180.0
	var board := _board([RG, RB, GB], {"a": [560 - radius, 350], "b": [560 + radius, 350]})
	board.nodes.a.capacity = 4
	board.nodes.b.capacity = 4
	board.parallel_lines = true
	board.fixed = [["a", "b", RG, radius], ["a", "b", GB, -radius]]
	B.node(board, "tl", 155, 174, B.TERMINAL, P.CURL)
	B.node(board, "bl", 155, 526, B.TERMINAL, P.CURL)
	B.node(board, "tr", 965, 174, B.TERMINAL, P.CURL)
	B.node(board, "br", 965, 526, B.TERMINAL, P.CURL)
	return board


static func _fusion() -> Dictionary:
	var board := _board([RED, GREEN, BLUE, RG, RB, GB], {"t": [333, 201], "b": [333, 499], "a": [700, 350]})
	_end(board, "tl", 144, 201, GREEN, "t")
	_end(board, "bl", 144, 499, BLUE, "b", true)
	B.node(board, "p", 814, 350, B.PORT)
	_end(board, "r", 1000, 350, "bg", "p")
	return board


static func _diamond() -> Dictionary:
	var board := _board([RED, GREEN, BLUE, RG, RB, GB], {
		"t": [560, 138], "b": [560, 562], "l": [284, 350], "r": [836, 350],
	})
	_round_loop(board, Vector2(560, 350), 96.0, PI, ["ql", "qt", "qr", "qb"])
	for dot: String in ["t", "b", "l", "r"]:
		board.nodes[dot].capacity = 4
	board.fixed = [["l", "ql", "br"], ["r", "qr", RB], ["qt", "qb", F]]
	for spec: Array in [["tl", 104, 138], ["tr", 1016, 138], ["bl", 104, 562], ["br", 1016, 562],
			["ml", 104, 350], ["mr", 1016, 350]]:
		B.node(board, spec[0], spec[1], spec[2], B.TERMINAL, P.CURL)
	return board


static func _gluon_weave() -> Dictionary:
	var board := _board([RG, RB, GB], {})
	board.species = []
	board.forces = []
	var rows := ["a", "b", "c", "d"]
	var heights := [123, 273, 423, 573]
	for row in rows.size():
		for column in 5:
			B.node(board, rows[row] + str(column + 1), 232 + 164 * column, heights[row], B.JUNCTION)
	_end(board, "tl", 95, 227, RG, "a1")
	_end(board, "tr", 1025, 227, GB, "a5")
	_end(board, "bl", 95, 469, "gr", "d1")
	_end(board, "br", 1025, 469, "bg", "d5")
	board.fixed.append_array([["a3", "b3", "br"], ["b2", "c2", GB], ["c5", "c4", RG]])
	return board


static func _switchyard() -> Dictionary:
	var board := _board([RG, RB, GB], {
		"tl": [320, 144], "t": [560, 144], "tr": [800, 144],
		"l": [320, 350], "hub": [560, 350], "r": [800, 350],
		"bl": [320, 556], "b": [560, 556], "br": [800, 556],
	})
	for id: String in ["l", "hub", "r"]:
		board.nodes[id].capacity = 4
	_end(board, "lt", 105, 203, GB, "tl")
	_end(board, "rt", 1015, 203, "br", "tr")
	B.node(board, "midl", 105, 350, B.TERMINAL, P.CURL)
	B.node(board, "midr", 1015, 350, B.TERMINAL, P.CURL)
	_end(board, "lb", 105, 497, GB, "bl")
	_end(board, "rb", 1015, 497, RG, "br")
	return board


static func _coupled_rings() -> Dictionary:
	var board := _board([RG, RB, GB], {})
	# Align the four-gluon junctions at y = 350 and bow the other two links away from them.
	var start := Vector2(-78, -104).angle()
	_round_loop(board, Vector2(346, 428), 130.0, start, ["lt", "lu", "ld", "lb"], true, board.tools)
	_round_loop(board, Vector2(774, 272), 130.0, start, ["ru", "rt", "rb", "rd"], true, board.tools)
	board.nodes.lu.capacity = 4
	board.nodes.rd.capacity = 4
	_end(board, "atl", 104, 143, "bg", "lt")
	_end(board, "abl", 99, 574, GB, "lb")
	_end(board, "atr", 1021, 126, "gr", "rt")
	_end(board, "abr", 1016, 557, RG, "rb")
	for kind: String in board.tools:
		board.bends.append(["lu", "ru", kind, 65.0])
		board.bends.append(["ld", "rd", kind, -65.0])
	return board


static func _round_loop(board: Dictionary, center: Vector2, radius: float, start: float,
		junctions: Array[String], clockwise := true, kinds: Array = P.COLORED_QUARKS) -> void:
	var step := (TAU if clockwise else -TAU) / junctions.size()
	var bend := signf(step) * radius * (1.0 - cos(step * 0.5))
	var bends: Array = board.get_or_add("bends", [])
	for i in junctions.size():
		var at := center + Vector2.from_angle(start + i * step) * radius
		B.node(board, junctions[i], at.x, at.y, B.JUNCTION)
		var next := junctions[(i + 1) % junctions.size()]
		for kind: String in kinds:
			bends.append([junctions[i], next, kind, bend])


static func _board(tools: Array, junctions: Dictionary) -> Dictionary:
	var board := B.make(tools, tools[0])
	board.merge({"species": P.COLORED_QUARKS.duplicate(), "forces": [F], "directed": true, "color": true})
	for id: String in junctions:
		B.node(board, id, junctions[id][0], junctions[id][1], B.JUNCTION)
	return board


static func _end(board: Dictionary, id: String, x: float, y: float, kind: String,
		junction: String, inward := false) -> void:
	B.node(board, id, x, y, B.TERMINAL, kind)
	board.nodes[id].outgoing = inward
	if not junction.is_empty():
		board.fixed.append([id, junction, kind] if inward else [junction, id, kind])


static func _rail(board: Dictionary, name: String, junction: String, y: float, kind: String, reverse := false) -> void:
	_end(board, name + "l", 144, y, kind, junction, not reverse)
	_end(board, name + "r", 976, y, kind, junction, reverse)
