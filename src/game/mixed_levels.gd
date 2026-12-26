extends RefCounted
## Mixed interactions combine flavor, color and charge at the same junctions.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Path := preload("res://src/game/stroke_path.gd")
const E := B.CIRCLE
const M := B.TRIANGLE
const T := P.TAU
const N := P.NU_E
const V := P.NU_M
const U := P.NU_T
const F := B.WAVE
const W := P.W
const Z := P.Z
const UR := "up:r"
const UG := "up:g"
const UB := "up:b"
const DR := "down:r"
const DG := "down:g"
const DB := "down:b"
const CR := "charm:r"
const CB := "charm:b"
const SB := "strange:b"
const RG := "rg"
const RB := "rb"
const GB := "gb"


static func all() -> Array[Dictionary]:
	return [
		B.named("m-charged-current", _charged_current()),
		B.named("m-radiative-pair", _radiative_pair()),
		B.named("m-color-before-flavor", _color_before_flavor()),
		B.named("m-crossed-currents", _crossed_currents()),
		B.named("m-color-ring", _color_ring()),
		B.named("m-color-fork", _color_fork()),
		B.named("m-four-gluon-relay", _four_gluon_relay()),
		B.named("m-neutral-box", _neutral_box()),
		B.named("m-open-construction", _open_construction()),
		B.named("m-all-currents", _maze()),
	]


static func _charged_current() -> Dictionary:
	var board := _board([UR, DR, DG, F, W], [UR, DR, DG, M, N], [F, W],
		{"q": [560, 217], "l": [560, 482]})
	_end(board, "ql", [134, 217], UR, "q", true)
	_end(board, "qr", [986, 217], DR)
	_rail(board, "l", 482, M, N)
	return board


static func _radiative_pair() -> Dictionary:
	var board := _board([W, F, Z, V], [UR, DR, M, V], [F, W, Z],
		{"q": [270, 342], "c": [450, 342], "z": [660, 342], "l": [843, 342], "n": [660, 139]})
	_end(board, "u", [113, 187], UR, "q", true)
	_end(board, "d", [113, 519], DR, "q")
	_end(board, "v", [1007, 224], V)
	_end(board, "m", [1007, 519], M, "l", true)
	_end(board, "nl", [342, 139], V, "n", true)
	_end(board, "nr", [1007, 139], V, "n")
	B.node(board, "pt", 450, 414, B.PORT)
	_end(board, "p", [450, 570], F, "pt")
	board.fixed.append(["q", "c", W])
	return board


static func _color_before_flavor() -> Dictionary:
	var board := _board([UG, DR, RG, W, F], [UR, UG, DR, DG, M, U], [F, W],
		{"a": [350, 200], "b": [770, 200], "l": [350, 505], "r": [770, 505]})
	_end(board, "ul", [119, 200], UR, "a", true)
	_end(board, "dr", [1001, 200], DG, "b")
	_end(board, "gl", [119, 450], UG, "l", true)
	_end(board, "gr", [119, 554], UR, "l")
	_end(board, "ml", [1001, 450], M, "r", true)
	_end(board, "nr", [1001, 554], U, "r")
	return board


static func _crossed_currents() -> Dictionary:
	var board := _board([W, Z, F, U, V], [CR, DR, M, N, U, V], [F, W, Z],
		{"a": [365, 153], "l": [365, 347], "r": [755, 347], "b": [755, 547]})
	_rail(board, "a", 153, CR, DR)
	_end(board, "ml", [132, 347], M, "l", true)
	_end(board, "tr", [988, 347], U, "r")
	_end(board, "nl", [132, 547], N, "b")
	_end(board, "nr", [988, 547], N, "b", true)
	return board


static func _color_ring() -> Dictionary:
	var board := _board([UR, DR, UG, DG, RG, W], [UR, DR, UG, DG, E, M, N], [F, W], {
		"l": [260, 507], "r": [860, 193],
	})
	_ring(board, Vector2(560, 350), 179.0, -3.0 * PI / 4.0, ["a", "b", "c", "d"], [UR, DR, UG, DG])
	_end(board, "gl", [121, 210], "gr", "a")
	_end(board, "gr", [999, 490], RG, "c")
	_end(board, "nl", [117, 455], N, "l", true)
	_end(board, "el", [117, 570], E, "l")
	_end(board, "mr", [1003, 130], M, "r", true)
	_end(board, "nr", [1003, 245], N, "r")
	board.fixed.append(["a", "b", UR, Path.authored(board, "a", "b", UR)])
	return board


static func _color_fork() -> Dictionary:
	var board := _board([DR, RG, RB, GB, W, Z], [UR, UG, DG, DB, DR, N, M], [W, Z], {
		"a": [320, 182], "b": [320, 500], "g": [487, 348], "c": [666, 348],
		"d": [847, 348], "l": [847, 543],
	})
	_end(board, "ul", [115, 124], UR, "a", true)
	_end(board, "ug", [115, 238], UG, "a")
	_end(board, "dg", [115, 443], DG, "b", true)
	_end(board, "db", [115, 556], DB, "b")
	_end(board, "dbt", [670, 133], DB, "c", true)
	_end(board, "ur", [1005, 348], UR, "d")
	_end(board, "nl", [663, 543], N, "l", true)
	_end(board, "mr", [1005, 543], M, "l")
	return board


