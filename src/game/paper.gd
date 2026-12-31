extends RefCounted
## Drawing and hit regions share the same logical board coordinates.

const Board := preload("res://src/game/boards.gd")
const Diagram := preload("res://src/game/diagram.gd")
const P := preload("res://src/game/particles.gd")
const Notation := preload("res://src/game/notation.gd")
const HadronInk := preload("res://src/game/hadron_ink.gd")
const SlotInk := preload("res://src/game/slot_ink.gd")
const Sketch := preload("res://src/game/sketch_ink.gd")
const Path := preload("res://src/game/stroke_path.gd")
const Lettering := preload("res://src/game/chamber_text.gd")
const Type := preload("res://src/game/document_type.gd")
const Icons := preload("res://src/game/action_icons.gd")
const CheckFeedback := preload("res://src/game/check_feedback.gd")

const SIZE := Vector2(1120, 830)
const FIELD := Board.FIELD
const RESET := Rect2(225, 16, 60, 64)
const UNDO := Rect2(289, 16, 60, 64)
const REDO := Rect2(353, 16, 60, 64)
const DEBUG_SKIP := Rect2(432, 16, 84, 64)
const EDITOR := Rect2(900, 16, 60, 64)
const BOOK := Rect2(969, 16, 64, 64)
const LEVEL_BASELINE := RESET.position.y + RESET.size.y * 0.5 + 16
const PALETTE_MARGIN := 24
const PALETTE_ROW := Rect2(87, SIZE.y - PALETTE_MARGIN - 60, 946, 60)
const PALETTE := Rect2(87, PALETTE_ROW.position.y - 72, 849, PALETTE_ROW.size.y + 72)
const ERASE := Rect2(867, PALETTE_ROW.position.y + 1, 66, 58)
const CHECK := Rect2(954, 603, 79, 64)
const CHECK_BADGE_SIZE := 48.0
const RETRY := Rect2(954, 671, 79, 64)
const EDIT_CHECK_OFFSET := Vector2.DOWN * (PALETTE_ROW.position.y + PALETTE_ROW.size.y * 0.5
	- CHECK.position.y - CHECK.size.y * 0.5)
const NOTE := Rect2(87, CHECK.position.y, 946, 182)
const TAG_BADGE := Vector2(23, -17)
const PAPER := Color("#1c2521")
const INK := Color.WHITE
const UNREACHED := Color(0.44, 0.44, 0.44)
const GRAPHITE := Color("#f0f4fa")
const MUTED := Color(1, 1, 1, 0.62)
const HALO := Color(1, 1, 1, 0.49)
const HAIRLINE := Color(1, 1, 1, 0.32)
const WASH := Color("#35443d")
const ACCENT := Color("#d3eaff")
const INVALID_INK := Color("#ff695f")


# Only use the starting ink so drawing a new line never displaces its endpoints.
static func diagram_center_y(board: Dictionary) -> float:
	if board.nodes.is_empty():
		return FIELD.get_center().y
	var bounds := Rect2(board.nodes.values().front().at, Vector2.ZERO)
	for node in board.nodes.values():
		bounds = bounds.expand(node.at)
	bounds = bounds.grow(20.0) # Typical outer radius of an open point.
	for edge: Array in board.fixed:
		if not is_zero_approx(Path.bend(edge)):
			for point in Path.for_edge(board.nodes, edge):
				bounds = bounds.expand(point)
	for group in board.get("hadrons", []):
		bounds = bounds.expand(board.nodes[group.legs.front()].at + Vector2.UP * HadronInk.BRACKET_PAD)
		bounds = bounds.expand(board.nodes[group.legs.back()].at + Vector2.DOWN * HadronInk.BRACKET_PAD)
	return bounds.get_center().y


static func level_number(text: Lettering, chapter: int, number: int) -> void:
	text.line("level", Type.roman, Vector2(87, LEVEL_BASELINE), "%d.%d" % [chapter + 1, number],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 42, INK)


static func edit_header(canvas: Node2D, can_reset: bool, can_undo: bool, can_redo: bool) -> void:
	Icons.paint(canvas, RESET.get_center(), Icons.Glyph.TRASH, _action_ink(canvas, RESET, can_reset))
	Icons.paint(canvas, UNDO.get_center(), Icons.Glyph.UNDO, _action_ink(canvas, UNDO, can_undo))
	Icons.paint(canvas, REDO.get_center(), Icons.Glyph.REDO, _action_ink(canvas, REDO, can_redo))


static func book_icon(canvas: Node2D, at: Vector2, size := 41.0, ink := INK) -> void:
	Icons.paint(canvas, at, Icons.Glyph.BOOK, ink, size)


