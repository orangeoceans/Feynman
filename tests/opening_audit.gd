extends RefCounted
## Enumerate undirected completions by filling the remaining particle slots.

const B := preload("res://src/game/boards.gd")
const Rules := preload("res://src/game/rules.gd")


static func inspect(board: Dictionary) -> Dictionary:
	var remaining := {}
	var used := {}
	for id: String in board.nodes:
		var node: Dictionary = board.nodes[id]
		match node.role:
			B.JUNCTION: remaining[id] = Vector2i(2, 1)
			B.TERMINAL: remaining[id] = Vector2i(0, 1) if node.kind == B.WAVE else Vector2i(1, 0)
			B.PORT:
				var kind := ""
				for edge: Array in board.fixed:
					if id == edge[0] or id == edge[1]:
						kind = edge[2]
						break
				assert(not kind.is_empty(), "The shipped opening only uses ports with a fixed line.")
				remaining[id] = Vector2i(0, 2) if kind == B.WAVE else Vector2i(2, 0)
	for edge: Array in board.fixed:
		var slot := int(edge[2] == B.WAVE)
		remaining[edge[0]][slot] -= 1
		remaining[edge[1]][slot] -= 1
		used[_key(edge[0], edge[1], slot)] = true
	var result := {"valid": 0, "disconnected": 0, "fermion_pieces": {}, "drawn": {}}
	_fill(board, remaining, used, board.fixed.duplicate(), result)
	return result


static func _fill(board: Dictionary, remaining: Dictionary, used: Dictionary, edges: Array,
		result: Dictionary, minimum := 0) -> void:
	for id: String in remaining:
		for slot: int in 2:
			if remaining[id][slot] == 0:
				continue
			remaining[id][slot] -= 1
			var ids := remaining.keys()
			for i in range(minimum, ids.size()):
				var other: String = ids[i]
				var key := _key(id, other, slot)
				if id == other or remaining[other][slot] == 0 or used.has(key):
					continue
				used[key] = true
				remaining[other][slot] -= 1
				edges.append([id, other, B.SOLID if slot == 0 else B.WAVE])
				_fill(board, remaining, used, edges, result, i + 1 if remaining[id][slot] > 0 else 0)
				edges.pop_back()
				remaining[other][slot] += 1
				used.erase(key)
			remaining[id][slot] += 1
			return

	var report := Rules.inspect(board.nodes, edges, true)
	if report.valid:
		result.valid += 1
		result.drawn[edges.size() - board.fixed.size()] = true
		result.fermion_pieces[_fermion_pieces(edges)] = true
	else:
		assert(not report.connected and report.mismatches.is_empty(),
			"An enumerated typed completion must pass all local rules.")
		result.disconnected += 1


static func _key(a: String, b: String, slot: int) -> Array:
	return [a, b, slot] if a < b else [b, a, slot]


static func _fermion_pieces(edges: Array) -> int:
	var links := {}
	for i in edges.size():
		var edge: Array = edges[i]
		if edge[2] == B.WAVE:
			continue
		for id: String in [edge[0], edge[1]]:
			if not links.has(id):
				links[id] = []
			links[id].append(i)
	return Rules.components(links, edges).size()
