extends Control
## Board coordinates stay the same during editing and play.

const Paper := preload("res://src/game/paper.gd")
const Notation := preload("res://src/game/notation.gd")
const Path := preload("res://src/game/stroke_path.gd")
const P := preload("res://src/game/particles.gd")
const ACCENT := Paper.ACCENT

signal pressed(at: Vector2)
signal moved(at: Vector2)
signal released(at: Vector2)

var board: Dictionary
var selected := ""
var edge := -1
var pointer_down := false
var preview_from := ""
var preview_to := Vector2.ZERO
var preview_kind := ""
var snap := ""


func _ready() -> void:
	clip_contents = true
	resized.connect(queue_redraw)


func _scale() -> float:
	return maxf(0.01, minf((size.x - 20) / Paper.FIELD.size.x, (size.y - 20) / Paper.FIELD.size.y))


func _offset() -> Vector2:
	return size * 0.5 - Paper.FIELD.get_center() * _scale()


func _gui_input(event: InputEvent) -> void:
	var at: Vector2
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		at = (event.position - _offset()) / _scale()
		pointer_down = event.pressed
		if pointer_down and Paper.FIELD.has_point(at):
			pressed.emit(at.round())
		elif not pointer_down:
			released.emit(at.round())
		accept_event()
	elif event is InputEventMouseMotion and pointer_down:
		at = (event.position - _offset()) / _scale()
		moved.emit(at.clamp(Paper.FIELD.position + Vector2.ONE * 12, Paper.FIELD.end - Vector2.ONE * 12).round())


func _draw() -> void:
	draw_set_transform(_offset(), 0.0, Vector2.ONE * _scale())
	if board.is_empty():
		return
	if not board.guide.is_empty():
		draw_dashed_line(board.nodes[board.guide[0]].at, board.nodes[board.guide[1]].at,
			Paper.HAIRLINE, 2.0, 6.0)
	if board.has("place_hint") and board.free_junctions > 0:
		Paper.placement_hint(self, board.place_hint)
	var paths: Array = board.fixed.map(func(stroke: Array) -> PackedVector2Array: return Path.for_edge(board.nodes, stroke))
	var kinds: Array = board.fixed.map(func(stroke: Array) -> String: return stroke[2])
	var arrows := Notation.diagram_marks(board.nodes, board.fixed, paths, kinds, board, Paper.INK, 4.5)
	for i in board.fixed.size():
		var stroke: Array = board.fixed[i]
		if P.gluon(stroke[2]):
			if i == edge:
				draw_polyline(paths[i], Color(ACCENT, 0.25), 32.0, true)
			if arrows.gluons.has(i):
				var run: Dictionary = arrows.gluons[i]
				Notation.draw_gluon(self, run.path, run.kind, Paper.INK, 4.5)
		else:
			Notation.stroke(self, board.nodes[stroke[0]].at, board.nodes[stroke[1]].at,
				stroke[2], ACCENT if i == edge else Paper.INK, board, 7.0 if i == edge else 4.5, 8.0,
				Path.bend(stroke), 0.0, PackedVector2Array(), arrows.clips.get(i, []))
	Notation.draw_marks(self, arrows.marks)
	if board.has("hadrons"):
		var draft := Paper.Diagram.new(board)
		for i in board.hadrons.size():
			Paper.HadronInk.draw(self, board.nodes, board.hadrons[i], draft.analysis.bundles[i], false)
	if board.nodes.has(preview_from):
		Notation.gesture_stroke(self, board.nodes[preview_from].at, preview_to, preview_kind,
			Color(ACCENT, 0.68), board, 4.5, route(preview_from, preview_to, snap, preview_kind))
	for id: String in board.nodes:
		var node: Dictionary = board.nodes[id]
		var at: Vector2 = node.at
		var active := id in [selected, preview_from, snap]
		var ink := ACCENT if active else Paper.INK
		if active:
			draw_circle(at, 23, ACCENT, false, 2.6, true)
		if node.role == "terminal":
			Notation.terminal(self, at, node.kind, ink, Paper.PAPER, board)
		elif node.role == "port":
			draw_rect(Rect2(at - Vector2.ONE * 7, Vector2.ONE * 14), ink, false, 2.4)
		else:
			draw_circle(at, 7, ink, true, -1, true)


func route(from: String, to: Vector2, target: String, kind: String) -> float:
	var authored := Path.authored(board, from, target, kind)
	if not is_zero_approx(authored):
		return authored
	var paths: Array = board.fixed.map(func(stroke: Array) -> PackedVector2Array: return Path.for_edge(board.nodes, stroke))
	return Path.route(board.nodes[from].at, to, paths, Paper.FIELD.grow(-14.0))
