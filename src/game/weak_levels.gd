extends RefCounted
## The fifteen W-boson sketches, in order before the first Z.

const Neutral := preload("res://src/game/neutral_levels.gd")
const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const E := B.CIRCLE
const S := B.SOLID
const N := P.NU_E
const D := P.DASH
const F := B.WAVE
const W := P.W


static func all() -> Array[Dictionary]:
	var boards: Array[Dictionary] = [
		B.named("w-first-w", _first_w()),
		B.named("w-exchange", _exchange()),
		B.named("w-outgoing-neutrino", _outgoing_neutrino()),
		B.named("w-four-ends", _four_ends()),
		B.named("w-diagonal-neutrino", _diagonal_neutrino()),
		B.named("w-two-paths", _two_paths()),
		B.named("w-photon-neutrinos", _photon_to_neutrinos()),
		B.named("w-double-exchange", _double_exchange()),
		B.named("w-charged-after-w", _charged_after_w()),
		B.named("w-radiation-network", _radiation_network()),
		B.named("w-gauge-rails", _gauge_rails()),
		B.named("w-annihilation", _annihilation()),
		B.named("w-diamond", _diamond()),
		B.named("w-loop-links", _loop_links()),
		B.named("w-nested", _nested()),
	]
	boards.append_array(Neutral.all())
	return boards


static func _first_w() -> Dictionary:
	return _board([W], {"a": [509, 345]},
		[["e", 158, 379, E, true], ["n", 875, 145, N, false], ["w", 871, 505, W, true]],
		[["e", "a", E], ["a", "n", N]])


static func _exchange() -> Dictionary:
	return _board([W], {"a": [410, 350], "b": [716, 350]},
		[["tl", 162, 155, E, true], ["bl", 151, 533, N, false],
		["tr", 954, 155, N, true], ["br", 963, 541, E, false]],
		[["tl", "a", E], ["a", "bl", N], ["tr", "b", N], ["b", "br", E]])


static func _outgoing_neutrino() -> Dictionary:
	return _board([S, D], {"a": [486, 239]},
		[["e", 167, 239, E, true], ["w", 486, 535, W, true], ["n", 927, 239, N, false]],
		[["e", "a", E], ["w", "a", W]])


static func _four_ends() -> Dictionary:
	return _board([S, D], {"a": [560, 213], "b": [560, 487]},
		[["tl", 164, 213, N, true], ["tr", 956, 213, E, false],
		["bl", 164, 487, E, true], ["br", 956, 487, N, false]], [["a", "b", W]])


static func _diagonal_neutrino() -> Dictionary:
	return _board([S, D], {"a": [399, 230], "b": [719, 465]},
		[["tl", 158, 230, W, false], ["tr", 963, 205, E, false],
		["bl", 156, 496, E, true], ["br", 967, 465, W, true]],
		[["a", "tl", W], ["br", "b", W]])


static func _two_paths() -> Dictionary:
	var board := _board([S, D], {"a": [398, 360], "b": [730, 360]},
		[["l", 149, 360, W, true], ["r", 970, 360, W, false]], [["l", "a", W], ["b", "r", W]])
	board.parallel_lines = true
	board.bends = [["a", "b", D, 115.0], ["b", "a", S, 2.0]]
	return board


static func _photon_to_neutrinos() -> Dictionary:
	var board := _board([S, D, W], {"source": [337, 350], "a": [555, 350],
		"b": [756, 175], "c": [756, 521]},
		[["tl", 147, 194, E, true], ["bl", 147, 506, E, false],
		["tr", 987, 175, N, true], ["br", 987, 521, N, false]],
		[["tl", "source", E], ["source", "bl", E], ["source", "a", F],
		["tr", "p", N], ["q", "br", N]])
	B.node(board, "p", 866, 175, B.PORT)
	B.node(board, "q", 866, 521, B.PORT)
	return board


