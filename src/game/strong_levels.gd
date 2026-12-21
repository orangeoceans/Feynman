extends RefCounted
## Strong Force and Quark Color, in sketch order.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const F := B.WAVE
const RED := "qr"
const GREEN := "qg"
const BLUE := "qb"
const RG := "rg"
const RB := "rb"
const GB := "gb"


static func strong() -> Array[Dictionary]:
	return [_exchange(), _three_rails(), _annihilation(), _transfer(), _cascade(),
		_radiation(), _relay(), _loops()]


static func color() -> Array[Dictionary]:
	return [_split(), _four_gluons(), _double_arc(), _fusion(), _diamond()]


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
	var board := _board([RG, RB, GB], {"t": [388, 184], "ml": [388, 350], "mr": [732, 350], "b": [732, 516]})
	_end(board, "tl", 144, 184, RED, "t", true)
	_end(board, "tr", 976, 184, GREEN, "t")
	_end(board, "mlt", 144, 350, GREEN, "ml", true)
	_end(board, "mrt", 976, 350, BLUE, "mr")
	_end(board, "bl", 144, 516, BLUE, "b", true)
	_end(board, "br", 976, 516, RED, "b")
	board.fixed.append(["ml", "mr", RED])
	return board


static func _radiation() -> Dictionary:
	var board := _board([F, GREEN, RED, BLUE, RG], {"a": [336, 350], "b": [644, 350], "c": [779, 455]})
	_end(board, "tl", 147, 193, BLUE, "a", true)
	_end(board, "bl", 147, 507, BLUE, "a")
	_end(board, "tr", 968, 190, GREEN, "", true)
	_end(board, "qr", 968, 380, RED, "")
	B.node(board, "gp", 849, 478, B.PORT)
	_end(board, "g", 968, 547, "gr", "gp")
	return board


static func _relay() -> Dictionary:
	var board := _board([F, RED, GREEN, BLUE, RG, RB, GB], {
		"lt": [300, 170], "lu": [300, 280], "ld": [300, 420], "lb": [300, 530],
		"a": [450, 350], "b": [670, 350],
		"rt": [820, 170], "ru": [820, 280], "rd": [820, 420], "rb": [820, 530],
	})
	for spec: Array in [["lt", 170, RED, true], ["lu", 280, GREEN, true],
			["ld", 420, GREEN, false], ["lb", 530, RED, false]]:
		_end(board, spec[0] + "e", 140, spec[1], spec[2], spec[0], spec[3])
	for spec: Array in [["rt", 170, BLUE, false], ["ru", 280, GREEN, false],
			["rd", 420, GREEN, true], ["rb", 530, BLUE, true]]:
		_end(board, spec[0] + "e", 980, spec[1], spec[2], spec[0], spec[3])
	return board


static func _loops() -> Dictionary:
	var board := _board([F, RED, GREEN, BLUE, RG, RB, GB], {
		"al": [235, 285], "at": [335, 175], "ab": [335, 395], "ar": [435, 285],
		"cl": [516, 305], "cb": [568, 444], "cr": [620, 305],
		"bl": [701, 285], "bt": [801, 175], "bb": [801, 395], "br": [901, 285],
	})
	B.node(board, "lp", 180, 325, B.PORT)
	B.node(board, "bp", 415, 514, B.PORT)
	B.node(board, "rp", 944, 255, B.PORT)
	_end(board, "l", 116, 365, "br", "lp", true)
	_end(board, "low", 116, 514, GB, "bp", true)
	_end(board, "r", 1004, 222, "gr", "rp")
	board.bends = [
		["al", "at", BLUE, 18.0], ["at", "ar", BLUE, 18.0],
		["ar", "ab", RED, 18.0], ["ab", "al", RED, 18.0],
		["cl", "cb", BLUE, -15.0], ["cb", "cr", GREEN, -15.0], ["cr", "cl", RED, -21.0],
		["bl", "bt", GREEN, 18.0], ["bt", "br", GREEN, 18.0],
		["br", "bb", RED, 18.0], ["bb", "bl", RED, 18.0],
	]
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
	var board := _board([RG, RB, GB], {"a": [396, 350], "b": [724, 350]})
	board.nodes.a.capacity = 4
	board.nodes.b.capacity = 4
	board.parallel_lines = true
	board.fixed = [["a", "b", RG, 105.0], ["a", "b", GB, -105.0]]
	B.node(board, "tl", 155, 174, B.TERMINAL, P.CURL)
	B.node(board, "bl", 155, 526, B.TERMINAL, P.CURL)
	B.node(board, "tr", 965, 174, B.TERMINAL, P.CURL)
	B.node(board, "br", 965, 526, B.TERMINAL, P.CURL)
	return board


static func _fusion() -> Dictionary:
	var board := _board([RED, GREEN, BLUE, RG, RB, GB], {"t": [366, 220], "b": [366, 480], "a": [725, 350]})
	_end(board, "tl", 144, 220, GREEN, "t")
	_end(board, "bl", 144, 480, BLUE, "b", true)
	B.node(board, "p", 847, 350, B.PORT)
	_end(board, "r", 976, 350, "bg", "p")
	return board


static func _diamond() -> Dictionary:
	var board := _board([RED, GREEN, BLUE, RG, RB, GB], {
		"t": [560, 153], "b": [560, 547], "l": [293, 350], "r": [827, 350],
		"ql": [423, 350], "qr": [697, 350], "qt": [560, 265], "qb": [560, 435],
	})
	for dot: String in ["t", "b", "l", "r"]:
		board.nodes[dot].capacity = 4
	board.fixed = [["l", "ql", "br"], ["r", "qr", RB], ["qt", "qb", F]]
	board.bends = [
		["ql", "qt", BLUE, 14.0], ["qt", "qr", BLUE, 14.0],
		["qr", "qb", RED, 14.0], ["qb", "ql", RED, 14.0],
	]
	for spec: Array in [["tl", 132, 153], ["tr", 988, 153], ["bl", 132, 547], ["br", 988, 547],
			["ml", 132, 350], ["mr", 988, 350]]:
		B.node(board, spec[0], spec[1], spec[2], B.TERMINAL, P.CURL)
	return board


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
