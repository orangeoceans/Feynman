extends RefCounted
## A draft retains its fixed board and records reversible edits to player ink.

const Board := preload("res://src/game/boards.gd")
const Rules := preload("res://src/game/rules.gd")
const Slots := preload("res://src/game/connection_slots.gd")
const ChapterRules := preload("res://src/game/chapter_rules.gd")
const P := preload("res://src/game/particles.gd")
const Notation := preload("res://src/game/notation.gd")
const Stroke := preload("res://src/game/stroke.gd")
const Path := preload("res://src/game/stroke_path.gd")

enum Block { NONE, CONNECTION, CROSSING, ON_INK }

class Proposal:
	var from: String
	var to: String
	var target: Vector2
	var kind: String
	var bend := 0.0
	var block := Block.NONE

	func overlaps() -> bool:
		return block == Block.CROSSING or block == Block.ON_INK

const POINT_CLEARANCE := 2.5
const INK_CLEARANCE := 17.0
var revision := 0
var ink_plans := {}
var _pending: Proposal
var _patterns: Dictionary
var _slots := {}
var board: Dictionary
var nodes: Dictionary
var strokes: Array = []
var edges: Array
var analysis: Dictionary
var centerlines: Array[PackedVector2Array]
var _history: Array = []
var _future: Array = []


func _init(data: Dictionary) -> void:
	board = data
	if board.has("species"):
		_patterns = ChapterRules.compile_patterns(board)
	nodes = board.nodes.duplicate(true)
	_refresh()


func _refresh() -> void:
	revision += 1
	ink_plans.clear()
	_slots.clear()
	_pending = null
	edges = board.fixed + strokes
	analysis = (ChapterRules.inspect(board, nodes, edges, _patterns) if board.has("species")
		else Rules.inspect(nodes, edges, board.get("parallel_lines", false)))
	centerlines.clear()
	for edge: Array in edges:
		centerlines.append(Path.for_edge(nodes, edge))


func stroke_kind(index: int, reveal := false) -> String:
	var kind: String = edges[index][2]
	var domains: Array = analysis.get("domains", [])
	if kind in [Board.SOLID, P.DASH] and not domains.is_empty():
		var choices: Array = domains[index]
		if choices.size() == 1:
			var specific: String = choices[0]
			if Notation.strand_count(specific, board) > 1 or (reveal and (
					not P.quark_color(specific).is_empty() or P.quark_flavor(specific) in P.UP_TYPE_QUARKS)):
				return specific
	return kind


func bundle_joins(index: int, reveal := false) -> PackedVector2Array:
	var kind := stroke_kind(index, reveal)
	if Notation.strand_count(kind, board) == 1:
		return PackedVector2Array()
	var normals := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	var path := centerlines[index]
	for end in 2:
		var port: String = edges[index][end]
		var links: Array = analysis.links[port]
		if nodes[port].role != Board.PORT or links.size() != 2:
			continue
		var other: int = links[1] if links[0] == index else links[0]
		if stroke_kind(other, reveal) != kind:
			continue
		var other_path := centerlines[other]
		var at: Vector2 = nodes[port].at
		var here := at.direction_to(path[1] if end == 0 else path[-2])
		var there := at.direction_to(other_path[1] if edges[other][0] == port else other_path[-2])
		var normal := (here - there).normalized().orthogonal()
		normals[end] = normal if end == 0 else -normal
	return normals


func terminal_kind(id: String, reveal := false) -> String:
	var links: Array = analysis.links[id]
	if links.is_empty():
		return ""
	var kind := stroke_kind(links[0], reveal)
	if kind == P.DASH:
		return P.NU_E
	if kind == Board.SOLID:
		var choices := P.choices(kind, board.get("species", []))
		if not choices.is_empty() and choices.all(P.quark):
			return P.QUARK
	return kind


func can_attach(id: String) -> bool:
	return nodes.has(id) and analysis.links[id].size() < nodes[id].get(
		"capacity", Rules.MAX_DEGREE[nodes[id].role])


