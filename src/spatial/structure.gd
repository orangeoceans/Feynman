extends "res://src/game/diagram.gd"
## The graph uses the opening's rules. Only construction geometry changes in space.

const Chapters := preload("res://src/game/chapters.gd")
const Pack := preload("res://src/game/level_pack.gd")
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


static func levels() -> Array[Dictionary]:
	var boards: Array[Dictionary] = []
	var data := Chapters.Content.read("levels/" + Chapters.catalog.spatial.id)
	for board: Dictionary in data.levels:
		var problem := Pack.validate(board, true)
		if not problem.is_empty() or not Pack.coordinates(board.get("orbit"), 2):
			push_error("Invalid spatial puzzle %s: %s" % [board.title, problem])
			return []
		board.orbit = Vector2(board.orbit[0], board.orbit[1])
		board.free_junctions = int(board.free_junctions)
		for node: Dictionary in board.nodes.values():
			var xyz := Vector3(node.at[0], node.at[1], node.at[2])
			node.xyz = xyz
			# Give replay a fixed elevation independent of the player's camera.
			node.at = Vector2(xyz.x, -xyz.y + xyz.z * 0.43)
		boards.append(board)
	return boards
