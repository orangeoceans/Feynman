extends RefCounted
## Opening rules. Coordinates, edit history and drawing tools are not part of validation.

const Board := preload("res://src/game/boards.gd")
const MAX_DEGREE := {Board.TERMINAL: 1, Board.PORT: 2, Board.JUNCTION: 3}


static func inspect(nodes: Dictionary, edges: Array, parallel := false) -> Dictionary:
	var links := {}
	var order := {}
	for id in nodes:
		order[id] = links.size()
		links[id] = []
	var pairs := {}
	var well_formed := true
	for i in edges.size():
		var edge: Array = edges[i]
		var a: String = edge[0]
		var b: String = edge[1]
		var kind: String = edge[2]
		if a == b or not links.has(a) or not links.has(b) or kind not in [
			Board.WAVE, Board.SOLID, Board.CIRCLE, Board.TRIANGLE,
		]:
			well_formed = false
			continue
		var pair := [mini(order[a], order[b]), maxi(order[a], order[b])]
		if not parallel and pairs.has(pair):
			well_formed = false
		pairs[pair] = true
		links[a].append(i)
		links[b].append(i)

	var styles := edges.map(func(edge: Array) -> String: return edge[2])
	var conflicts := _resolve_solids(nodes, links, edges, styles)
	var valid := well_formed and conflicts.is_empty() and not nodes.is_empty()
	var mismatches: Array[String] = []
	var incomplete: Array[String] = []
	for id in nodes:
		var incident: Array = links[id]
		var ends := incident.map(func(i: int) -> String: return styles[i])
		if nodes[id].role == Board.JUNCTION:
			var waves := ends.count(Board.WAVE)
			var solids := ends.size() - waves
			var mixed := solids >= 2 and incident.any(func(i: int) -> bool: return conflicts.has(i))
			# Open slots can still be filled, so only flag what can't fit.
			if waves > 1 or solids > 2 or mixed:
				mismatches.append(id)
		elif not ends.is_empty() and (ends.size() > MAX_DEGREE[nodes[id].role]
				or (nodes[id].role == Board.PORT and ends.size() == 2 and ends[0] != ends[1])
				or (nodes[id].role == Board.TERMINAL and ends[0] != nodes[id].kind
					and (ends[0] == Board.WAVE or nodes[id].kind == Board.WAVE))):
			mismatches.append(id)
		if not _matches(nodes[id], ends):
			valid = false
			if id not in mismatches and ends.size() < MAX_DEGREE[nodes[id].role]:
				incomplete.append(id)
	var pieces := components(links, edges)
	return {"links": links, "mismatches": mismatches, "incomplete": incomplete,
		"components": pieces, "connected": pieces.size() == 1, "valid": valid and pieces.size() == 1}


# A continuous solid strand inherits the family of its labeled ends. A closed
# internal loop has no labeled end and needs no family.
static func _resolve_solids(nodes: Dictionary, links: Dictionary, edges: Array, styles: Array) -> Dictionary:
	var seen := {}
	var conflicts := {}
	for i in edges.size():
		if styles[i] == Board.WAVE or seen.has(i):
			continue
		var pending := [i]
		seen[i] = true
		var family := Board.SOLID
		var mixed := false
		var j := 0
		while j < pending.size():
			var index: int = pending[j]
			var edge: Array = edges[index]
			var kinds := [edge[2]]
			for id in [edge[0], edge[1]]:
				if nodes.has(id) and nodes[id].role == Board.TERMINAL:
					kinds.append(nodes[id].kind)
				for neighbor in links.get(id, []):
					if not seen.has(neighbor) and styles[neighbor] != Board.WAVE:
						seen[neighbor] = true
						pending.append(neighbor)
			for kind: String in kinds:
				if kind in [Board.CIRCLE, Board.TRIANGLE]:
					mixed = mixed or (family != Board.SOLID and kind != family)
					family = kind
			j += 1
		for index in pending:
			if mixed:
				conflicts[index] = true
			else:
				styles[index] = family
	return conflicts


static func _matches(node: Dictionary, ends: Array) -> bool:
	match node.role:
		Board.TERMINAL:
			return ends == [node.kind]
		Board.PORT:
			return ends.size() == 2 and ends[0] == ends[1]
		Board.JUNCTION:
			if ends.size() != 3 or ends.count(Board.WAVE) != 1:
				return false
			ends.erase(Board.WAVE)
			return ends[0] == ends[1]
	return false


static func components(links: Dictionary, edges: Array, hadrons := []) -> Array:
	# Valence legs share an external state. A spectator can travel all the way
	# through without a vertex. Keep these associations out of the actual ink.
	var partners := {}
	for group: Dictionary in hadrons:
		for id: String in group.legs:
			partners[id] = group.legs
	var pieces: Array = []
	var seen := {}
	for start: String in links:
		if seen.has(start):
			continue
		var piece: Array[String] = [start]
		seen[start] = true
		var i := 0
		while i < piece.size():
			var id := piece[i]
			for peer: String in partners.get(id, []):
				if not seen.has(peer):
					seen[peer] = true
					piece.append(peer)
			for link: int in links[id]:
				var edge: Array = edges[link]
				var other: String = edge[1] if edge[0] == id else edge[0]
				if not seen.has(other):
					seen[other] = true
					piece.append(other)
			i += 1
		pieces.append(piece)
	return pieces
