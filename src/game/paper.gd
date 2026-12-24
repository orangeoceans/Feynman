extends RefCounted
## Drawing and hit regions share the same logical board coordinates.

const Board := preload("res://src/game/boards.gd")
const Diagram := preload("res://src/game/diagram.gd")
const P := preload("res://src/game/particles.gd")
const Notation := preload("res://src/game/notation.gd")
const Sketch := preload("res://src/game/sketch_ink.gd")
const Path := preload("res://src/game/stroke_path.gd")
const Lettering := preload("res://src/game/chamber_text.gd")
const Type := preload("res://src/game/document_type.gd")

const SIZE := Vector2(1120, 830)
const FIELD := Board.FIELD
const NOTE := Rect2(87, 594, 946, 151.36)
const RESET := Rect2(66, 752, 84, 57)
const CHECK := Rect2(970, 752, 84, 57)
const DEBUG_SKIP := Rect2(253, 42, 110, 56)
const LEVELS_PER_PAGE := 8
const PREVIOUS_LEVELS := Rect2(370, 38, 60, 64)
const NEXT_LEVELS := Rect2(910, 38, 60, 64)
const EDITOR := Rect2(984, 38, 84, 64)
const TAG_BADGE := Vector2(20, -14)
const PAPER := Color("#1a2029")
const INK := Color.WHITE
const GRAPHITE := Color("#f0f4fa")
const MUTED := Color(1, 1, 1, 0.62)
const HALO := Color(1, 1, 1, 0.49)
const HAIRLINE := Color(1, 1, 1, 0.32)
const WASH := Color("#354150")
const ACCENT := Color("#d3eaff")
const INVALID_INK := Color("#ff695f")
const SECTIONS := ["Electromagnetism", "Matter and antimatter", "Weak interactions",
	"Strong interactions", "Gluons", "Flavor", "Mixed interactions"]


static func chapter_name(text: Lettering, chapter: int) -> void:
	text.line("chapter", Type.roman, Vector2(87, 79), SECTIONS[chapter], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, INK)


static func debug_caption(text: Lettering, level: int, total: int) -> void:
	var font := Type.roman
	var enabled := level < total
	text.line("level", font, Vector2(87, 77), "Level %d / %d" % [level, total],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GRAPHITE)
	text.line("skip", font, Vector2(DEBUG_SKIP.position.x, 77), "Skip",
		HORIZONTAL_ALIGNMENT_CENTER, DEBUG_SKIP.size.x, 23, INK if enabled else MUTED)


static func editor_button(canvas: Node2D, test_level: int, text: Lettering) -> void:
	var font := Type.roman
	if text != null and test_level > 0:
		text.line("playtest", font, Vector2(87, 77), "Playtest · Level %d" % test_level,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GRAPHITE)
	if text != null:
		text.line("editor", font, Vector2(EDITOR.position.x, 77), "Editor",
			HORIZONTAL_ALIGNMENT_CENTER, EDITOR.size.x, 21, GRAPHITE)
	else:
		var at := EDITOR.get_center()
		canvas.draw_line(at + Vector2(-8, 8), at + Vector2(10, -10), GRAPHITE, 5.5, true)
		canvas.draw_colored_polygon(PackedVector2Array([
			at + Vector2(-12, 12), at + Vector2(-5, 10), at + Vector2(-10, 5),
		]), GRAPHITE)


static func step_rect(slot: int) -> Rect2:
	var rect := PREVIOUS_LEVELS
	rect.position.x += (slot + 1) * rect.size.x
	return rect


static func level_bar(text: Lettering, first: int, current: int, boards: Array, completed: Array,
		unlocked: Callable) -> void:
	var canvas := text.canvas
	var mouse := canvas.get_local_mouse_position()
	var stop := mini(first + LEVELS_PER_PAGE, boards.size())
	_page_arrow(canvas, PREVIOUS_LEVELS, -1, first > 0, mouse)
	_page_arrow(canvas, NEXT_LEVELS, 1, stop < boards.size(), mouse)
	for index in range(first, stop):
		var rect := step_rect(index - first)
		var center := rect.get_center() - Vector2(0, 2)
		var available: bool = unlocked.call(index)
		var tint := INK if available else HALO
		if index == current:
			canvas.draw_circle(center, 22, INK, true, -1, true)
			tint = PAPER
		elif available and rect.has_point(mouse):
			canvas.draw_circle(center, 22, Color(INK, 0.16), true, -1, true)
		text.line("level-%d" % index, Type.roman, Vector2(rect.position.x, center.y + 10),
			str(index + 1), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 31, tint)

		var mark := center + Vector2(0, 30)
		if completed[index]:
			canvas.draw_polyline(PackedVector2Array([mark + Vector2(-5, 0), mark + Vector2(-1, 3),
				mark + Vector2(5, -4)]), INK, 2.2, true)
		elif boards[index].get("optional", false):
			canvas.draw_circle(mark, 3.6, INK if available else HALO, false, 1.7, true)


