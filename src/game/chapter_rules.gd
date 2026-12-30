extends RefCounted
## Each interaction lists the legs it can accept. The same edge kind must
## satisfy the local constraints at both ends, independent of coordinates.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Opening := preload("res://src/game/rules.gd")
const Hadrons := preload("res://src/game/hadrons.gd")
const REVERSED := "~"


# A board's interactions are immutable throughout a drawing, including undo/redo.
static func compile_patterns(board: Dictionary) -> Dictionary:
	var all := P.signatures(board)
	var groups := {0: all, 3: [], 4: [], "available": {}}
	for tool: String in board.tools:
		for kind: String in P.choices(tool, board.species):
			for leg: String in P.pair(kind, board.directed, board.get("w_charge", false)):
				groups.available[leg] = true
	for legs: Array in all:
		groups[legs.size()].append(legs)
	return groups


static func choices(board: Dictionary, kind: String) -> Array:
	var options := P.choices(kind, board.species)
	if board.directed and P.neutrino(kind):
		# A neutrino stroke stores geometry. Its fermion flow is shared by both ends.
		options += options.map(func(k: String) -> String: return k + REVERSED)
	return options


static func inspect(board: Dictionary, nodes: Dictionary, edges: Array, groups: Dictionary, diagnose := false) -> Dictionary:
	var directed: bool = board.directed
	var w_charge: bool = board.get("w_charge", false)
	var links := {}
	for id in nodes:
		links[id] = []
	var domains: Array = []
	var valid := not nodes.is_empty()
	for i in edges.size():
		var edge: Array = edges[i]
		domains.append(choices(board, edge[2]))
		if edge[0] == edge[1] or not nodes.has(edge[0]) or not nodes.has(edge[1]):
			valid = false
			continue
		links[edge[0]].append(i)
		links[edge[1]].append(i)

	var constraints: Array = []
	var mismatches: Array[String] = []
	var incomplete: Array[String] = []
	var flexible_ready := {}
	for id: String in nodes:
		var node: Dictionary = nodes[id]
		var incident: Array = links[id]
		var candidates: Array = []
		var can_complete := false
		var required := ""
		if not incident.is_empty() and domains[incident[0]].size() == 1:
			var first: int = incident[0]
			required = P.leg(domains[first][0], edges[first][0] == id, directed, w_charge)
		for pattern: Array in _patterns(node, board, groups):
			if pattern.size() < incident.size() or (not required.is_empty() and required not in pattern):
				continue
			var rows := _rows(id, pattern, incident, edges, domains, directed, w_charge)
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
	var pieces := Opening.components(links, edges, board.get("hadrons", []))
	var connected := pieces.size() == 1
	var initial := domains.duplicate()
	var consistent := _narrow(constraints, domains)
	var reversed_neutrinos := {}
	var conflict := {}
	if valid and connected:
		var assignment := _find_assignment(constraints, domains) if consistent else []
		if assignment.is_empty():
			valid = false
			if diagnose:
				conflict = _conflict_region(constraints, initial)
		else:
			for i in assignment.size():
				if assignment[i][0].ends_with(REVERSED):
					reversed_neutrinos[i] = true
	valid = valid and connected
	var bundles := []
	for group: Dictionary in board.get("hadrons", []):
		var state := Hadrons.inspect(group, links, edges)
		bundles.append(state)
		valid = valid and state.full and state.fault == Hadrons.Fault.NONE
	return {"bundles": bundles, "links": links, "mismatches": mismatches, "incomplete": incomplete,
		"components": pieces, "connected": connected, "valid": valid,
		"flow_domains": domains if consistent else initial,
		"domains": _particle_domains(domains) if consistent else [], "flexible_ready": flexible_ready,
		"conflict": conflict, "reversed_neutrinos": reversed_neutrinos}


