extends RefCounted

const SOLID := "solid"
const WAVE := "wave"
const CIRCLE := "circle"
const TRIANGLE := "triangle"
const TERMINAL := "terminal"
const PORT := "port"
const JUNCTION := "junction"


static func opening() -> Array[Dictionary]:
	var photon := make([WAVE], WAVE)
	rail(photon, "j", 241, CIRCLE)
	node(photon, "p", 560, 494, TERMINAL, WAVE)
	photon.guide = ["j", "p"]

	var turn := make([WAVE], WAVE)
	node(turn, "j", 439, 353, JUNCTION)
	_leg(turn, "tl", 164, 213, "j", CIRCLE)
	_leg(turn, "bl", 164, 493, "j", CIRCLE)
	node(turn, "p", 956, 353, TERMINAL, WAVE)

	var electron := make([SOLID, WAVE], WAVE)
	node(electron, "j", 560, 241, JUNCTION)
	_leg(electron, "l", 164, 241, "j", CIRCLE)
	_leg(electron, "p", 560, 494, "j", WAVE)
	node(electron, "r", 956, 241, TERMINAL, CIRCLE)

	var middle := make([SOLID, WAVE], WAVE)
	node(middle, "left", 407, 353, JUNCTION)
	node(middle, "right", 713, 353, JUNCTION)
	_leg(middle, "tl", 164, 230, "left", CIRCLE)
	_leg(middle, "bl", 164, 480, "left", WAVE)
	_leg(middle, "tr", 956, 230, "right", CIRCLE)
	_leg(middle, "br", 956, 480, "right", WAVE)

	var boards: Array[Dictionary] = [
		continuation(SOLID, CIRCLE), continuation(WAVE, WAVE),
		photon, turn, electron, bridge(CIRCLE, CIRCLE), middle,
	]
	boards[0].guide = ["lp", "rp"]
	var sideways := make([SOLID, WAVE], SOLID, 1)
	node(sideways, "left", 422, 355, JUNCTION)
	for end: Array in [["lt", "rtp", "rt", 227], ["lb", "rbp", "rb", 483]]:
		_leg(sideways, end[0], 164, end[3], "left", CIRCLE)
		node(sideways, end[1], 852, end[3], PORT)
		_leg(sideways, end[2], 956, end[3], end[1], CIRCLE)
	var placement := sideways.duplicate(true)
	placement.brush = WAVE
	node(placement, "wp", 560, 355, PORT)
	placement.fixed.append(["left", "wp", WAVE])
	boards.append(placement)
	boards.append(sideways)

	for with_rail: bool in [false, true]:
		var loop := make([SOLID, WAVE], WAVE if with_rail else SOLID)
		if with_rail:
			rail(loop, "upper", 167, CIRCLE)
		else:
			loop.hold_incomplete = true
		var top := 329 if with_rail else 227
		socket(loop, "a", 411, 164, top, not with_rail)
		socket(loop, "b", 709, 956, top)
		socket(loop, "c", 709, 956, 493 if with_rail else 460)
		socket(loop, "d", 411, 164, 493 if with_rail else 460)
		boards.append(loop)
	return boards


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


static func _leg(board: Dictionary, id: String, x: float, y: float, joint: String, kind: String) -> void:
	node(board, id, x, y, TERMINAL, kind)
	board.fixed.append([id, joint, kind])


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


static func socket(board: Dictionary, id: String, x: float, outer_x: float, y: float, stub := true) -> void:
	node(board, id, x, y, JUNCTION)
	if stub:
		node(board, id + "t", outer_x, y, TERMINAL, WAVE)
		board.fixed.append([id + "t", id, WAVE])