static func _double_exchange() -> Dictionary:
	var board := _board([S, D, F, W], {"a": [351, 350], "b": [456, 167],
		"c": [666, 167], "d": [771, 350], "e": [666, 533], "g": [456, 533]},
		[["l", 133, 350, F], ["r", 987, 350, F]], [["b", "c", N, 28.0]])
	board.bends = [["a", "b", S, 28.0], ["c", "d", S, 28.0], ["d", "e", S, 28.0],
		["e", "g", D, 28.0], ["g", "a", S, 28.0]]
	return board


static func _charged_after_w() -> Dictionary:
	return _board([S, D], {"a": [407, 232], "b": [702, 463]},
		[["tl", 150, 232, W, false], ["tr", 961, 202, N, true],
		["bl", 149, 463, E, false], ["br", 968, 463, F]],
		[["a", "tl", W], ["b", "br", F]])


static func _radiation_network() -> Dictionary:
	return _board([S, D, F, W], {"a": [344, 204], "b": [588, 204], "c": [777, 204],
		"d": [498, 351], "e": [498, 501], "f": [777, 501]},
		[["tl", 137, 204, W, false], ["tr", 980, 204, E, true],
		["bl", 137, 501, E, false], ["br", 980, 501, W, true]],
		[["a", "tl", W], ["br", "f", W]])


static func _gauge_rails() -> Dictionary:
	return _board([F], {"a": [560, 215], "b": [560, 481]},
		[["tl", 143, 215, W, false], ["tr", 975, 215, W, true],
		["bl", 143, 481, W, false], ["br", 975, 481, W, true]],
		[["a", "tl", W], ["tr", "a", W], ["b", "bl", W], ["br", "b", W]])


static func _annihilation() -> Dictionary:
	return _board([W, S, F], {"a": [381, 348], "b": [738, 348]},
		[["tl", 164, 153, W, false], ["tr", 963, 145, E, true],
		["bl", 151, 544, W, true], ["br", 969, 541, E, false]], [["a", "tl", W], ["tr", "b", E]])


static func _diamond() -> Dictionary:
	return _board([W, F], {"a": [335, 348], "b": [559, 151], "c": [790, 348], "d": [559, 545]},
		[["l", 134, 348, F], ["r", 992, 348, F]], [["b", "a", W], ["d", "c", W]])


static func _loop_links() -> Dictionary:
	return _board([S, D, F, W], {"a": [426, 171], "b": [697, 171], "c": [697, 529],
		"d": [426, 529], "i": [426, 350], "j": [697, 350], "p": [271, 350], "q": [852, 350]},
		[["l", 117, 350, F], ["r", 1007, 350, F]], [["a", "i", E], ["d", "c", N]])


static func _nested() -> Dictionary:
	var board := _board([S, D, F, W], {"l": [346, 350], "t": [560, 136], "r": [774, 350],
		"b": [560, 564], "p": [452, 350], "u": [560, 242], "q": [668, 350], "v": [560, 458]},
		[["in", 113, 350, F], ["out", 1007, 350, F]], [["r", "t", W, -63.0]])
	board.bends = [["l", "t", S, 63.0], ["b", "r", W, -63.0], ["b", "l", S, 63.0],
		["u", "p", W, -32.0], ["p", "v", W, -32.0], ["u", "q", S, 32.0], ["q", "v", S, 32.0]]
	return board


static func _board(tools: Array, joints: Dictionary, terminals: Array, fixed: Array) -> Dictionary:
	var board := B.make(tools, tools[0])
	B.require_charge_flow(board)
	board.merge({"species": [E, N], "forces": [F, W], "fixed": fixed}, true)
	for id: String in joints:
		B.node(board, id, joints[id][0], joints[id][1], B.JUNCTION)
	for terminal: Array in terminals:
		var id: String = terminal[0]
		B.node(board, id, terminal[1], terminal[2], B.TERMINAL, terminal[3])
		if terminal.size() > 4:
			board.nodes[id].outgoing = terminal[4]
	return board
