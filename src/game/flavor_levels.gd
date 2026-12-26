extends RefCounted
## Flavor chapter sketches, followed by the maze.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const E := B.CIRCLE
const M := B.TRIANGLE
const T := P.TAU
const N := P.NU_E
const V := P.NU_M
const U := P.NU_T
const F := B.WAVE
const W := P.W
const Z := P.Z


static func all() -> Array[Dictionary]:
	return [
		B.named("f-lepton-pair", _pair()),
		B.named("f-lepton-rails", _scatter()),
		B.named("f-w-choice", _boson_choice()),
		B.named("f-tau-neutrino", _tau_neutrino()),
		B.named("f-neutrino-handoff", _handoff()),
		B.named("f-double-loop", _double_loop()),
		B.named("f-weak-triangle", _triangle()),
		B.named("f-weak-ladder", _ladder()),
		B.named("f-maze", _maze()),
	]


static func _pair() -> Dictionary:
	var board := _board([E, M], [E, M], [F], {"a": [380, 350], "b": [740, 350]})
	_end(board, "tl", [166, 175], E, "a", true)
	_end(board, "bl", [166, 525], E, "a")
	_end(board, "tr", [954, 175], M, "b", true)
	_end(board, "br", [954, 525], M)
	board.fixed.append(["a", "b", F])
	return board


static func _scatter() -> Dictionary:
	var board := _board([E, M], [E, M], [F], {"t": [560, 218], "b": [560, 482]})
	_end(board, "tl", [164, 218], E, "t", true)
	_end(board, "tr", [956, 218], E)
	_end(board, "bl", [164, 482], M, "", true)
	_end(board, "br", [956, 482], M, "b")
	board.fixed.append(["t", "b", F])
	return board


static func _boson_choice() -> Dictionary:
	var board := _board([F, W], [M, V], [F, W], {"j": [560, 240]})
	_end(board, "l", [164, 240], M, "j", true)
	_end(board, "r", [956, 240], V, "j")
	_end(board, "w", [560, 522], W, "", true)
	return board


static func _tau_neutrino() -> Dictionary:
	var board := _board([E, M, T, U], [E, M, T, U], [W], {"j": [560, 240]})
	_end(board, "l", [164, 240], M, "j", true)
	_end(board, "w", [560, 522], W, "j", true)
	_end(board, "r", [956, 240], U)
	return board


static func _handoff() -> Dictionary:
	var board := _board([W, E, M, T, N, V, U], P.CHARGED_LEPTONS + P.NEUTRINO_FLAVORS, [W],
		{"a": [362, 340], "b": [758, 340]})
	_end(board, "e", [150, 534], E, "a")
	_end(board, "t", [970, 534], T, "b", true)
	_end(board, "wl", [150, 146], W)
	_end(board, "wr", [970, 146], W, "", true)
	return board


static func _double_loop() -> Dictionary:
	var board := _board([N, V, U, W, Z], [E, M, N, V, U], [W, Z], {
		"a": [229, 350], "p": [343, 350], "b": [457, 350], "c": [663, 350],
		"q": [777, 350], "d": [891, 350], "t": [343, 142], "s": [777, 558],
	})
	_end(board, "l", [104, 350], E, "a", true)
	_end(board, "r", [1016, 350], E, "d")
	board.fixed.append(["b", "c", M])
	return board


static func _triangle() -> Dictionary:
	var board := _board([M, V, F, W, Z], [M, T, V], [F, W, Z], {
		"a": [287, 168], "b": [512, 168], "c": [766, 168], "d": [595, 337],
		"e": [861, 348], "f": [628, 532], "g": [290, 532],
	})
	_end(board, "t", [110, 168], T, "a", true)
	_end(board, "n", [110, 532], V, "g")
	_end(board, "w", [1017, 348], W, "e", true)
	return board


static func _ladder() -> Dictionary:
	var board := _board([N, V, U, W, Z], P.CHARGED_LEPTONS + P.NEUTRINO_FLAVORS, [W, Z], {
		"a": [262, 300], "b": [411, 300], "t": [560, 144], "m": [560, 300],
		"d": [709, 300], "e": [858, 300], "l": [411, 550], "r": [709, 550],
	})
	_end(board, "el", [116, 300], E, "a", true)
	_end(board, "mr", [1004, 300], M, "e")
	return board


static func _maze() -> Dictionary:
	var board := _board([E, M, T, N, V, U, W, Z],
		P.CHARGED_LEPTONS + P.NEUTRINO_FLAVORS, [F, W, Z], {})
	for row in 4:
		var letter: String = ["a", "b", "c", "d"][row]
		for col in 4:
			B.node(board, letter + str(col + 1), 262 + 198 * col, 136 + 142 * row, B.JUNCTION)
	# The middle rows can turn between each other. Only a few interior lines are printed.
	for leg: Array in [
		["al", [106, 136], E, "a1", true], ["ar", [1014, 136], V, "a4", false],
		["bl", [106, 278], V, "b1", true], ["br", [1014, 278], T, "b4", false],
		["cl", [106, 420], E, "c1", false], ["cr", [1014, 420], M, "c4", true],
		["dl", [106, 562], T, "d1", true], ["dr", [1014, 562], E, "d4", false],
	]:
		_end(board, leg[0], leg[1], leg[2], leg[3], leg[4])
	board.fixed.append_array([["a2", "b2", W], ["b2", "c2", U], ["a3", "b3", Z], ["c4", "d4", F]])
	return board


static func _board(tools: Array, species: Array, forces: Array, points: Dictionary) -> Dictionary:
	var board := B.make(tools, tools[0])
	B.require_charge_flow(board)
	board.merge({"species": species, "forces": forces})
	for id: String in points:
		B.node(board, id, points[id][0], points[id][1], B.JUNCTION)
	return board


static func _end(board: Dictionary, id: String, point: Array, kind: String,
		joint := "", outgoing := false) -> void:
	B.node(board, id, point[0], point[1], B.TERMINAL, kind)
	board.nodes[id].outgoing = outgoing
	if not joint.is_empty():
		board.fixed.append([id, joint, kind] if outgoing else [joint, id, kind])
