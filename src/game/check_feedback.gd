extends RefCounted
## A snapshot of a failed check. Keep each warning until its own connections change.

const Diagram := preload("res://src/game/diagram.gd")
const Hadrons := Diagram.ChapterRules.Hadrons

var stops := {}
var arrows := {}
var _connections := {}
var _options := {}


func inspect(draft: Diagram, conflict := {}) -> void:
	stops.clear()
	arrows.clear()
	_connections.clear()
	var analysis := draft.analysis
	for id: String in analysis.incomplete + analysis.mismatches + conflict.get("sites", []):
		stops[id] = true
		_connections[id] = _incident(draft, id)
	if not draft.board.has("species"):
		return
	# Solve only the directions, with every particle type and fixed stroke held still.
	# A proposed reversal must also work at the far end of the same stroke.
	var issues: Array = analysis.mismatches.duplicate()
	for i in analysis.get("bundles", []).size():
		if analysis.bundles[i].fault == Hadrons.Fault.FLOW:
			var group: Dictionary = draft.board.hadrons[i]
			issues.append(group.legs[0])
	# Resolve forced choices before ambiguous ones (e.g. a four-gluon vertex).
	for id: String in issues:
		_options[id] = draft.direction_options(id, _flow_group(draft, id))
	issues.sort_custom(func(a, b): return _options[a].rows.size() > _options[b].rows.size())
	var limit := draft.strokes.size() + 1
	var flips := _repair(draft, issues.duplicate(), [], limit)
	# Incompatible ends in one region shouldn't suppress independent hints elsewhere.
	if flips.is_empty():
		for id: String in issues:
			var repair := _repair(draft, [id], flips, limit)
			if not repair.is_empty():
				flips = repair
	for index: int in flips:
		var edge: Array = draft.edges[index]
		var ends := edge.slice(0, 2)
		var owners := ends.filter(func(id): return not _options[id].rows.is_empty() and [] not in _options[id].rows)
		# A whole chain may need reversing, including a middle leg between valid sites.
		if owners.is_empty():
			owners = ends
		for id: String in owners:
			if not arrows.has(id):
				_connections[id] = _incident(draft, id)
				arrows[id] = []
			arrows[id].append(edge)
	_options.clear()


func edited(draft: Diagram) -> void:
	for id: String in _connections.keys():
		if draft.analysis.valid or not draft.nodes.has(id) or _connections[id] != _incident(draft, id):
			stops.erase(id)
			arrows.erase(id)
			_connections.erase(id)


static func _incident(draft: Diagram, id: String) -> Array:
	return draft.analysis.links[id].map(func(i): return draft.edges[i])


static func _flow_group(draft: Diagram, id: String) -> Variant:
	for i in draft.analysis.get("bundles", []).size():
		var group: Dictionary = draft.board.hadrons[i]
		if id in group.legs and draft.analysis.bundles[i].full:
			return group
	return null


# Only branch at a vertex whose current directions don't fit. Every step adds a
# flip, so even a closed loop terminates. Prefer the shortest consistent repair.
func _repair(draft: Diagram, pending: Array, flips: Array, limit: int) -> Array:
	while not pending.is_empty():
		var id: String = pending.pop_back()
		if not _options.has(id):
			_options[id] = draft.direction_options(id, _flow_group(draft, id))
		var choices: Dictionary = _options[id]
		if choices.rows.is_empty():
			continue # A type error is independent of the arrow hints.
		var current: Array = choices.links.filter(func(i): return i in flips)
		if current in choices.rows:
			continue
		var best := []
		for row: Array in choices.rows:
			if not current.all(func(i): return i in row):
				continue
			var next := flips.duplicate()
			var check := pending.duplicate()
			for i: int in row:
				if i not in flips:
					next.append(i)
					check.append_array(draft.edges[i].slice(0, 2))
			if next.size() >= limit:
				continue
			var result := _repair(draft, check, next, limit)
			if not result.is_empty():
				best = result
				limit = best.size()
		return best
	return flips