static func navigation(text: Lettering, book_visible: bool, debug_level := 0, total := 0) -> void:
	if debug_level > 0:
		_label_button(text, DEBUG_SKIP, "Skip %d" % debug_level, INK if debug_level < total else MUTED)
	if book_visible:
		var canvas := text.canvas
		book_icon(canvas, BOOK.get_center(), 41.0, _action_ink(canvas, BOOK, true))


static func hover_button(at: Vector2) -> int:
	const BUTTONS := [RESET, UNDO, REDO, BOOK, RETRY]
	for i in BUTTONS.size():
		if BUTTONS[i].has_point(at):
			return i
	return -1


static func _action_ink(canvas: Node2D, rect: Rect2, enabled: bool) -> Color:
	if enabled and rect.has_point(canvas.get_local_mouse_position()):
		canvas.draw_circle(rect.get_center(), 25, Color(INK, 0.12), true, -1, true)
	return INK if enabled else HALO


static func editor_return(text: Lettering) -> void:
	_label_button(text, EDITOR, "Editor", GRAPHITE)


static func tag_rect(at: Vector2, i: int, total: int) -> Rect2:
	var width := 65.0
	var x := clampf(at.x - total * width * 0.5, FIELD.position.x, FIELD.end.x - total * width)
	var y := at.y + 28.0 if at.y + 92.0 < FIELD.end.y else at.y - 90.0
	return Rect2(x + i * width, y, width, 62)


static func tag_picker(canvas: Node2D, at: Vector2, colors: Array, board: Dictionary, active: String) -> void:
	if colors.is_empty():
		return
	var bounds := tag_rect(at, 0, colors.size()).merge(tag_rect(at, colors.size() - 1, colors.size()))
	box(canvas, bounds.grow(3), WASH, 12)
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
	box(canvas, bounds.grow(3), WASH, 12)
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
				_swap_icon(canvas, mid, GRAPHITE)


static func _swap_icon(canvas: CanvasItem, mid: Vector2, tint: Color) -> void:
	for direction: int in [-1, 1]:
		var p := mid + Vector2(10, -6) * direction
		canvas.draw_line(p, p - Vector2(20 * direction, 0), tint, 2.8, true)
		canvas.draw_polyline(PackedVector2Array([p - Vector2(5, 5) * direction,
			p, p - Vector2(5, -5) * direction]), tint, 2.8, true)


static func goal(text: Lettering, optional: bool, editable: bool) -> void:
	var label := "Optional practice · Make one connected diagram" if optional else "Make one connected diagram"
	if editable:
		label += " · Tap a drawn line to edit"
	text.line("goal", Type.roman, Vector2(87, 102), label, HORIZONTAL_ALIGNMENT_CENTER, 946, 24, GRAPHITE)


static func status(text: Lettering, message: String, left: float) -> void:
	if message.is_empty():
		return
	var room := PALETTE_ROW.end.x - left
	var width := Type.roman.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	var size := floori(25 * room / maxf(room, width))
	text.line("status", Type.roman, Vector2(left, 718), message, HORIZONTAL_ALIGNMENT_CENTER, room, size, GRAPHITE)


static func _selected(canvas: CanvasItem, at: Vector2) -> void:
	canvas.draw_line(at + Vector2(-6, 22), at + Vector2(6, 22), INK, 2.2, true)


static func check_button(canvas: Node2D, enabled: bool, flash: float, next: bool) -> void:
	var mark := CHECK.get_center()
	if next:
		next_arrow(canvas)
	else:
		var check_color := INK if enabled else HALO
		Icons.paint(canvas, mark, Icons.Glyph.CHECK_BADGE, check_color, CHECK_BADGE_SIZE + 2.0 * flash)


static func next_arrow(canvas: Node2D) -> void:
	Icons.paint(canvas, CHECK.get_center(), Icons.Glyph.NEXT_BADGE, INK, CHECK_BADGE_SIZE)


static func retry_button(canvas: Node2D) -> void:
	Icons.paint(canvas, RETRY.get_center(), Icons.Glyph.RETRY, _action_ink(canvas, RETRY, true), 36.0)


static func diagram(canvas: Node2D, draft: Diagram, brush: String, source: String,
		pointer: Vector2, snap: String, hover: String, free_target: bool, settled := false, selected := -1,
		boson_phase := 0.0, sketch_frame := 0, sketch_ink := true) -> void:
	var sketch := sketch_ink and not settled
	if sketch:
		canvas.set_meta(Sketch.FRAME_KEY, sketch_frame)
	draw_edges(canvas, draft, settled, sketch, boson_phase)
	overlay(canvas, draft, brush, source, pointer, snap, hover, free_target, settled, selected, boson_phase, sketch)