static func _page_arrow(canvas: Node2D, rect: Rect2, direction: int, enabled: bool, mouse: Vector2) -> void:
	var center := rect.get_center()
	if enabled and rect.has_point(mouse):
		canvas.draw_circle(center, 22, Color(INK, 0.16), true, -1, true)
	var reach := Vector2(4.5 * direction, 0)
	canvas.draw_polyline(PackedVector2Array([center - reach + Vector2(0, -9), center + reach,
		center - reach + Vector2(0, 9)]), INK if enabled else HAIRLINE, 2.8, true)


static func tool_rect(i: int, total: int) -> Rect2:
	return Rect2(560 + (i - (total - 1) / 2.0) * 101 - 46, 755, 92, 53)


static func tag_rect(at: Vector2, i: int, total: int) -> Rect2:
	var width := 65.0
	var x := clampf(at.x - total * width * 0.5, FIELD.position.x, FIELD.end.x - total * width)
	var y := at.y + 28.0 if at.y + 92.0 < FIELD.end.y else at.y - 90.0
	return Rect2(x + i * width, y, width, 62)


static func tag_picker(canvas: Node2D, at: Vector2, colors: Array, board: Dictionary, active: String) -> void:
	if colors.is_empty():
		return
	var bounds := tag_rect(at, 0, colors.size()).merge(tag_rect(at, colors.size() - 1, colors.size()))
	_box(canvas, bounds.grow(3), WASH, 12)
	for i in colors.size():
		var rect := tag_rect(at, i, colors.size()).grow(-3)
		if colors[i] == active:
			_selected(canvas, rect.get_center())
		Notation.terminal(canvas, rect.get_center(), colors[i], INK, PAPER, board)


static func stroke_action_rect(at: Vector2, i: int, reversible: bool) -> Rect2:
	var width := 120.0
	var total := 2 if reversible else 1
	var x := clampf(at.x - total * width * 0.5, FIELD.position.x, FIELD.end.x - total * width)
	var y := at.y + 25.0 if at.y + 91.0 < FIELD.end.y else at.y - 88.0
	return Rect2(x + i * width, y, width, 62)


static func stroke_actions(canvas: Node2D, at: Vector2, reversible: bool, text: Lettering) -> void:
	var bounds := stroke_action_rect(at, 0, reversible)
	if reversible:
		bounds = bounds.merge(stroke_action_rect(at, 1, true))
	_box(canvas, bounds.grow(3), WASH, 12)
	for i in (2 if reversible else 1):
		var rect := stroke_action_rect(at, i, reversible).grow(-3)
		if text != null:
			_label_button(text, rect, "Remove" if i == 0 else "Reverse", GRAPHITE)
		else:
			var mid := rect.get_center()
			if i == 0:
				canvas.draw_rect(Rect2(mid + Vector2(-8, -5), Vector2(16, 16)), GRAPHITE, false, 2.4)
				canvas.draw_line(mid + Vector2(-11, -8), mid + Vector2(11, -8), GRAPHITE, 2.5, true)
				canvas.draw_line(mid + Vector2(-4, -12), mid + Vector2(4, -12), GRAPHITE, 2.5, true)
			else:
				for direction: int in [-1, 1]:
					var p := mid + Vector2(10, -6) * direction
					canvas.draw_line(p, p - Vector2(20 * direction, 0), GRAPHITE, 2.8, true)
					canvas.draw_polyline(PackedVector2Array([p - Vector2(5, 5) * direction,
						p, p - Vector2(5, -5) * direction]), GRAPHITE, 2.8, true)