static func _particle_domains(domains: Array) -> Array:
	return domains.map(func(options: Array) -> Array:
		var kinds: Array = []
		for option: String in options:
			var kind := option.trim_suffix(REVERSED)
			if kind not in kinds:
				kinds.append(kind)
		return kinds)


static func _conflict_region(constraints: Array, initial: Array) -> Dictionary:
	# On Check only, discard constraints that aren't needed to reproduce the contradiction.
	# This keeps the hint local even when several unrelated pieces are already correct.
	var core := constraints.duplicate()
	for i in range(core.size() - 1, -1, -1):
		var trial := core.duplicate()
		trial.remove_at(i)
		var domains := initial.duplicate()
		if not _narrow(trial, domains) or _find_assignment(trial, domains).is_empty():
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


static func _patterns(node: Dictionary, board: Dictionary, groups: Dictionary) -> Array:
	var directed: bool = board.directed
	var w_charge: bool = board.get("w_charge", false)
	if node.role == B.JUNCTION:
		var capacity: int = node.get("capacity", 3)
		return groups[0] if capacity == 4 and node.get("flexible_capacity", false) else groups[capacity]
	if node.role == B.TERMINAL:
		var kinds: Array = [node.kind]
		if board.get("color", false):
			if node.kind == P.QUARK:
				kinds = P.COLORED_QUARKS
				if board.has("hadrons"):
					kinds = board.species.filter(func(k): return k in P.FLAVORED_COLORS)
			elif node.kind == P.CURL:
				kinds = P.COLOR_CURLS
				if P.CURL in board.forces:
					kinds = kinds + [P.CURL]
		var patterns: Array = []
		for kind: String in kinds:
			if node.has("outgoing"):
				patterns.append([P.leg(kind, node.outgoing, directed, w_charge)])
			else:
				patterns.append([P.leg(kind, false, directed, w_charge)])
				patterns.append([P.leg(kind, true, directed, w_charge)])
		return patterns
	var pairs: Array = []
	for kind: String in board.species + board.forces:
		pairs.append(P.pair(kind, directed, w_charge))
	if board.get("color", false):
		for kind: String in P.COLOR_CURLS:
			pairs.append(P.pair(kind, directed))
	return pairs


# Reuse the validator's matching, including direction and color flow. Only keep
# interactions whose remaining legs can all be drawn with this palette.
static func open_legs(id: String, node: Dictionary, board: Dictionary, groups: Dictionary,
		incident: Array, edges: Array, domains: Array) -> Array:
	var result := []
	for pattern: Array in _patterns(node, board, groups):
		if pattern.size() <= incident.size():
			continue
		for legs: Array in _rows(id, pattern, incident, edges, domains, board.directed,
				board.get("w_charge", false), [], true):
			if legs.all(func(leg): return groups.available.has(leg)):
				result.append(legs)
	return result


static func _rows(id: String, pattern: Array, incident: Array, edges: Array, domains: Array,
		directed: bool, w_charge: bool, prefix := [], missing := false) -> Array:
	if prefix.size() == incident.size():
		return [pattern if missing else prefix]
	var i: int = incident[prefix.size()]
	var rows: Array = []
	for option: String in domains[i]:
		var outgoing: bool = (edges[i][0] == id) != option.ends_with(REVERSED)
		var token := P.leg(option.trim_suffix(REVERSED), outgoing, directed, w_charge)
		var slot := pattern.find(token)
		if slot >= 0:
			var remaining := pattern.duplicate()
			remaining.remove_at(slot)
			rows.append_array(_rows(id, remaining, incident, edges, domains, directed, w_charge, prefix + [option], missing))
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


static func _find_assignment(constraints: Array, domains: Array) -> Array:
	for i in domains.size():
		if domains[i].size() > 1:
			for option: String in domains[i]:
				var trial := domains.duplicate()
				trial[i] = [option]
				if _narrow(constraints, trial):
					var assignment := _find_assignment(constraints, trial)
					if not assignment.is_empty():
						return assignment
			return []
	return domains