# Build once per revision and reveal state. Keep individual authored edges for picking.
static func ink_plan(draft: Diagram, settled: bool, dim_edges := {}) -> Dictionary:
	# The check has one fixed set of paths per revision. Keep book and replay ink pristine.
	var key := &"clean" if settled else (&"sketch" if dim_edges.is_empty() else &"checked")
	if draft.ink_plans.has(key):
		return draft.ink_plans[key]
	var kinds: Array = range(draft.edges.size()).map(func(i: int) -> String: return draft.stroke_kind(i, settled))
	var arrows := Notation.diagram_marks(draft.nodes, draft.edges, draft.centerlines, kinds, draft.board, INK)
	for mark in arrows.marks:
		if dim_edges.has(mark.edge):
			mark.ink *= UNREACHED
	var earlier: Array[PackedVector2Array] = []
	var lines := []
	var animated := []
	var crossing := false
	for i in draft.edges.size():
		var path := draft.centerlines[i]
		var kind: String = kinds[i]
		if kind == Board.TRIANGLE and not draft.board.get("directed", false) and path.size() == 2:
			path = _muon_span(draft, i)
		if path.is_empty():
			continue
		var gaps := _crossings(path, earlier)
		crossing = crossing or not gaps.is_empty()
		earlier.append(path)
		if P.gluon(kind) and not arrows.gluons.has(i):
			continue
		var tint := UNREACHED if dim_edges.has(i) else INK
		var line := {"path": path, "kind": kind, "gaps": gaps, "clips": arrows.clips.get(i, []),
			"ink": Notation.stroke_ink(kind, draft.board, INK) * tint,
			"bend": Path.bend(draft.edges[i]), "joins": draft.bundle_joins(i, settled)}
		if P.gluon(kind):
			var run: Dictionary = arrows.gluons[i]
			line.gluon = Notation.gluon_geometry(run.path, run.kind, INK, Notation.STROKE_WIDTH, 8.0)
			if dim_edges.has(i) and not line.gluon.is_empty():
				line.gluon.ink *= UNREACHED
				for badge in line.gluon.badges:
					badge.ink *= UNREACHED
			for index in run.span:
				arrows.badges[index] = line.gluon.get("badges", [])
		if Notation.scrolls(kind):
			animated.append(line)
		lines.append(line)
	var plan := {"lines": lines, "animated": animated, "marks": arrows.marks,
		"clips": arrows.clips, "badges": arrows.badges, "crossing": crossing}
	draft.ink_plans[key] = plan
	return plan


static func draw_edges(canvas: Node2D, draft: Diagram, settled: bool, sketch: bool,
		boson_phase: float, split := false, plan := {}) -> void:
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
	if plan.is_empty():
		plan = ink_plan(draft, settled)
	for line: Dictionary in plan.lines:
		for point: Vector2 in line.gaps:
			canvas.draw_circle(point, 18, PAPER, true, -1, true)
		if line.has("gluon"):
			Notation.paint_gluon(canvas, line.gluon, boson_phase, [], sketch, split and Notation.scrolls(line.kind))
		elif not split or line.kind != P.W:
			draw_line_ink(canvas, draft, line, boson_phase, sketch)
	Notation.draw_marks(canvas, plan.marks, sketch)


static func draw_line_ink(canvas: Node2D, draft: Diagram, line: Dictionary, phase: float, sketch: bool) -> void:
	Notation.stroke(canvas, line.path[0], line.path[-1], line.kind, line.ink, draft.board, Notation.STROKE_WIDTH, 8.0,
		line.bend, phase, line.joins, line.clips, sketch, true)


static func overlap_ink(time: float) -> Color:
	# Keep the warning visible throughout the pulse. Negative time means reduced motion.
	var brightness := 1.0 if time < 0.0 else 0.5 + 0.5 * cos(TAU * time)
	return Color(1.0, 0.15 + 0.14 * brightness, 0.16 + 0.09 * brightness, 0.56 + 0.44 * brightness)