static func messages(text: Lettering, status: String, optional: bool, solved: bool, editable: bool) -> void:
	var font := Type.roman
	if not solved:
		var goal := "Optional practice · Make one connected diagram" if optional else "Make one connected diagram"
		if editable:
			goal += " · Tap a drawn line to edit"
		text.line("goal", font, Vector2(87, 122), goal, HORIZONTAL_ALIGNMENT_CENTER, 946, 24, GRAPHITE)
	if not status.is_empty():
		text.line("status", font, Vector2(87, 625), status, HORIZONTAL_ALIGNMENT_CENTER, 946, 24, GRAPHITE)


static func solved_mark(canvas: Node2D) -> void:
	var at := Vector2(1056, 609)
	canvas.draw_circle(at, 11, GRAPHITE, true, -1, true)
	canvas.draw_polyline(PackedVector2Array([at + Vector2(-5, 0), at + Vector2(-1, 3),
		at + Vector2(5, -4)]), PAPER, 2.0, true)


static func _selected(canvas: CanvasItem, at: Vector2) -> void:
	canvas.draw_line(at + Vector2(-6, 22), at + Vector2(6, 22), INK, 2.2, true)


static func controls(canvas: Node2D, board: Dictionary, brush: String, edited: bool, solved: bool, checkable: bool,
		flash: float, next: bool, rejected: bool, text: Lettering) -> void:
	for i in board.tools.size():
		var rect := tool_rect(i, board.tools.size())
		var middle := rect.get_center()
		var kind: String = board.tools[i]
		var active := kind == brush
		if active and board.tools.size() > 1:
			_selected(canvas, middle)
		if board.has("tag") and kind in P.COLORED_QUARKS:
			Notation.terminal(canvas, middle, kind, INK if active else MUTED, PAPER, board)
		else:
			var reach := Vector2(40 if kind in P.COLOR_CURLS else 26, 0)
			Notation.stroke(canvas, middle - reach, middle + reach,
				kind, INK if active else MUTED, board, 4.0, 5.5)

	var reset_color := INK if edited else HALO
	if text != null:
		_label_button(text, RESET, "Reset", reset_color)
	else:
		var center := RESET.get_center()
		var angle := -0.65
		var tip := center + Vector2.from_angle(angle) * 15.0
		canvas.draw_arc(center, 15.0, 0.55, TAU + angle, 32, reset_color, 2.8, true)
		canvas.draw_polyline(PackedVector2Array([tip + Vector2(0, -10), tip, tip + Vector2(-10, 0)]),
			reset_color, 2.8, true)

	var mark := CHECK.get_center()
	if next:
		canvas.draw_line(mark - Vector2(15, 0), mark + Vector2(14, 0), INK, 3.2, true)
		canvas.draw_polyline(PackedVector2Array([mark + Vector2(3, -11), mark + Vector2(14, 0),
			mark + Vector2(3, 11)]), INK, 3.2, true)
		return
	if rejected:
		for dy: int in [-10, 10]:
			var corner := Vector2(10, dy)
			canvas.draw_line(mark - corner, mark + corner, INK, 3.2, true)
	else:
		var check_color := INK if solved or checkable else HALO
		canvas.draw_polyline(PackedVector2Array([
			mark + Vector2(-13, 0), mark + Vector2(-4, 9), mark + Vector2(13, -10),
		]), check_color, 3.2 + flash, true)


