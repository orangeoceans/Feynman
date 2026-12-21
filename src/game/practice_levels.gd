extends RefCounted
## Reinforcement boards from the Practice Puzzles design page.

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
const Z := P.Z
const G := P.CURL


static func all() -> Dictionary:
	var boards := {}
	for chapter in [_weak(), _flavor()]:
		boards.merge(chapter)
	return boards


static func _weak() -> Dictionary:
	var bridge := _board([F, W], [E, N], [F, W])
	_rail(bridge, "t", 232, [560], E, N)
	_rail(bridge, "b", 468, [560], N, E)

	var radiation := _board([S, D, F, W], [E, M, N, V], [F, W], false, 3)
	_ends(radiation, [["ml", 164, 286, M], ["mr", 956, 176, V], ["nr", 956, 307, N],
		["er", 956, 427, E], ["ph", 956, 544, F]])
	return {"w-p1": bridge, "w-p3": radiation}


static func _flavor() -> Dictionary:
	var marks := _board([P.STRANGE, P.UP, P.CHARM], [P.UP, P.CHARM, P.STRANGE], [G], true)
	_middle(marks, P.CHARM)

	var count := _board([P.STRANGE, P.UP, P.DOWN], [P.UP, P.DOWN, P.STRANGE, M, V], [W], true)
	count.optional = true
	_dots(count, {"t": [560, 237]})
	_rail(count, "b", 463, [560], M, V)
	_ends(count, [["tl", 164, 237, P.UP, "t"], ["tr", 956, 237, P.DOWN]])
	count.fixed.append(["t", "b0", W])

	var exchange := _board([F, Z, W], [P.UP, P.STRANGE], [F, Z, W], true)
	_rail(exchange, "t", 232, [560], P.UP, P.STRANGE)
	_rail(exchange, "b", 468, [560], P.STRANGE, P.UP)
	for board in [marks, count, exchange]:
		board.bundles = true
	return {"f-p1": marks, "f-p2": count, "f-p3": exchange}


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
			B.node(board, dot, at.x + (104 if at.x < 560 else -104), at.y, B.PORT)
		board.fixed.append([id, dot, spec[3]] if outward else [dot, id, spec[3]])


static func _rail(board: Dictionary, id: String, y: float, xs: Array, first: String, last := "") -> void:
	for i in xs.size():
		B.node(board, id + str(i), xs[i], y, B.JUNCTION)
		if i > 0:
			board.fixed.append([id + str(i - 1), id + str(i), first])
	_ends(board, [[id + "l", 164, y, first, id + "0"], [id + "r", 956, y,
		first if last.is_empty() else last, id + str(xs.size() - 1)]])


static func _middle(board: Dictionary, kind: String) -> void:
	_dots(board, {"a": [410, 350], "b": [710, 350]})
	_ends(board, [["tl", 164, 223, kind, "a"], ["bl", 164, 477, G, "a"],
		["tr", 956, 223, kind, "b"], ["br", 956, 477, G, "b"]])