static func overlay(canvas: Node2D, draft: Diagram, brush: String, source: String, pointer: Vector2,
		snap: String, hover: String, free_target: bool, settled: bool, selected: int, boson_phase: float,
		sketch: bool, pulse := 0.0, slot_time := -1.0, faults: CheckFeedback = null) -> void:
	for i in draft.board.get("hadrons", []).size():
		var group: Dictionary = draft.board.hadrons[i]
		var state: Dictionary = draft.analysis.bundles[i]
		if brush in P.FLAVORED_COLORS and (source in group.legs or snap in group.legs):
			state = Diagram.ChapterRules.Hadrons.inspect(group, draft.analysis.links, draft.edges, [source, snap, brush])
		var warn: bool = faults != null and (state.fault != HadronInk.Fault.FLOW
			or not group.legs.any(func(id): return faults.arrows.has(id)))
		HadronInk.draw(canvas, draft.nodes, group, state, sketch, warn, pulse)
	var step := floori(slot_time)
	var tag: Array = draft.board.get("tag", [])
	if selected >= 0:
		var i: int = draft.board.fixed.size() + selected
		var width := 34.0 if P.gluon(draft.edges[i][2]) else 27.0
		canvas.draw_polyline(draft.centerlines[i], Color(ACCENT, 0.21), width, true)
	if not source.is_empty():
		var target: Vector2 = pointer if snap.is_empty() else draft.nodes[snap].at
		var start: Vector2 = draft.nodes[source].at
		var move := draft.propose(source, snap, brush, target)
		var crossing := move.overlaps()
		var tint := overlap_ink(slot_time) if crossing else (GRAPHITE if snap.is_empty() else INK)
		Notation.gesture_stroke(canvas, start, target, brush, tint,
			draft.board, Notation.STROKE_WIDTH, move.bend, boson_phase, sketch, crossing)
		if free_target and not crossing:
			point(canvas, pointer, draft.preview_slots(brush, step), true, 0.0, sketch, slot_time, "@preview")

	for id in draft.nodes:
		var node: Dictionary = draft.nodes[id]
		var at: Vector2 = node.at
		var slots := draft.slots(id, step)
		# A completed continuation is now part of a single, uninterrupted line.
		if node.role == Board.PORT and slots.is_empty():
			continue
		var ink := UNREACHED if faults != null and faults.dim_junctions.has(id) else INK
		point(canvas, at, slots, id in [source, snap, hover], pulse, sketch, slot_time,
			id, node.role == Board.JUNCTION, ink)
		if not settled and not tag.is_empty() and id == tag[0]:
			_tag_badge(canvas, at, not slots.is_empty())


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


static func _tag_badge(canvas: CanvasItem, at: Vector2, empty: bool) -> void:
	var badge := at + TAG_BADGE
	canvas.draw_circle(badge, 9, PAPER, true, -1, true)
	canvas.draw_circle(badge, 9, ACCENT, false, 1.4, true)
	if empty:
		canvas.draw_line(badge - Vector2(4, 0), badge + Vector2(4, 0), INK, 2.3, true)
		canvas.draw_line(badge - Vector2(0, 4), badge + Vector2(0, 4), INK, 2.3, true)
	else:
		for x in [-4, 0, 4]:
			canvas.draw_circle(badge + Vector2(x, 0), 1.25, INK, true, -1, true)


static func _crossings(path: PackedVector2Array, earlier: Array[PackedVector2Array]) -> PackedVector2Array:
	var gaps := PackedVector2Array()
	for prior: PackedVector2Array in earlier:
		for i in range(1, path.size()):
			for j in range(1, prior.size()):
				var at: Variant = Geometry2D.segment_intersects_segment(path[i - 1], path[i], prior[j - 1], prior[j])
				if at is Vector2 and minf(minf(at.distance_to(path[0]), at.distance_to(path[-1])),
						minf(at.distance_to(prior[0]), at.distance_to(prior[-1]))) > 21:
					gaps.append(at)
	return gaps


static func blocked_drop(canvas: CanvasItem, at: Vector2) -> void:
	canvas.draw_circle(at, 15, PAPER, true, -1, true)
	canvas.draw_circle(at, 15, GRAPHITE, false, 2, true)
	canvas.draw_line(at + Vector2(-9, 9), at + Vector2(9, -9), GRAPHITE, 2.5, true)


static func separate_pieces(canvas: CanvasItem, position_of: Callable, pieces: Array, strength: float,
		open_points: Array[String]) -> void:
	for i in pieces.size():
		var tint := Color(GRAPHITE, 0.4 + strength * 0.35)
		var piece: Array = pieces[i]
		var anchor: Vector2 = position_of.call(piece[0])
		for id: String in piece:
			var at: Vector2 = position_of.call(id)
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