# A valid three-way vertex can still accept an optional fourth leg.
func remaining(id: String) -> int:
	if analysis.get("flexible_ready", {}).has(id):
		return 0
	var capacity: int = nodes[id].get("capacity", Rules.MAX_DEGREE[nodes[id].role])
	return maxi(0, capacity - analysis.links[id].size())


# Only an edit changes which particles fit. Pulsing and hovering reuse these results.
func slots(id: String, step := -1) -> Array:
	if not _slots.has(id):
		var count := remaining(id)
		var node: Dictionary = nodes[id]
		var links: Array = analysis.links[id]
		if count == 0 or node.role == Board.TERMINAL:
			_slots[id] = Slots.new(Slots.plain(count))
		elif node.role == Board.PORT:
			_slots[id] = Slots.new([Slots.symbol(stroke_kind(links[0]))] if links.size() == 1 else Slots.plain(count))
		elif board.has("species"):
			_slots[id] = Slots.combine(count, ChapterRules.open_legs(id, node, board, _patterns,
				links, edges, analysis.domains))
		else:
			_slots[id] = Slots.opening(board, links, edges, count, id in analysis.mismatches)
	return _slots[id].at(step)


func preview_slots(brush: String, step := -1) -> Array:
	var key := "@preview:" + brush
	if not _slots.has(key):
		var edge := Stroke.gesture("source", "tip", brush)
		if board.has("species"):
			var four: bool = board.get("free_four_way", false)
			var tip := {"role": Board.JUNCTION, "capacity": 4 if four else 3, "flexible_capacity": four}
			_slots[key] = Slots.combine(tip.capacity - 1, ChapterRules.open_legs("tip", tip, board,
				_patterns, [0], [edge], [P.choices(brush, board.species)]))
		else:
			_slots[key] = Slots.opening(board, [0], [edge], 2)
	return _slots[key].at(step)


func can_place() -> bool:
	return nodes.size() - board.nodes.size() < board.free_junctions


# A forbidden second connection previews the path it would cover. Authored
# parallel arcs between the same two points remain distinct.
func _duplicate(from: String, to: String, brush: String) -> int:
	for i: int in analysis.links[from]:
		var edge: Array = edges[i]
		if to not in [edge[0], edge[1]]:
			continue
		if not board.get("parallel_lines", false):
			return i
		if P.matter(edge[2]) == P.matter(brush):
			var rise := Path.authored(board, from, to, brush)
			if is_zero_approx(rise) or is_equal_approx(rise, _bend_from(edge, from)):
				return i
	return -1


func _bend_from(edge: Array, from: String) -> float:
	return Path.bend(edge) if edge[0] == from else -Path.bend(edge)


func preview_bend(from: String, target: Vector2, to: String, brush: String) -> float:
	var authored := Path.authored(board, from, to, brush)
	return authored if not is_zero_approx(authored) else Path.route(
		nodes[from].at, target, centerlines, Board.FIELD.grow(-14.0))


func crosses(from: String, to: String, target: Vector2, rise: float) -> bool:
	var start: Vector2 = nodes[from].at
	var path := Path.centerline(start, target, rise)
	for id in nodes:
		if id != from and id != to and Path.distance_squared(nodes[id].at, path) < POINT_CLEARANCE ** 2:
			return true
	for i in centerlines.size():
		var edge: Array = edges[i]
		var shared := PackedVector2Array()
		if from == edge[0] or from == edge[1]:
			shared.append(start)
		if to == edge[0] or to == edge[1]:
			shared.append(target)
		if Path.crosses(path, centerlines[i], shared):
			return true
	return false


func over_ink(at: Vector2) -> bool:
	for path: PackedVector2Array in centerlines:
		if Path.distance_squared(at, path) < INK_CLEARANCE ** 2:
			return true
	return false


