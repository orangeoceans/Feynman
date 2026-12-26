extends RefCounted

const SOLID := "solid"
const WAVE := "wave"
const CIRCLE := "circle"
const TRIANGLE := "triangle"
const TERMINAL := "terminal"
const PORT := "port"
const JUNCTION := "junction"
const REPLAY_QED := "electromagnetism"
const REPLAY_COMPTON := "compton"
const REPLAY_INTERACTIONS := "interactions"
const REPLAY_POLICIES := [REPLAY_QED, REPLAY_COMPTON, REPLAY_INTERACTIONS]
const FIELD := Rect2(87, 111, 946, 469)


static func named(id: String, board: Dictionary) -> Dictionary:
	board.id = id
	return board


static func continuation(brush: String, kind: String) -> Dictionary:
	var board := make([brush], brush)
	var y := 350.0
	node(board, "l", 250, y, TERMINAL, kind)
	node(board, "lp", 400, y, PORT)
	node(board, "rp", 720, y, PORT)
	node(board, "r", 870, y, TERMINAL, kind)
	board.fixed = [["l", "lp", kind], ["rp", "r", kind]]
	return board


static func bridge(upper: String, lower: String) -> Dictionary:
	var board := make([WAVE], WAVE)
	rail(board, "upper", 238, upper)
	rail(board, "lower", 460, lower)
	return board


static func make(tools: Array, brush: String, free_junctions := 0) -> Dictionary:
	return {
		"nodes": {}, "fixed": [], "tools": tools, "brush": brush,
		"free_junctions": free_junctions, "guide": [],
	}


static func node(board: Dictionary, id: String, x: float, y: float, role: String, kind := "") -> void:
	board.nodes[id] = {"at": Vector2(x, y), "role": role, "kind": kind}


static func rail(board: Dictionary, id: String, y: float, kind: String) -> void:
	node(board, id, 560, y, JUNCTION)
	node(board, id + "l", 164, y, TERMINAL, kind)
	node(board, id + "r", 956, y, TERMINAL, kind)
	board.fixed.append_array([[id + "l", id, kind], [id, id + "r", kind]])


static func require_charge_flow(board: Dictionary) -> void:
	board.directed = true
	board.w_charge = true
