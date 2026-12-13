extends RefCounted
## Saved regression fixtures for the replaced chapter.

const B := preload("res://src/game/boards.gd")
const E := B.CIRCLE
const S := B.SOLID
const F := B.WAVE


static func all() -> Dictionary:
	var boards := crossing()
	var ids := ["a-arrow", "a-repair", "a-pair", "a-flip", "a-diagonals", "a-bridge", "a-crossed", "a-electron-pair"]
	var result := {}
	for i in ids.size():
		boards[i].merge({"id": ids[i], "chapter": 1})
		result[ids[i]] = boards[i]
	var pair := _practice_pair()
	pair.merge({"id": "a-p3", "chapter": 1})
	result[pair.id] = pair
	return result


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


static func _practice_pair() -> Dictionary:
	var pair := _board([S, F], [E], [F], true, 2)
	_ends(pair, [["tl", 164, 233, E, "", true], ["bl", 164, 467, E, "", false],
		["tr", 956, 233, E, "", false], ["br", 956, 467, E, "", true]])
	return pair




static func _strand(tools: Array, kind: String, species: Array, directed := false) -> Dictionary:
	var board := B.continuation(tools[0], kind)
	board.merge({"tools": tools, "species": species, "forces": [], "directed": directed}, true)
	if directed:
		board.nodes.l.outgoing = true
		board.nodes.r.outgoing = false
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


static func _board(tools: Array, species: Array, forces: Array, directed := false, free := 0) -> Dictionary:
	var board := B.make(tools, tools[0], free)
	board.merge({"species": species, "forces": forces, "directed": directed})
	return board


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