func editable_stroke_at(at: Vector2, radius: float, boson_phase := 0.0) -> int:
	var best := -1
	var distance := radius * radius
	var fixed_count: int = board.fixed.size()
	for i in range(strokes.size() - 1, -1, -1):
		var edge: Array = strokes[i]
		var path := Notation.trace_path(nodes[edge[0]].at, nodes[edge[1]].at,
			stroke_kind(fixed_count + i), board, Path.bend(edge), boson_phase, bundle_joins(fixed_count + i))
		var d := Path.distance_squared(at, path)
		if d < distance:
			distance = d
			best = i
	return best


func nearest(at: Vector2, radius: float) -> String:
	var best := ""
	var distance := radius * radius
	for id in nodes:
		var d: float = at.distance_squared_to(nodes[id].at)
		if d < distance:
			best = id
			distance = d
	return best


# Reuse the exact preview for placement. Every graph mutation invalidates it.
func propose(from: String, to: String, brush: String, at := Vector2.ZERO) -> Proposal:
	var target: Vector2 = nodes[to].at if nodes.has(to) else at
	if _pending != null and _pending.from == from and _pending.to == to \
			and _pending.kind == brush and _pending.target == target:
		return _pending
	var move := Proposal.new()
	move.from = from
	move.to = to
	move.target = target
	move.kind = brush
	_pending = move
	if not can_attach(from) or not _accepts_brush(from, to, brush):
		move.block = Block.CONNECTION
		return move
	if not to.is_empty() and from != to:
		var duplicate := _duplicate(from, to, brush)
		if duplicate >= 0:
			move.bend = _bend_from(edges[duplicate], from)
			move.block = Block.CROSSING
			return move
	move.bend = preview_bend(from, target, to, brush)
	if crosses(from, to, target, move.bend):
		move.block = Block.CROSSING
	elif to.is_empty():
		if target.distance_to(nodes[from].at) > INK_CLEARANCE and over_ink(target):
			move.block = Block.ON_INK
		elif not can_place():
			move.block = Block.CONNECTION
	elif from == to or not can_attach(to):
		move.block = Block.CONNECTION
	return move


# Fixtures and level packs supply stored orientation. UI gestures follow visible arrows.
func add(from: String, to: String, brush: String, at := Vector2.ZERO, reverse_flow := false) -> bool:
	return commit(propose(from, to, brush, at), reverse_flow)


func commit(move: Proposal, reverse_flow: bool) -> bool:
	if move != _pending or move.block != Block.NONE:
		return false
	_remember()
	var to := move.to
	if to.is_empty():
		var serial := strokes.size()
		while nodes.has("@%d" % serial):
			serial += 1
		to = "@%d" % serial
		nodes[to] = {"at": move.target, "role": Board.JUNCTION, "kind": ""}
		if board.get("free_four_way", false):
			nodes[to].merge({"capacity": 4, "flexible_capacity": true})
	strokes.append(Stroke.make(move.from, to, move.kind, move.bend, reverse_flow))
	return _accept_edit()


func tag_stroke() -> int:
	var tag: Array = board.get("tag", [])
	if not tag.is_empty():
		for i in strokes.size():
			if strokes[i][0] == tag[0]:
				return i
	return -1


func set_tag(brush: String) -> bool:
	var tag: Array = board.get("tag", [])
	if tag.is_empty() or brush not in P.COLORED_QUARKS:
		return false
	var index := tag_stroke()
	return add(tag[0], tag[1], brush) if index < 0 else replace(index, brush)


func can_reverse(index: int) -> bool:
	if index < 0 or index >= strokes.size() or index == tag_stroke():
		return false
	var kind: String = strokes[index][2]
	return (kind == P.W or kind in P.COLOR_CURLS
		or (board.get("directed", false) and P.matter(kind)))


