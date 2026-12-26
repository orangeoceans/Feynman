extends "res://src/game/diagram.gd"
## The graph uses the opening's rules. Only construction geometry changes in space.

const F := Board.WAVE
const S := Board.SOLID
const CLEARANCE := 12.0


func point(id: String) -> Vector3:
	return nodes[id].xyz


func preview_bend(_from: String, _target: Vector2, _to: String, _brush: String) -> float:
	return 0.0


func crosses(from: String, to: String, _target: Vector2, _rise: float) -> bool:
	if to.is_empty():
		return false
	var a := point(from)
	var b := point(to)
	# No skipping a point on a beam, including a collinear overlap at a shared end.
	for id in nodes:
		if id != from and id != to:
			var p := point(id)
			if p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b)) < CLEARANCE:
				return true
	for edge: Array in edges:
		if edge[0] in [from, to] or edge[1] in [from, to]:
			continue
		var pair := Geometry3D.get_closest_points_between_segments(a, b, point(edge[0]), point(edge[1]))
		if pair[0].distance_to(pair[1]) < CLEARANCE:
			return true
	return false


static func _point(data: Dictionary, id: String, xyz: Vector3, terminal := false) -> void:
	# A fixed elevation gives the replay scheduler a camera-independent page order.
	Board.node(data, id, xyz.x, -xyz.y + xyz.z * 0.43, Board.TERMINAL if terminal else Board.JUNCTION,
		Board.CIRCLE if terminal else "")
	data.nodes[id].xyz = xyz


static func _deck(data: Dictionary, prefix: String, height: float, corners: Array, gaps: Array) -> void:
	for i in corners.size():
		var id := prefix + str(i)
		_point(data, id, Vector3(corners[i].x, height, corners[i].y))
		if i not in gaps:
			data.fixed.append([id, prefix + str((i + 1) % corners.size()), S])


static func _rail(data: Dictionary, name: String, center: Vector3, axis: Vector3, gap: bool) -> void:
	for i in 4:
		_point(data, name + str(i), center + axis * [-288, -124, 124, 288][i], i in [0, 3])
		if i > 0 and (i != 2 or not gap):
			data.fixed.append([name + str(i - 1), name + str(i), S])


static func levels() -> Array[Dictionary]:
	var square := [Vector2(-208, -135), Vector2(208, -135), Vector2(208, 135), Vector2(-208, 135)]
	var hall := Board.make([F], F)
	_deck(hall, "a", 128, square, [])
	_deck(hall, "b", -128, square, [])
	hall.fixed.append(["a0", "b0", F])

	var beams := Board.make([S, F], F)
	_rail(beams, "a", Vector3(0, 98, -124), Vector3.RIGHT, false)
	_rail(beams, "b", Vector3(0, 98, 124), Vector3.RIGHT, true)
	_rail(beams, "c", Vector3(-124, -98, 0), Vector3.BACK, true)
	_rail(beams, "d", Vector3(124, -98, 0), Vector3.BACK, false)
	beams.fixed.append(["a2", "d1", F])

	var lantern := Board.make([S, F], S)
	var hex := []
	var rotated := []
	for i in 6:
		hex.append(Vector2.from_angle(PI * i / 3.0) * 224)
		rotated.append(Vector2.from_angle(PI * (i + 0.5) / 3.0) * 224)
	_deck(lantern, "a", 120, hex, [1, 3, 5])
	_deck(lantern, "b", -120, rotated, [0, 2, 4])
	lantern.fixed.append_array([["a0", "b0", F], ["a3", "b3", F]])

	var tower := Board.make([S, F], F)
	var octagon := []
	for i in 8:
		octagon.append(Vector2.from_angle(PI * (i - 3) / 4.0) * 174)
	_deck(tower, "a", 174, square.map(func(v): return v * 0.76), [1, 3])
	_deck(tower, "b", 0, octagon, [2, 6])
	_deck(tower, "c", -174, square, [0, 2])
	tower.fixed.append_array([["a0", "b0", F], ["b5", "c2", F]])
	var boards: Array[Dictionary] = [hall, beams, lantern, tower]
	for i in boards.size():
		boards[i].title = ["Pavilion", "Crossbeams", "Lantern", "Tower"][i]
		boards[i].orbit = [Vector2(-0.56, -0.46), Vector2(-0.48, -0.29),
			Vector2(-0.405, -0.50), Vector2(-0.735, -0.37)][i]
	return boards