static func _four_gluon_relay() -> Dictionary:
	var board := _board([DB, RG, RB, W, Z], [UR, UG, DR, DB, CB, N, T], [W, Z], {
		"a": [325, 182], "b": [325, 515], "g": [515, 350], "c": [720, 182],
		"d": [720, 515], "q": [873, 182], "l": [873, 382],
	})
	board.nodes.g.capacity = 4
	_end(board, "al", [119, 123], UR, "a", true)
	_end(board, "ar", [119, 243], UG, "a")
	_end(board, "bl", [119, 455], UG, "b", true)
	_end(board, "br", [119, 571], UR, "b")
	_end(board, "cl", [654, 125], DR, "c", true)
	_end(board, "qr", [1005, 182], CB, "q")
	_end(board, "dl", [1003, 467], DB, "d", true)
	_end(board, "dr", [1003, 559], DR, "d")
	_end(board, "nl", [717, 382], N, "l", true)
	_end(board, "tr", [1005, 382], T, "l")
	board.fixed.append(["b", "g", "gr"])
	return board


static func _neutral_box() -> Dictionary:
	var board := _board([UR, UB, F, Z], [UR, UB, M, U], [F, Z],
		{"e": [560, 130], "n": [560, 568]})
	_ring(board, Vector2(560, 349), 113.0, -PI * 0.5, ["t", "r", "b", "l"], [UR, UB])
	_rail(board, "e", 130, M, M)
	_rail(board, "n", 568, U, U)
	_end(board, "gl", [123, 349], "br", "l")
	_end(board, "gr", [997, 349], RB, "r")
	return board


static func _open_construction() -> Dictionary:
	var board := _board([UR, UG, RG, W, F], [UR, UG, DG, M, N], [F, W],
		{"left": [275, 211], "q": [682, 211], "c": [443, 485], "l": [812, 485]})
	board.free_junctions = 1
	board.nodes.left.role = B.PORT
	_end(board, "ql", [110, 211], UR, "left", true)
	_end(board, "qr", [1009, 211], DG, "q")
	_end(board, "cl", [117, 485], UG, "c", true)
	_end(board, "cr", [313, 555], UR, "c")
	_end(board, "ml", [647, 557], M, "l", true)
	_end(board, "nr", [1009, 485], N, "l")
	return board


static func _maze() -> Dictionary:
	var board := _board([UR, UG, DR, DB, RG, RB, W, Z], [UR, UG, UB, DR, DB, CR, CB, SB, M], [F, W, Z],
		{"p": [275, 125], "q": [862, 125]})
	var bottom_y := 553
	for row in 4:
		var letter: String = ["a", "b", "c", "d"][row]
		for col in 5:
			# Leave a straight path under the center quark junction.
			var y := bottom_y if row == 3 and col != 2 else 203 + 100 * row
			B.node(board, letter + str(col + 1), 220 + 170 * col, y, B.JUNCTION)
	board.nodes.b3.capacity = 4
	board.nodes.c3.capacity = 4
	for leg: Array in [
		["al", [103, 203], CR, "a1", true], ["ar", [1017, 203], UB, "a5", false],
		["bl", [103, 303], DR, "b1", true], ["br", [1017, 303], CB, "b5", true],
		["cl", [103, 403], DR, "c1", false], ["cr", [1017, 403], DB, "c5", false],
		["dl", [103, bottom_y], SB, "d1", true], ["dr", [1017, bottom_y], UR, "d5", false],
		["ml", [103, 125], M, "p", true], ["mr", [1017, 125], M, "q", false],
	]:
		_end(board, leg[0], leg[1], leg[2], leg[3], leg[4])
	board.fixed.append_array([
		["d1", "d2", UB], ["d2", "d3", UB], ["p", "q", M], ["a4", "q", F], ["c5", "d5", F],
	])
	return board


static func _ring(board: Dictionary, center: Vector2, radius: float, start: float,
		ids: Array[String], kinds: Array[String]) -> void:
	var bend := radius * (1.0 - cos(PI / 4.0))
	board.bends = []
	for i in ids.size():
		var at := center + Vector2.from_angle(start + i * PI / 2.0) * radius
		B.node(board, ids[i], at.x, at.y, B.JUNCTION)
		for kind in kinds:
			board.bends.append([ids[i], ids[(i + 1) % ids.size()], kind, bend])


static func _board(tools: Array, species: Array, forces: Array, points: Dictionary) -> Dictionary:
	var board := B.make(tools, tools[0])
	B.require_charge_flow(board)
	board.merge({"species": species, "forces": forces,
		"color": true, "bundles": true})
	for id: String in points:
		B.node(board, id, points[id][0], points[id][1], B.JUNCTION)
	return board


static func _end(board: Dictionary, id: String, point: Array, kind: String,
		joint := "", outgoing := false) -> void:
	B.node(board, id, point[0], point[1], B.TERMINAL, kind)
	board.nodes[id].outgoing = outgoing
	if not joint.is_empty():
		board.fixed.append([id, joint, kind] if outgoing else [joint, id, kind])


static func _rail(board: Dictionary, id: String, y: int, incoming: String, outgoing: String) -> void:
	_end(board, id + "l", [132, y], incoming, id, true)
	_end(board, id + "r", [988, y], outgoing, id)
