extends RefCounted
## Each interaction lists the legs it can accept. The same edge kind must
## satisfy the local constraints at both ends, independent of coordinates.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Opening := preload("res://src/game/rules.gd")


static func inspect(board: Dictionary, nodes: Dictionary, edges: Array, diagnose := false) -> Dictionary:
	var directed: bool = board.directed
	var links := {}
	for id in nodes:
		links[id] = []
	var domains: Array = []
	var valid := not nodes.is_empty()
	for i in edges.size():
		var edge: Array = edges[i]
		domains.append(P.choices(edge[2], board.species))
		if edge[0] == edge[1] or not nodes.has(edge[0]) or not nodes.has(edge[1]):
			valid = false
			continue
		links[edge[0]].append(i)
		links[edge[1]].append(i)

	var interactions := P.signatures(board)
	var constraints: Array = []
	var mismatches: Array[String] = []
	var incomplete: Array[String] = []
	var flexible_ready := {}
	for id: String in nodes:
		var node: Dictionary = nodes[id]
		var incident: Array = links[id]
		var candidates: Array = []
		var can_complete := false
		for pattern: Array in _patterns(node, board, interactions):
			if pattern.size() < incident.size():
				continue
			var rows := _rows(id, pattern, incident, edges, domains, directed)
			if not rows.is_empty():
				can_complete = true
				if pattern.size() == incident.size():
					for row in rows:
						if not candidates.has(row):
							candidates.append(row)
		if candidates.is_empty():
			if can_complete:
				incomplete.append(id)
			else:
				mismatches.append(id)
			valid = false
		else:
			constraints.append([incident, candidates, id])
			if node.get("flexible_capacity", false):
				flexible_ready[id] = true
	var pieces := Opening.components(links, edges)
	var connected := pieces.size() == 1
	var initial := domains.duplicate() if diagnose else []
	var consistent := _narrow(constraints, domains)
	var conflict := {}
	if valid and connected and not (consistent and _find_assignment(constraints, domains)):
		valid = false
		if diagnose:
			conflict = _conflict_region(constraints, initial)
	valid = valid and connected
	return {"links": links, "mismatches": mismatches, "incomplete": incomplete,
		"components": pieces, "connected": connected, "valid": valid,
		"domains": domains if consistent else [], "flexible_ready": flexible_ready, "conflict": conflict}


static func _conflict_region(constraints: Array, initial: Array) -> Dictionary:
	# On Check only, discard constraints that aren't needed to reproduce the contradiction.
	# This keeps the hint local even when several unrelated pieces are already correct.
	var core := constraints.duplicate()
	for i in range(core.size() - 1, -1, -1):
		var trial := core.duplicate()
		trial.remove_at(i)
		var domains := initial.duplicate()
		if not (_narrow(trial, domains) and _find_assignment(trial, domains)):
			core = trial
	var use_count := {}
	var sites: Array[String] = []
	for entry: Array in core:
		sites.append(entry[2])
		for edge: int in entry[0]:
			use_count[edge] = use_count.get(edge, 0) + 1
	if sites.is_empty():
		return {}
	var shared: Array = use_count.keys().filter(func(edge: int) -> bool:
		return use_count[edge] > 1 and initial[edge].size() > 1)
	var color_only := not shared.is_empty() and shared.all(func(edge: int) -> bool:
		return core.all(func(entry: Array) -> bool:
			var slot: int = entry[0].find(edge)
			return slot < 0 or entry[1].all(func(row: Array) -> bool: return row[slot] in P.COLORED_QUARKS)))
	return {"sites": sites, "edges": shared, "color_only": color_only}


static func _patterns(node: Dictionary, board: Dictionary, interactions: Array) -> Array:
	var directed: bool = board.directed
	if node.role == B.JUNCTION:
		return interactions.filter(func(legs: Array) -> bool:
			return legs.size() == node.get("capacity", 3) or (node.get("flexible_capacity", false) and legs.size() == 3))
	if node.role == B.TERMINAL:
		var kinds: Array = P.COLORED_QUARKS if board.get("color", false) and node.kind == P.QUARK else [node.kind]
		var patterns: Array = []
		for kind: String in kinds:
			if node.has("outgoing"):
				patterns.append([P.leg(kind, node.outgoing, directed)])
			else:
				patterns.append([P.leg(kind, false, directed)])
				patterns.append([P.leg(kind, true, directed)])
		return patterns
	var pairs: Array = []
	for kind: String in board.species + board.forces:
		pairs.append(P.pair(kind, directed))
	if board.get("color", false):
		for kind: String in P.COLOR_CURLS:
			pairs.append(P.pair(kind, directed))
	return pairs


static func _rows(id: String, pattern: Array, incident: Array, edges: Array, domains: Array,
		directed: bool, prefix := []) -> Array:
	if prefix.size() == incident.size():
		return [prefix]
	var i: int = incident[prefix.size()]
	var rows: Array = []
	for kind: String in domains[i]:
		var token := P.leg(kind, edges[i][0] == id, directed)
		var slot := pattern.find(token)
		if slot >= 0:
			var remaining := pattern.duplicate()
			remaining.remove_at(slot)
			rows.append_array(_rows(id, remaining, incident, edges, domains, directed, prefix + [kind]))
	return rows


static func _narrow(constraints: Array, domains: Array) -> bool:
	var changed := true
	while changed:
		changed = false
		for constraint in constraints:
			var indices: Array = constraint[0]
			var possible: Array = constraint[1].filter(func(row: Array) -> bool:
				for i in indices.size():
					if row[i] not in domains[indices[i]]:
						return false
				return true)
			if possible.is_empty():
				return false
			for i in indices.size():
				var j: int = indices[i]
				var reduced: Array = domains[j].filter(func(kind: String) -> bool:
					return possible.any(func(row: Array) -> bool: return row[i] == kind))
				changed = changed or reduced.size() < domains[j].size()
				domains[j] = reduced
	return true


static func _find_assignment(constraints: Array, domains: Array) -> bool:
	for i in domains.size():
		if domains[i].size() > 1:
			for kind: String in domains[i]:
				var trial := domains.duplicate()
				trial[i] = [kind]
				if _narrow(constraints, trial) and _find_assignment(constraints, trial):
					return true
			return false
	return true
