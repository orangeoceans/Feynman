extends RefCounted
## Directed electron and photon diagrams, in sketch order.

const B := preload("res://src/game/boards.gd")
const E := B.CIRCLE
const S := B.SOLID
const F := B.WAVE


static func all() -> Array[Dictionary]:
	var gap := B.continuation(S, E)
	gap.merge(_rules(), true)
	gap.guide = ["lp", "rp"]
	gap.nodes.l.outgoing = true
	gap.nodes.r.outgoing = false

	var pair := _board([S])
	_joints(pair, {"a": [416, 347], "b": [704, 347]})
	pair.fixed.append(["a", "b", F])
	_terminal(pair, "tl", 176, 165, E, false)
	_terminal(pair, "bl", 176, 535, E, true, "a")
	_terminal(pair, "tr", 944, 165, E, true)
	_terminal(pair, "br", 944, 535, E, false, "b")

	var exchange := _board([S])
	_joints(exchange, {"a": [560, 230], "b": [560, 470]})
	for spec: Array in [["tl", 170, 350, 230, true], ["tr", 950, 770, 230, false],
			["bl", 170, 350, 470, false], ["br", 950, 770, 470, true]]:
		B.node(exchange, spec[0] + "p", spec[2], spec[3], B.PORT)
		_terminal(exchange, spec[0], spec[1], spec[3], E, spec[4], spec[0] + "p")
	exchange.fixed.append(["a", "b", F])

	var rails := _board([F])
	_joints(rails, {"a": [355, 188], "b": [355, 350], "c": [752, 350], "d": [752, 512]})
	_terminal(rails, "tl", 145, 188, E, true, "a")
	_terminal(rails, "tr", 975, 188, E, false, "a")
	_terminal(rails, "ml", 145, 350, E, true, "b")
	_terminal(rails, "mr", 975, 350, E, false, "c")
	_terminal(rails, "bl", 145, 512, E, false, "d")
	_terminal(rails, "br", 975, 512, E, true, "d")
	rails.fixed.append(["b", "c", E])

	var fold := _board([S])
	_joints(fold, {"a": [714, 194], "b": [397, 350], "c": [714, 506]})
	_terminal(fold, "tl", 151, 194, E, true)
	_terminal(fold, "bl", 151, 506, E, false)
	_terminal(fold, "tr", 965, 194, F, false, "a")
	_terminal(fold, "ml", 151, 350, F, true, "b")
	_terminal(fold, "br", 965, 506, F, false, "c")

	var mirror := _board([S, F])
	_joints(mirror, {"a": [421, 194], "b": [302, 350], "c": [421, 506]})
	_terminal(mirror, "tl", 151, 194, F, true, "a")
	_terminal(mirror, "ml", 151, 350, F, true)
	_terminal(mirror, "bl", 151, 506, F, true, "c")
	_terminal(mirror, "tr", 965, 194, E, true)
	_terminal(mirror, "br", 965, 506, E, false)

	return [
		B.named("a-arrow", gap),
		B.named("a-opposite-pair", pair),
		B.named("a-exchange", exchange),
		B.named("a-three-rails", rails),
		B.named("a-fold", fold),
		B.named("a-mirror", mirror),
		B.named("a-ring", _ring()),
		B.named("a-weave", _weave()),
		B.named("a-triangle", _triangle()),
	]


static func _ring() -> Dictionary:
	var board := _board([S, F])
	_joints(board, {"lt": [275, 247], "lm": [275, 350], "lb": [275, 453],
		"rt": [845, 247], "rm": [845, 350], "rb": [845, 453]})
	_terminal(board, "li", 275, 139, E, true)
	_terminal(board, "lo", 275, 561, E, false)
	_terminal(board, "ri", 845, 561, E, true)
	_terminal(board, "ro", 845, 139, E, false)
	_terminal(board, "lp", 121, 350, F, true)
	_terminal(board, "rp", 999, 350, F, false)

	var cycle := ["t", "ur", "dr", "b", "dl", "ul"]
	board.bends = []
	for i in cycle.size():
		var at := Vector2(560, 350) + Vector2.UP.rotated(i * TAU / cycle.size()) * 153
		B.node(board, cycle[i], roundf(at.x), roundf(at.y), B.JUNCTION)
		board.bends.append([cycle[i], cycle[(i + 1) % cycle.size()], S, 153 * (1.0 - cos(PI / 6.0))])
	board.fixed.append(["t", "b", F])
	return board


static func _weave() -> Dictionary:
	var board := _board([S])
	board.replay_policy = B.REPLAY_COMPTON
	_joints(board, {
		"a": [235, 122], "b": [495, 122], "c": [625, 122], "e": [755, 122],
		"f": [235, 234], "d": [365, 234], "h": [495, 234], "j": [625, 234], "k": [755, 234],
		"g": [235, 346], "m": [365, 346], "i": [495, 346], "o": [625, 346], "t": [755, 346], "r": [885, 346],
		"p": [495, 458], "q": [625, 458], "v": [755, 458], "u": [885, 458],
		"n": [495, 570], "s": [625, 570], "z": [885, 570],
	})
	_terminal(board, "l", 105, 122, E, true)
	_terminal(board, "out", 1015, 346, E, false)
	_terminal(board, "p1", 105, 234, F, true, "f")
	_terminal(board, "p2", 105, 346, F, true, "g")
	board.fixed.append_array([["a", "d", F], ["b", "c", F], ["e", "r", F, 25.0],
		["h", "i", F], ["j", "k", F], ["m", "n", F, -38.0],
		["o", "p", F], ["q", "s", F], ["t", "u", F], ["v", "z", F]])
	return board


static func _triangle() -> Dictionary:
	var board := _board([S, F])
	_joints(board, {"a": [311, 225], "b": [457, 225], "c": [682, 225], "d": [824, 225],
		"e": [570, 366], "f": [824, 511], "g": [570, 511]})
	_terminal(board, "tl", 140, 150, E, true, "a")
	_terminal(board, "bl", 140, 314, E, false, "a")
	_terminal(board, "tr", 977, 225, E, true, "d")
	_terminal(board, "br", 977, 511, F, false, "f")
	_terminal(board, "l", 155, 511, E, false)
	return board


static func _rules() -> Dictionary:
	return {"species": [E], "forces": [F], "directed": true, "parallel_lines": true,
		"replay_policy": B.REPLAY_QED}


static func _board(tools: Array) -> Dictionary:
	var board := B.make(tools, tools[0])
	board.merge(_rules())
	return board


static func _joints(board: Dictionary, positions: Dictionary) -> void:
	for id: String in positions:
		B.node(board, id, positions[id][0], positions[id][1], B.JUNCTION)


static func _terminal(board: Dictionary, id: String, x: float, y: float, kind: String,
		outgoing: bool, joint := "") -> void:
	B.node(board, id, x, y, B.TERMINAL, kind)
	if kind == E:
		board.nodes[id].outgoing = outgoing
	if not joint.is_empty():
		board.fixed.append([id if outgoing else joint, joint if outgoing else id, kind])
