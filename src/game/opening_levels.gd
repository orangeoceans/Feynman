extends RefCounted
## Electromagnetism boards adapted from the introductory sketch, in reading order.

const B := preload("res://src/game/boards.gd")
const E := B.CIRCLE
const S := B.SOLID
const F := B.WAVE


static func all() -> Array[Dictionary]:
	var solid_gap := B.continuation(S, E)
	solid_gap.guide = ["lp", "rp"]

	var stub := B.make([F], F)
	B.rail(stub, "j", 241, E)
	B.node(stub, "p", 560, 406, B.PORT)
	_end(stub, "pt", 560, 546, F, "p")
	stub.guide = ["j", "p"]

	var corner := B.make([S, F], F)
	_joints(corner, {"j": Vector2(475, 352)})
	_end(corner, "t", 245, 204, E, "j")
	_end(corner, "p", 880, 352, F, "j")
	_end(corner, "b", 245, 497, E)

	var emission := B.make([F], F)
	B.rail(emission, "j", 241, E)
	_end(emission, "p", 560, 494, F)

	var pair := B.make([S], S)
	_joints(pair, {"a": Vector2(427, 350), "b": Vector2(693, 350)})
	pair.fixed.append(["a", "b", F])
	for end: Array in [["tl", 190, 211], ["bl", 190, 489], ["tr", 930, 211], ["br", 930, 489]]:
		_end(pair, end[0], end[1], end[2], E)

	var steps := B.make([S, F], F)
	_joints(steps, {"a": Vector2(420, 505), "b": Vector2(420, 371),
		"c": Vector2(675, 371), "d": Vector2(675, 237)})
	steps.fixed.append_array([["a", "b", S], ["b", "c", S], ["c", "d", S]])
	_end(steps, "l", 170, 505, E, "a")
	_end(steps, "r", 932, 141, F, "d")
	_end(steps, "pa", 632, 522, F)
	_end(steps, "pb", 221, 261, F)
	_end(steps, "pc", 897, 371, F)
	_end(steps, "e", 931, 237, E)

	var box := B.make([S, F], S)
	_joints(box, {"a": Vector2(395, 221), "b": Vector2(675, 221),
		"c": Vector2(675, 479), "d": Vector2(395, 479)})
	box.fixed.append_array([["a", "d", S], ["b", "c", S]])
	_end(box, "lt", 153, 221, F, "a")
	_end(box, "lb", 153, 479, F, "d")
	_end(box, "rt", 946, 221, F)
	_end(box, "rb", 946, 479, F)

	var five := B.make([S, F], S)
	_joints(five, {"a": Vector2(350, 343), "b": Vector2(525, 198), "c": Vector2(678, 291),
		"d": Vector2(785, 385), "e": Vector2(635, 501)})
	_end(five, "l", 144, 343, F, "a")
	_end(five, "t", 746, 160, F, "b")
	_end(five, "r", 984, 385, F, "d")

	var diamond := B.make([S, F], S)
	_joints(diamond, {"a": Vector2(336, 351), "b": Vector2(560, 168),
		"c": Vector2(784, 351), "d": Vector2(560, 534)})
	_end(diamond, "l", 144, 351, F, "a")
	_end(diamond, "r", 976, 351, F, "c")

	var rings := B.make([F], F)
	_ring(rings, ["ll", "lt", "lr", "lb"], Vector2(332, 425), 111.0)
	_ring(rings, ["ul", "ut", "ur", "ub"], Vector2(557, 244), 104.0)
	B.node(rings, "rr", 922, 414, B.JUNCTION)
	B.node(rings, "rl", 720, 414, B.JUNCTION)
	rings.fixed.append_array([["rl", "rr", S, 101.0], ["rl", "rr", S, -101.0]])
	_end(rings, "l", 106, 425, F)
	_end(rings, "r", 1014, 414, F)

	var arc := B.make([S], S)
	_joints(arc, {"a": Vector2(391, 420), "b": Vector2(729, 420)})
	arc.fixed.append(["a", "b", F])
	arc.bends = [["a", "b", S, 165.0]]
	_end(arc, "l", 155, 420, E, "a")
	_end(arc, "r", 965, 420, E, "b")

	var nested := B.make([S, F], S)
	_ring(nested, ["ol", "ot", "or", "ob"], Vector2(560, 350), 198.0)
	_joints(nested, {"il": Vector2(460, 350), "it": Vector2(560, 250),
		"ir": Vector2(660, 350), "ib": Vector2(560, 450)})
	nested.fixed.append(["il", "ir", F])
	nested.bends = _ring_edges(["il", "it", "ir", "ib"], 100.0)
	_end(nested, "l", 147, 350, F)
	_end(nested, "r", 973, 350, F)

	var boards: Array[Dictionary] = [
		B.named("o-solid-continuation", solid_gap),
		B.named("o-wave-continuation", B.continuation(F, F)),
		B.named("o-photon-stub", stub),
		B.named("o-corner", corner),
		B.named("o-emission", emission),
		B.named("o-annihilation", pair),
		B.named("o-staircase", steps),
		B.named("o-box", box),
		B.named("o-five-vertex", five),
		B.named("o-diamond", diamond),
		B.named("o-three-rings", rings),
		B.named("o-arc", arc),
		B.named("o-nested", nested),
	]
	for board in boards:
		board.parallel_lines = true
		board.replay_policy = B.REPLAY_QED
	return boards


static func _joints(board: Dictionary, positions: Dictionary) -> void:
	for id: String in positions:
		var at: Vector2 = positions[id]
		B.node(board, id, at.x, at.y, B.JUNCTION)


static func _end(board: Dictionary, id: String, x: float, y: float, kind: String, joint := "") -> void:
	B.node(board, id, x, y, B.TERMINAL, kind)
	if not joint.is_empty():
		board.fixed.append([joint, id, kind])


static func _ring_edges(ids: Array, radius: float) -> Array:
	var edges := []
	for i in ids.size():
		edges.append([ids[i], ids[(i + 1) % ids.size()], S, radius * (1.0 - sqrt(0.5))])
	return edges


static func _ring(board: Dictionary, ids: Array, center: Vector2, radius: float) -> void:
	for i in ids.size():
		var at := center + Vector2.LEFT.rotated(i * PI * 0.5) * radius
		B.node(board, ids[i], roundf(at.x), roundf(at.y), B.JUNCTION)
	board.fixed.append_array(_ring_edges(ids, radius))