# At most four legs. Try the editable orientations against the original rules.
func direction_options(id: String, group: Variant = null) -> Dictionary:
	var links: Array = analysis.links[id].duplicate()
	if group != null:
		links = group.legs.map(func(leg): return analysis.links[leg][0])
	var editable := links.filter(func(i): return can_reverse(i - board.fixed.size()))
	var rows := []
	var trial := edges.duplicate()
	for mask in 1 << editable.size():
		var flips := []
		for bit in editable.size():
			var i: int = editable[bit]
			var flip := (mask & (1 << bit)) != 0
			trial[i] = Stroke.retype(edges[i], edges[i][2], flip)
			if flip:
				flips.append(i)
		if group != null:
			if ChapterRules.Hadrons.inspect(group, analysis.links, trial).fault == ChapterRules.Hadrons.Fault.NONE:
				rows.append(flips)
		elif ChapterRules.accepts(id, nodes[id], board, _patterns, links, trial):
			rows.append(flips)
	return {"links": links, "rows": rows}


func replace(index: int, brush: String, reverse := false) -> bool:
	if index < 0 or index >= strokes.size() or (reverse and not can_reverse(index)):
		return false
	var old: Array = strokes[index]
	var next := Stroke.retype(old, brush, reverse)
	if next == old or not _accepts_brush(next[0], next[1], brush):
		return false
	if board.get("parallel_lines", false):
		for i: int in analysis.links[next[0]]:
			if i != board.fixed.size() + index and next[1] in [edges[i][0], edges[i][1]] \
					and P.matter(edges[i][2]) == P.matter(brush):
				var rise := Path.authored(board, next[0], next[1], brush)
				if not is_equal_approx(rise, Path.bend(next)) or is_zero_approx(rise) \
						or is_equal_approx(rise, _bend_from(edges[i], next[0])):
					return false
	_remember()
	strokes[index] = next
	return _accept_edit()


func remove(index: int) -> bool:
	if index < 0 or index >= strokes.size():
		return false
	_remember()
	var removed: Array = strokes.pop_at(index)
	for id: String in [removed[0], removed[1]]:
		if not board.nodes.has(id) and analysis.links[id].size() == 1:
			nodes.erase(id)
	_refresh()
	_future.clear()
	return true


func _accepts_brush(from: String, to: String, brush: String) -> bool:
	if brush not in board.tools:
		return false
	var tag: Array = board.get("tag", [])
	if not tag.is_empty() and (tag[0] in [from, to] or P.quark(brush)):
		return [from, to] == tag and brush in P.COLORED_QUARKS
	return true


func _accept_edit() -> bool:
	_refresh()
	if board.get("reject_mismatch", false) and not analysis.mismatches.is_empty():
		_restore(_history.pop_back())
		return false
	_future.clear()
	return true


func _remember() -> void:
	# Edits replace rows and add or remove node records, rather than mutating them.
	_history.append(_snapshot())


func _snapshot() -> Array:
	return [strokes.duplicate(), nodes.duplicate()]


func can_undo() -> bool:
	return not _history.is_empty()


func undo() -> bool:
	if not can_undo():
		return false
	_future.append(_snapshot())
	_restore(_history.pop_back())
	return true


func can_redo() -> bool:
	return not _future.is_empty()


func redo() -> bool:
	if not can_redo():
		return false
	_remember()
	_restore(_future.pop_back())
	return true


func _restore(record: Array) -> void:
	strokes = record[0]
	nodes = record[1]
	_refresh()


func copy():
	var drawing = get_script().new(board)
	drawing._restore([strokes.duplicate(true), nodes.duplicate(true)])
	drawing._history = _history.duplicate(true)
	drawing._future = _future.duplicate(true)
	return drawing


func conflict_region() -> Dictionary:
	return ChapterRules.inspect(board, nodes, edges, _patterns, true).conflict if board.has("species") else {}


func companion() -> Dictionary:
	var options: Array = board.get("compare_brushes", [])
	if options.size() != 2:
		return {}
	var variant = get_script().new(board)
	variant.nodes = nodes.duplicate(true)
	variant.strokes = strokes.duplicate(true)
	for i in strokes.size():
		var kind: String = strokes[i][2]
		var from := options.find(kind)
		if from < 0:
			continue
		variant.strokes[i][2] = options[1 - from]
		variant._refresh()
		if variant.analysis.valid:
			return {"draft": variant, "edge": board.fixed.size() + i}
		variant.strokes[i][2] = kind
	return {}