static func companion(canvas: Node2D, draft: Diagram, index: int, elapsed: float, boson_phase := 0.0) -> void:
	var edge: Array = draft.edges[index]
	var tint := Color(INK, smoothstep(0.0, 0.14, elapsed))
	Notation.stroke(canvas, draft.nodes[edge[0]].at, draft.nodes[edge[1]].at, edge[2], tint,
		draft.board, Notation.STROKE_WIDTH, 8.0, Path.bend(edge), boson_phase)


static func placement_hint(canvas: CanvasItem, point: Array) -> void:
	var at := Vector2(point[0], point[1])
	for i in 6:
		var start := i * TAU / 6.0
		canvas.draw_arc(at, 20.0, start, start + 0.61, 9, HALO, 2.0, true)


static func fault_cross(canvas: CanvasItem, at: Vector2, radius := 15.0) -> void:
	# Dark keyline keeps the red ink legible on yellow and red badges.
	for width in [8.0, 4.5]:
		for side in [Vector2(1, 0.94), Vector2(-0.92, 1)]:
			var arm: Vector2 = side * radius
			canvas.draw_line(at - arm, at + arm, PAPER if width > 5 else INVALID_INK, width, true)


static func point_warning(canvas: CanvasItem, at: Vector2, remaining: int, scale := 1.0) -> void:
	# On an open point, leave the missing particle symbols readable.
	if remaining > 0:
		fault_cross(canvas, at + Vector2(14, -14) * scale, 8 * scale)
	else:
		fault_cross(canvas, at, 15 * scale)


# The hit region and warning share the badge geometry, including curved strokes,
# multi-part continuations and both arrows of a gluon.
static func swaps(draft: Diagram, faults: CheckFeedback, elapsed := INF) -> Dictionary:
	var result := {}
	for id in faults.arrows:
		if elapsed < faults.impacts.get(id, INF):
			continue
		for edge: Array in faults.arrows[id]:
			var index := draft.edges.find(edge)
			var marks: Array = ink_plan(draft, false).badges.get(index, [])
			if marks.is_empty():
				continue
			var mid: Vector2 = marks.front().center.lerp(marks.back().center, 0.5)
			var offset := Vector2.from_angle(marks.front().angle).orthogonal() * 39
			if offset.y > 0:
				offset = -offset
			if not FIELD.has_point(mid + offset) or not draft.nearest(mid + offset, 33).is_empty():
				offset = -offset
			result[mid + offset] = {"stroke": index - draft.board.fixed.size(), "marks": marks}
	return result


static func rejection(canvas: CanvasItem, draft: Diagram, faults: CheckFeedback, elapsed := INF) -> void:
	for id in faults.impacts:
		if faults.marks_junction(draft, id, elapsed):
			point_warning(canvas, draft.nodes[id].at, draft.remaining(id))
	var hints := swaps(draft, faults, elapsed)
	for at: Vector2 in hints:
		for badge in hints[at].marks:
			fault_cross(canvas, badge.center, minf(15, badge.radius * 0.8))
		canvas.draw_circle(at, 17, PAPER, true, -1, true)
		_swap_icon(canvas, at, INVALID_INK)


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


# Each point has a stable pen variation. Only junctions drift.
static func point(canvas: CanvasItem, at: Vector2, slots: Array, active := false,
		pulse := 0.0, sketch := false, slot_time := -1.0, id := "", drift := true, ink := INK) -> void:
	var left := slots.size()
	var radius := 8.5 if left == 0 else 16.5 + 2.0 * (left - 1) + 3.0 * pulse
	canvas.draw_circle(at, radius, PAPER, true, -1, true)
	if sketch:
		var ring := Sketch.Stamp.CLOSED_POINT if left == 0 else Sketch.Stamp.OPEN_POINT
		Sketch.stamp(canvas, at, radius * (1.26 if left == 0 else 1.18), ink, ring)
	else:
		var weight := 2.8 if left == 0 else 3.0 + 0.7 * pulse
		canvas.draw_circle(at, radius, ink, false, weight, true)
	if active:
		canvas.draw_circle(at, radius + 6.0, ACCENT, false, 1.7, true)
	if left == 0:
		return
	var centers := SlotInk.centers(left, slot_time if drift else -1.0, id)
	var size: float = radius * SlotInk.SIZES[left - 1]
	for i in left:
		SlotInk.draw(canvas, at + centers[i] * radius, size, slots[i], maxf(slot_time, 0.0),
			sketch, id.hash() + i, ink)


static func _label_button(text: Lettering, rect: Rect2, label: String, ink: Color) -> void:
	text.line(label, Type.roman, Vector2(rect.position.x, rect.get_center().y + 8),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 23, ink)


static func box(canvas: Node2D, bounds: Rect2, fill: Color, radius: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	canvas.draw_style_box(box, bounds)