static func diagram(canvas: Node2D, draft: Diagram, brush: String, source: String,
		pointer: Vector2, snap: String, hover: String, free_target: bool, settled := false, selected := -1,
		boson_phase := 0.0) -> void:
	var sketch := not settled
	var guide: Array = draft.board.guide
	if not guide.is_empty() and draft.strokes.is_empty():
		var a: Vector2 = draft.nodes[guide[0]].at
		var b: Vector2 = draft.nodes[guide[1]].at
		for i in range(26, int(a.distance_to(b)) - 20, 13):
			canvas.draw_line(a.move_toward(b, i), a.move_toward(b, i + 4), HALO, 2.6, true)
	if draft.board.has("place_hint") and draft.can_place():
		placement_hint(canvas, draft.board.place_hint)

	var tag: Array = draft.board.get("tag", [])
	if not tag.is_empty() and draft.can_attach(tag[0]):
		Notation.stroke(canvas, draft.nodes[tag[0]].at, draft.nodes[tag[1]].at,
			P.QUARK, MUTED, draft.board, Notation.STROKE_WIDTH, 8.0, 0.0, 0.0, PackedVector2Array(), null, sketch)
	var kinds: Array = range(draft.edges.size()).map(func(i: int) -> String: return draft.stroke_kind(i, settled))
	var neutrino_flow: Variant = draft.analysis.get("reversed_neutrinos") if draft.analysis.valid else null
	var arrows := Notation.diagram_marks(draft.nodes, draft.edges, draft.centerlines, kinds,
		draft.board, INK, Notation.STROKE_WIDTH, neutrino_flow)
	var earlier: Array[PackedVector2Array] = []
	for i in draft.edges.size():
		var edge: Array = draft.edges[i]
		var path := draft.centerlines[i]
		var kind: String = kinds[i]
		if kind == Board.TRIANGLE and not draft.board.get("directed", false) and path.size() == 2:
			path = _muon_span(draft, i)
		if not path.is_empty():
			_clear_crossings(canvas, path, earlier)
		if selected >= 0 and i == draft.board.fixed.size() + selected:
			var width := 34.0 if P.gluon(kind) else 27.0
			canvas.draw_polyline(draft.centerlines[i], Color(ACCENT, 0.21), width, true)
		if path.is_empty():
			continue
		if P.gluon(kind):
			if arrows.gluons.has(i):
				var run: Dictionary = arrows.gluons[i]
				Notation.draw_gluon(canvas, run.path, run.kind, INK, Notation.STROKE_WIDTH, 8.0, boson_phase, [], sketch)
		else:
			var joins := draft.bundle_joins(i, settled) if path == draft.centerlines[i] else PackedVector2Array()
			Notation.stroke(canvas, path[0], path[-1], kind, INK, draft.board, Notation.STROKE_WIDTH, 8.0,
				Path.bend(edge), boson_phase, joins, arrows.clips.get(i, []), sketch)
		earlier.append(path)
	Notation.draw_marks(canvas, arrows.marks, sketch)
	if not source.is_empty():
		var target: Vector2 = pointer if snap.is_empty() else draft.nodes[snap].at
		var start: Vector2 = draft.nodes[source].at
		var bend := draft.preview_bend(source, target, snap, brush)
		var crossing := draft.crosses(source, snap, target, bend)
		var tint := Color(INK if not snap.is_empty() else GRAPHITE, 0.5 if crossing else 1.0)
		Notation.gesture_stroke(canvas, start, target, brush, tint,
			draft.board, Notation.STROKE_WIDTH, bend, boson_phase, sketch)
		if free_target and not crossing:
			_socket(canvas, pointer, true)

	var center := _diagram_center(draft.board.nodes)
	for id in draft.nodes:
		var node: Dictionary = draft.nodes[id]
		var at: Vector2 = node.at
		if node.role == Board.TERMINAL:
			var kind := draft.terminal_kind(id, settled)
			if not settled and not tag.is_empty() and id == tag[0]:
				_tag_badge(canvas, at, draft.can_attach(id))
			if kind.is_empty():
				canvas.draw_circle(at, 7.5, INK, false, 2.3, true)
				var outward := center.direction_to(at) if at != center else Vector2.RIGHT
				var side := outward.orthogonal() * 5.3
				var base := at + outward * 20.5
				canvas.draw_colored_polygon(PackedVector2Array([
					at + outward * 7.0, base - side, base + side,
				]), INK)
			else:
				Notation.terminal(canvas, at, kind, INK, PAPER, draft.board, sketch)
			if id in [source, snap, hover]:
				canvas.draw_circle(at, 22, GRAPHITE, false, 1.8, true)
		elif node.role == Board.JUNCTION:
			var open := draft.can_attach(id) and not settled
			var ready: bool = draft.analysis.get("flexible_ready", {}).has(id)
			if open and not ready:
				_socket(canvas, at, id in [source, snap, hover])
			elif sketch:
				Sketch.stamp(canvas, at, 6.5, INK)
			else:
				canvas.draw_circle(at, 6.5, INK, true, -1, true)
			if open and node.get("capacity", 3) == 4:
				# The pip marks the fourth slot, even when a flexible junction is already valid.
				canvas.draw_circle(at + Vector2(0, -22), 3.0, MUTED, true, -1, true)
		elif draft.can_attach(id):
			_tip(canvas, draft, id, id in [source, snap, hover])


