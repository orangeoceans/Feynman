extends RefCounted
## Archived alternate-solution fixtures for the original weak practice boards.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const E := B.CIRCLE
const M := B.TRIANGLE
const S := B.SOLID
const F := B.WAVE
const N := P.NU_E
const V := P.NU_M
const D := P.DASH
const W := P.W


static func all() -> Dictionary:
	return _weak()


static func _weak() -> Dictionary:
	var bridge := _board([F, W], [E, N], [F, W])
	_rail(bridge, "t", 232, [560], E, N)
	_rail(bridge, "b", 468, [560], N, E)

	var radiation := _board([S, D, F, W], [E, M, N, V], [F, W], false, 3)
	_ends(radiation, [["ml", 164, 286, M], ["mr", 956, 176, V], ["nr", 956, 307, N],
		["er", 956, 427, E], ["ph", 956, 544, F]])
	return {"w-p1": bridge, "w-p3": radiation}


static func _board(tools: Array, species: Array, forces: Array, directed := false, free := 0) -> Dictionary:
	var board := B.make(tools, tools[0], free)
	board.merge({"species": species, "forces": forces, "directed": directed})
	return board


static func _dots(board: Dictionary, points: Dictionary) -> void:
	for id: String in points:
		B.node(board, id, points[id][0], points[id][1], B.JUNCTION)


# Each terminal joins a named dot, or gets a short stub to a new port.
static func _ends(board: Dictionary, specs: Array) -> void:
	for spec: Array in specs:
		var id: String = spec[0]
		var at := Vector2(spec[1], spec[2])
		var outward: bool = spec[5] if spec.size() > 5 else at.x < 560
		var dot: String = spec[4] if spec.size() > 4 else ""
		B.node(board, id, at.x, at.y, B.TERMINAL, spec[3])
		if board.get("directed", false):
			board.nodes[id].outgoing = outward
		if dot.is_empty():
			dot = id + "p"
			var length := 150 if spec[3] == F else 104
			B.node(board, dot, at.x + (length if at.x < 560 else -length), at.y, B.PORT)
		board.fixed.append([id, dot, spec[3]] if outward else [dot, id, spec[3]])


static func _rail(board: Dictionary, id: String, y: float, xs: Array, first: String, last := "") -> void:
	for i in xs.size():
		B.node(board, id + str(i), xs[i], y, B.JUNCTION)
		if i > 0:
			board.fixed.append([id + str(i - 1), id + str(i), first])
	_ends(board, [[id + "l", 164, y, first, id + "0"], [id + "r", 956, y,
		first if last.is_empty() else last, id + str(xs.size() - 1)]])
