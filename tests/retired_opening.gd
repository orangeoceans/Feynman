extends RefCounted
## Retired campaign boards used by regression tests for free placement and replay.

const B := preload("res://src/game/boards.gd")
const SOLID := B.SOLID
const WAVE := B.WAVE
const CIRCLE := B.CIRCLE
const TERMINAL := B.TERMINAL
const PORT := B.PORT
const JUNCTION := B.JUNCTION
const IDS := ["o-electron", "o-bridge", "o-solid", "o-place", "o-second-dot", "o-loop", "o-loop-rail"]


static func all() -> Dictionary:
	var result := {}
	var core := _core()
	for i in IDS.size():
		var board := core[i]
		board.id = IDS[i]
		board.chapter = 0
		result[board.id] = board
	var loop := B.make([SOLID, WAVE], WAVE, 3)
	loop.merge({"id": "o-p3", "chapter": 0, "hold_incomplete": true})
	B.node(loop, "a", 435, 275, JUNCTION)
	for leg: Array in [["tl", 164, 225], ["bl", 164, 475], ["tr", 956, 225], ["br", 956, 475]]:
		B.node(loop, leg[0], leg[1], leg[2], TERMINAL, WAVE)
		var port: String = "a" if leg[0] == "tl" else leg[0] + "p"
		var left: bool = leg[1] < 560
		if port != "a":
			B.node(loop, port, leg[1] + (104 if left else -104), leg[2], PORT)
		loop.fixed.append([leg[0], port, WAVE] if left else [port, leg[0], WAVE])
	result[loop.id] = loop
	var rails := B.make([SOLID, WAVE], WAVE)
	rails.merge({"id": "o-p2", "chapter": 0})
	B.rail(rails, "t0", 195, CIRCLE)
	B.rail(rails, "b0", 505, CIRCLE)
	B.node(rails, "ml", 164, 350, TERMINAL, CIRCLE)
	B.node(rails, "m0", 420, 350, JUNCTION)
	B.node(rails, "m1", 700, 350, JUNCTION)
	B.node(rails, "mr", 956, 350, TERMINAL, CIRCLE)
	rails.fixed.append_array([["ml", "m0", CIRCLE], ["m0", "m1", CIRCLE], ["m1", "mr", CIRCLE]])
	result[rails.id] = rails
	return result


static func _leg(board: Dictionary, id: String, x: float, y: float, joint: String, kind: String) -> void:
	B.node(board, id, x, y, TERMINAL, kind)
	board.fixed.append([id, joint, kind])


static func _core() -> Array[Dictionary]:
	var electron := B.make([SOLID, WAVE], WAVE)
	B.node(electron, "j", 560, 241, JUNCTION)
	_leg(electron, "l", 164, 241, "j", CIRCLE)
	_leg(electron, "p", 560, 494, "j", WAVE)
	B.node(electron, "r", 956, 241, TERMINAL, CIRCLE)

	var middle := B.make([SOLID, WAVE], WAVE)
	B.node(middle, "left", 407, 353, JUNCTION)
	B.node(middle, "right", 713, 353, JUNCTION)
	_leg(middle, "tl", 164, 230, "left", CIRCLE)
	_leg(middle, "bl", 164, 480, "left", WAVE)
	_leg(middle, "tr", 956, 230, "right", CIRCLE)
	_leg(middle, "br", 956, 480, "right", WAVE)

	var boards: Array[Dictionary] = [electron, B.bridge(CIRCLE, CIRCLE), middle]
	var sideways := B.make([SOLID, WAVE], SOLID, 1)
	B.node(sideways, "left", 422, 355, JUNCTION)
	for end: Array in [["lt", "rtp", "rt", 227], ["lb", "rbp", "rb", 483]]:
		_leg(sideways, end[0], 164, end[3], "left", CIRCLE)
		B.node(sideways, end[1], 852, end[3], PORT)
		_leg(sideways, end[2], 956, end[3], end[1], CIRCLE)
	var placement := sideways.duplicate(true)
	placement.brush = WAVE
	B.node(placement, "wp", 560, 355, PORT)
	placement.fixed.append(["left", "wp", WAVE])
	boards.append(placement)
	boards.append(sideways)

	for with_rail: bool in [false, true]:
		var loop := B.make([SOLID, WAVE], WAVE if with_rail else SOLID)
		if with_rail:
			B.rail(loop, "upper", 167, CIRCLE)
		else:
			loop.hold_incomplete = true
		var top := 329 if with_rail else 227
		_socket(loop, "a", 411, 164, top, not with_rail)
		_socket(loop, "b", 709, 956, top)
		_socket(loop, "c", 709, 956, 493 if with_rail else 460)
		_socket(loop, "d", 411, 164, 493 if with_rail else 460)
		boards.append(loop)
	return boards




static func _socket(board: Dictionary, id: String, x: float, outer_x: float, y: float, stub := true) -> void:
	B.node(board, id, x, y, JUNCTION)
	if stub:
		_leg(board, id + "t", outer_x, y, id, WAVE)
