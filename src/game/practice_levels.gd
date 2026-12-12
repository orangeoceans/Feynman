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
const Q := P.QUARK


static func all() -> Dictionary:
	var boards := {}
	for chapter in [_opening(), _antiparticles(), _weak(), _strong(), _color(), _flavor()]:
		boards.merge(chapter)
	return boards


static func _opening() -> Dictionary:
	var ends := B.make([S, F], F)
	_dots(ends, {"a": [415, 350], "b": [705, 350]})
	ends.fixed.append(["a", "b", E])
	_ends(ends, [["l", 164, 245, E], ["r", 956, 245, E],
		["lpw", 164, 465, F, "a"], ["rpw", 956, 465, F, "b"]])

	var rails := B.make([S, F], F)
	_rail(rails, "t", 195, [420], E)
	_rail(rails, "m", 350, [420, 700], E)
	_rail(rails, "b", 505, [700], E)

	var loop := B.make([S, F], F, 3)
	loop.hold_incomplete = true
	_dots(loop, {"a": [435, 275]})
	_ends(loop, [["tl", 164, 225, F, "a"], ["bl", 164, 475, F],
		["tr", 956, 225, F], ["br", 956, 475, F]])
	return {"o-p1": ends, "o-p2": rails, "o-p3": loop}


static func _antiparticles() -> Dictionary:
	var reverse := _board([S, F], [E], [F], true)
	_dots(reverse, {"a": [552, 237], "b": [552, 463]})
	_ends(reverse, [["tl", 164, 237, E, "a", true], ["bl", 164, 463, E, "b", false],
		["tr", 956, 237, F, "a"], ["br", 956, 463, F, "b"]])

	var thread := _board([S, F], [E], [F], true)
	_dots(thread, {"a": [365, 352], "b": [560, 352], "c": [755, 352]})
	_ends(thread, [["l", 164, 352, E, "a"], ["r", 956, 352, E, "c"],
		["in", 164, 172, F, "a"], ["low", 560, 540, F, "b"], ["out", 956, 172, F, "c"]])

	var pair := _board([S, F], [E], [F], true, 2)
	_ends(pair, [["tl", 164, 233, E, "", true], ["bl", 164, 467, E, "", false],
		["tr", 956, 233, E, "", false], ["br", 956, 467, E, "", true]])
	return {"a-p1": reverse, "a-p2": thread, "a-p3": pair}


static func _weak() -> Dictionary:
	var bridge := _board([F, W, Z], [E, N], [F, W, Z])
	_rail(bridge, "t", 232, [560], E, N)
	_rail(bridge, "b", 468, [560], N, E)

	var neighbors := _board([F, W, Z], [E, M, N], [F, W, Z])
	neighbors.compare_brushes = [F, Z]
	_rail(neighbors, "t", 195, [405], N)
	_rail(neighbors, "m", 350, [405, 715], E)
	_rail(neighbors, "b", 505, [715], M)

	var radiation := _board([S, D, F, W], [E, M, N, V], [F, W], false, 3)
	_ends(radiation, [["ml", 164, 286, M], ["mr", 956, 176, V], ["nr", 956, 307, N],
		["er", 956, 427, E], ["ph", 956, 544, F]])
	return {"w-p1": bridge, "w-p2": neighbors, "w-p3": radiation}


static func _strong() -> Dictionary:
	var middle := _board([S, G], [Q], [G])
	_middle(middle, Q)

	var tree := _board([G], [Q], [G], false, 3)
	tree.free_four_way = true
	_ends(tree, [["l1", 164, 230, G], ["l2", 164, 470, G], ["r1", 956, 168, G],
		["r2", 956, 350, G], ["r3", 956, 532, G]])

	var radiate := _board([S, G], [E, Q], [F, G], false, 8)
	_dots(radiate, {"a": [337, 350], "b": [580, 350]})
	radiate.fixed.append(["a", "b", F])
	_ends(radiate, [["tl", 164, 225, E, "a"], ["bl", 164, 475, E, "a"],
		["qt", 956, 172, Q], ["g1", 956, 287, G], ["g2", 956, 413, G], ["qb", 956, 528, Q]])
	return {"s-p1": middle, "s-p2": tree, "s-p3": radiate}


static func _color() -> Dictionary:
	var swap := _color_board(["rb", "br"])
	_rail(swap, "t", 232, [560], "qb", "qr")
	_rail(swap, "b", 468, [560], "qr", "qb")

	var tag := _color_board(P.COLORED_QUARKS + ["rg", "rb", "gb"])
	_dots(tag, {"a": [364, 350], "b": [585, 350], "q": [775, 256]})
	tag.fixed.append_array([["a", "b", F], ["b", "q", S]])
	_ends(tag, [["tl", 164, 231, E, "a", true], ["bl", 164, 469, E, "a", false],
		["qr", 956, 188, "qg", "q", false]])
	B.node(tag, "g", 956, 322, B.TERMINAL, "rg")
	tag.nodes.g.outgoing = false
	B.node(tag, "anti", 956, 501, B.TERMINAL, Q)
	tag.nodes.anti.outgoing = true
	tag.tag = ["anti", "b"]
	tag.brush = "rb"

	var forks := _color_board(P.COLOR_CURLS)
	_dots(forks, {"a": [405, 350], "b": [705, 267]})
	_ends(forks, [["in", 164, 350, "rg"], ["r1", 956, 177, "rg"],
		["r2", 956, 354, "gb"], ["r3", 956, 524, "bg"]])
	return {"c-p1": swap, "c-p2": tag, "c-p3": forks}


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


static func _color_board(tools: Array) -> Dictionary:
	var board := _board(tools, [E] + P.COLORED_QUARKS, [F], true)
	board.color = true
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