# Draw collinear muon segments once at the last edge so antialiased caps
# never overlap at a completed port. Each piece stays independently editable.
static func _muon_span(draft: Diagram, index: int) -> PackedVector2Array:
	var ends: Array = draft.edges[index].slice(0, 2)
	for side in 2:
		var current := index
		while draft.nodes[ends[side]].role == Board.PORT:
			var links: Array = draft.analysis.links[ends[side]]
			if links.size() != 2:
				break
			var next: int = links[1] if links[0] == current else links[0]
			if draft.stroke_kind(next) != Board.TRIANGLE or draft.centerlines[next].size() != 2:
				break
			var edge: Array = draft.edges[next]
			var far: String = edge[1] if edge[0] == ends[side] else edge[0]
			var at: Vector2 = draft.nodes[ends[side]].at
			var origin: Vector2 = draft.nodes[ends[1 - side]].at
			if origin == at or not origin.direction_to(at).is_equal_approx(at.direction_to(draft.nodes[far].at)):
				break
			if next > index:
				return PackedVector2Array()
			ends[side] = far
			current = next
	return PackedVector2Array([draft.nodes[ends[0]].at, draft.nodes[ends[1]].at])


static func _diagram_center(nodes: Dictionary) -> Vector2:
	var points := nodes.values()
	if points.is_empty():
		return FIELD.get_center()
	var bounds := Rect2(points[0].at, Vector2.ZERO)
	for node: Dictionary in points:
		bounds = bounds.expand(node.at)
	return bounds.get_center()


static func _tip(canvas: CanvasItem, draft: Diagram, id: String, active: bool) -> void:
	var at: Vector2 = draft.nodes[id].at
	var incident: Array = draft.analysis.links[id]
	var angle := 0.0
	if not incident.is_empty():
		var path := draft.centerlines[incident[0]]
		var neighbor := path[1] if path[0] == at else path[-2]
		angle = (at - neighbor).angle()
	if active:
		canvas.draw_circle(at, 18, ACCENT, false, 1.8, true)
	canvas.draw_circle(at, 8, PAPER, true, -1, true)
	# The open mouth faces the continuation. A junction always has a full ring instead.
	canvas.draw_arc(at, 7, angle + 0.78, angle + TAU - 0.78, 22,
		ACCENT if active else GRAPHITE, 2.7, true)


static func _tag_badge(canvas: CanvasItem, at: Vector2, empty: bool) -> void:
	canvas.draw_circle(at, 21, HALO, false, 2, true)
	var badge := at + TAG_BADGE
	canvas.draw_circle(badge, 9, PAPER, true, -1, true)
	canvas.draw_circle(badge, 9, ACCENT, false, 1.4, true)
	if empty:
		canvas.draw_line(badge - Vector2(4, 0), badge + Vector2(4, 0), INK, 2.3, true)
		canvas.draw_line(badge - Vector2(0, 4), badge + Vector2(0, 4), INK, 2.3, true)
	else:
		for x in [-4, 0, 4]:
			canvas.draw_circle(badge + Vector2(x, 0), 1.25, INK, true, -1, true)


static func _clear_crossings(canvas: CanvasItem, path: PackedVector2Array, earlier: Array[PackedVector2Array]) -> void:
	for prior: PackedVector2Array in earlier:
		for i in range(1, path.size()):
			for j in range(1, prior.size()):
				var at: Variant = Geometry2D.segment_intersects_segment(path[i - 1], path[i], prior[j - 1], prior[j])
				if at is Vector2 and minf(minf(at.distance_to(path[0]), at.distance_to(path[-1])),
						minf(at.distance_to(prior[0]), at.distance_to(prior[-1]))) > 21:
					canvas.draw_circle(at, 18, PAPER, true, -1, true)


static func blocked_drop(canvas: CanvasItem, at: Vector2) -> void:
	canvas.draw_circle(at, 15, PAPER, true, -1, true)
	canvas.draw_circle(at, 15, GRAPHITE, false, 2, true)
	canvas.draw_line(at + Vector2(-9, 9), at + Vector2(9, -9), GRAPHITE, 2.5, true)


static func separate_pieces(canvas: CanvasItem, draft: Diagram, pieces: Array, strength: float,
		open_points: Array[String]) -> void:
	for i in pieces.size():
		var tint := Color(GRAPHITE, 0.4 + strength * 0.35)
		var piece: Array = pieces[i]
		var anchor: Vector2 = draft.nodes[piece[0]].at
		for id: String in piece:
			var at: Vector2 = draft.nodes[id].at
			if id not in open_points:
				canvas.draw_circle(at, 23 + strength * 4, tint, false, 1.6, true)
			if at.y < anchor.y or (is_equal_approx(at.y, anchor.y) and at.x < anchor.x):
				anchor = at
		var badge := anchor + Vector2(23, -22)
		canvas.draw_circle(badge, 11, GRAPHITE, true, -1, true)
		if i == 0:
			canvas.draw_circle(badge, 4, PAPER, true, -1, true)
		else:
			var mark := PackedVector2Array()
			var sides := 3 + (i - 1) % 5
			for corner in sides:
				mark.append(badge + Vector2.from_angle(TAU * corner / sides - PI / 2.0) * 5.4)
			canvas.draw_colored_polygon(mark, PAPER)


static func companion(canvas: Node2D, draft: Diagram, index: int, elapsed: float, boson_phase := 0.0) -> String:
	var edge: Array = draft.edges[index]
	var tint := Color(INK, smoothstep(0.0, 0.14, elapsed))
	Notation.stroke(canvas, draft.nodes[edge[0]].at, draft.nodes[edge[1]].at, edge[2], tint,
		draft.board, Notation.STROKE_WIDTH, 8.0, Path.bend(edge), boson_phase)
	return edge[2]


static func placement_hint(canvas: CanvasItem, point: Array) -> void:
	var at := Vector2(point[0], point[1])
	for i in 6:
		var start := i * TAU / 6.0
		canvas.draw_arc(at, 20.0, start, start + 0.61, 9, HALO, 2.0, true)


static func rejection(canvas: Node2D, draft: Diagram, strength: float) -> void:
	var tint := GRAPHITE
	tint.a = strength * 0.9
	var radius := lerpf(34.0, 15.0, strength)
	for id in draft.analysis.mismatches:
		var at: Vector2 = draft.nodes[id].at
		canvas.draw_circle(at, radius, tint, false, 2.7, true)
		var badge := at + Vector2(19, -19)
		canvas.draw_circle(badge, 7.5, PAPER, true, -1, true)
		for d in [-3.5, 3.5]:
			var side := Vector2(3.5, d)
			canvas.draw_line(badge - side, badge + side, GRAPHITE, 1.9, true)


static func unfinished(canvas: Node2D, draft: Diagram, ids: Array[String]) -> void:
	for id in ids:
		for quarter in 4:
			var angle := quarter * PI * 0.5
			canvas.draw_arc(draft.nodes[id].at, 23, angle + 0.18, angle + 1.39, 10, GRAPHITE, 2.8, true)


static func conflict_region(canvas: Node2D, draft: Diagram, region: Dictionary) -> void:
	for i: int in region.edges:
		var edge: Array = draft.edges[i]
		var a: Vector2 = draft.nodes[edge[0]].at
		var b: Vector2 = draft.nodes[edge[1]].at
		var axis := a.direction_to(b)
		if a.distance_to(b) > 54.0:
			var offset := axis.orthogonal() * 14.0
			canvas.draw_dashed_line(a + axis * 24 + offset, b - axis * 24 + offset, ACCENT, 2.7, 7, true, true)
	for id: String in region.sites:
		var at: Vector2 = draft.nodes[id].at
		canvas.draw_circle(at, 24, ACCENT, false, 2.7, true)


static func _socket(canvas: Node2D, at: Vector2, active: bool) -> void:
	canvas.draw_circle(at, 22, GRAPHITE if active else HALO, false, 1.8, true)
	canvas.draw_circle(at, 11, WASH if active else PAPER, true, -1, true)
	canvas.draw_circle(at, 11, GRAPHITE, false, 3.7, true)


static func _label_button(text: Lettering, rect: Rect2, label: String, ink: Color) -> void:
	text.line(label, Type.roman, Vector2(rect.position.x, rect.get_center().y + 8),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 23, ink)


static func _box(canvas: Node2D, bounds: Rect2, fill: Color, radius: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	canvas.draw_style_box(box, bounds)
