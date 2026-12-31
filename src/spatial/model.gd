extends Control
## Project fixed 3D points onto a drawing plane. Ink always faces the player.

const Structure := preload("res://src/spatial/structure.gd")
const Replay := preload("res://src/game/solution_replay.gd")
const Paper := preload("res://src/game/paper.gd")
const Sketch := preload("res://src/game/sketch_ink.gd")
const Notation := preload("res://src/game/notation.gd")
const Fade := preload("res://src/spatial/depth.gdshader")
const FIELD := Rect2(0, 81, 1120, 588)

var orbit := Vector2.ZERO
var zoom := 1.0
var pan := Vector2.ZERO
var axes := Basis.IDENTITY
var _projection := {}
var _pick_paths := {}
var draft: Structure
var settled := false
var frame := 0
var _pulse := 0.0
var _pulse_time := -1.0
var _open: Array[Node2D] = []
var ink := Node2D.new()
var highlights := Node2D.new()
var actors := Node2D.new()
var _replay: Replay
var _time := 0.0


func _ready() -> void:
	position = FIELD.position
	size = FIELD.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var paper := BackBufferCopy.new()
	paper.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(paper)
	add_child(ink)
	add_child(actors)
	add_child(highlights)
	highlights.position = -position
	actors.draw.connect(func():
		if _replay != null:
			_replay.draw(actors, _time))


func home() -> void:
	orbit = draft.board.orbit
	pan = Vector2.ZERO
	zoom = 1.0
	_update_camera()


func turn(motion: Vector2) -> void:
	orbit.x -= motion.x * 0.008
	orbit.y = clampf(orbit.y - motion.y * 0.008, -PI * 0.5, PI * 0.5)
	_update_camera()


func navigate(before: Vector2, after: Vector2, factor := 1.0) -> void:
	var previous := zoom
	zoom = clampf(zoom * factor, 0.48, 3.2)
	var center := FIELD.get_center()
	pan = after - center - (before - center - pan) * zoom / previous
	var reach := Vector2.ONE * 335 * zoom
	pan = pan.clamp(-reach, reach)
	_layout()


static func _basis(angles: Vector2) -> Basis:
	return (Basis(Vector3.UP, angles.x) * Basis(Vector3.RIGHT, angles.y)).transposed()


# Project a copy for the book. The original node positions also drive replay timing.
static func book_page(board: Dictionary) -> Dictionary:
	var page := board.duplicate(true)
	var camera := _basis(board.orbit)
	var bounds := Rect2()
	for node: Dictionary in page.nodes.values():
		var p: Vector3 = camera * node.xyz
		node.at = Vector2(p.x, -p.y)
		bounds = bounds.expand(node.at)
	var room := (Paper.FIELD.size - Vector2.ONE * 50) / bounds.size
	for node: Dictionary in page.nodes.values():
		node.at = Paper.FIELD.get_center() + (node.at - bounds.get_center()) * minf(room.x, room.y)
	return page


func _update_camera() -> void:
	axes = _basis(orbit)
	_project_nodes()
	_layout()
	_order()
	_redraw_ink()
	_project_tracks()


func _layout() -> void:
	ink.position = size * 0.5 + pan
	ink.scale = Vector2.ONE * zoom
	actors.transform = ink.transform
	highlights.queue_redraw()


func _project_nodes() -> void:
	_projection.clear()
	_pick_paths.clear()
	for id in draft.nodes:
		var point := axes * draft.point(id)
		_projection[id] = Vector3(point.x, -point.y, point.z)


func _xy(id: String) -> Vector2:
	var point: Vector3 = _projection[id]
	return Vector2(point.x, point.y)


func at(id: String) -> Vector2:
	return position + ink.transform * _xy(id)


func depth(id: String) -> float:
	return _projection[id].z


func opacity(id: String) -> float:
	return clampf(0.69 + depth(id) * 0.00155, 0.30, 1.0)


func pick(cursor: Vector2) -> String:
	if not FIELD.has_point(cursor):
		return ""
	var closest := ""
	var distance := maxf(26.0, 16.0 * zoom)
	var nearest_z := -INF
	for id in draft.nodes:
		if not draft.can_attach(id):
			continue
		var d := at(id).distance_to(cursor)
		var z := depth(id)
		if d < distance - 0.001 or (is_equal_approx(d, distance) and z > nearest_z):
			distance = d
			nearest_z = z
			closest = id
	return closest


func erase_at(cursor: Vector2) -> int:
	var local := ink.transform.affine_inverse() * (cursor - position)
	var closest := -1
	var best := INF
	var nearest_z := -INF
	for i in draft.strokes.size():
		var edge: Array = draft.strokes[i]
		var a := _xy(edge[0])
		var b := _xy(edge[1])
		if not _pick_paths.has(i):
			_pick_paths[i] = Notation.trace_path(a, b, edge[2], draft.board)
		var distance := sqrt(Structure.Path.distance_squared(local, _pick_paths[i])) * zoom
		if distance > maxf(20.0, 17.0 * zoom):
			continue
		var t := clampf((local - a).dot(b - a) / maxf(a.distance_squared_to(b), 0.001), 0.0, 1.0)
		var z := lerpf(depth(edge[0]), depth(edge[1]), t)
		# Only break subpixel ties by depth. The radius is for the finger, not occlusion.
		if distance < best - 0.5 or (absf(distance - best) <= 0.5 and z > nearest_z):
			best = distance
			nearest_z = z
			closest = i
	return closest


func build(drawing: Structure, solved: bool, faults: Paper.CheckFeedback = null) -> void:
	draft = drawing
	_project_nodes()
	settled = solved
	_replay = null
	actors.queue_redraw()
	_open.clear()
	for child in ink.get_children():
		child.free()
	for i in draft.edges.size():
		var edge: Array = draft.edges[i]
		var line := _layer()
		if faults != null and faults.dim_edges.has(i):
			line.self_modulate = Paper.UNREACHED
		line.set_meta("edge", edge)
		line.draw.connect(_stroke.bind(line, edge))
	for id in draft.nodes:
		var point := _layer()
		if faults != null and faults.dim_junctions.has(id):
			point.self_modulate = Paper.UNREACHED
		point.draw.connect(_point.bind(point, id))
		if draft.remaining(id) > 0:
			_open.append(point)
	_order()
	highlights.queue_redraw()


func _layer() -> Node2D:
	var layer := Node2D.new()
	var fade := ShaderMaterial.new()
	fade.shader = Fade
	layer.material = fade
	ink.add_child(layer)
	return layer


# Paint the far strokes first, keeping the point handles accessible above them.
func _order() -> void:
	var lines := ink.get_children().slice(0, draft.edges.size())
	lines.sort_custom(func(a, b): return _distance(a) < _distance(b))
	for i in lines.size():
		ink.move_child(lines[i], i)


func _distance(line: Node2D) -> float:
	var edge: Array = line.get_meta("edge")
	return depth(edge[0]) + depth(edge[1])


func _redraw_ink() -> void:
	for child in ink.get_children():
		child.queue_redraw()


func pulse(value: float, time: float) -> void:
	_pulse = value
	_pulse_time = time
	for layer in _open:
		layer.queue_redraw()


func wiggle(next: int) -> void:
	if not settled and frame != next:
		frame = next
		_redraw_ink()
		highlights.queue_redraw()


func _stroke(canvas: Node2D, edge: Array) -> void:
	var a := _xy(edge[0])
	var b := _xy(edge[1])
	var fade: ShaderMaterial = canvas.material
	fade.set_shader_parameter("start", a)
	fade.set_shader_parameter("axis", (b - a) / maxf(a.distance_squared_to(b), 0.001))
	fade.set_shader_parameter("opacity", Vector2(opacity(edge[0]), opacity(edge[1])))
	canvas.set_meta(Sketch.FRAME_KEY, frame)
	var marks := Notation.direction_marks(PackedVector2Array([a, b]), edge[2], Paper.INK,
		draft.board, Notation.STROKE_WIDTH)
	var clips := marks.map(func(mark): return mark.outline)
	for end in 2:
		var radius := 15.0 if draft.remaining(edge[end]) else 8.0
		clips.append(Notation._disk(a if end == 0 else b, radius))
	Notation.stroke(canvas, a, b, edge[2], Paper.INK, draft.board, Notation.STROKE_WIDTH,
		8.0, 0, 0, PackedVector2Array(), clips, not settled)
	Notation.draw_marks(canvas, marks, not settled)


func _point(canvas: Node2D, id: String) -> void:
	var p := _xy(id)
	canvas.set_meta(Sketch.FRAME_KEY, frame)
	canvas.material.set_shader_parameter("opacity", Vector2.ONE * opacity(id))
	Paper.point(canvas, p, draft.slots(id), false, _pulse, not settled, _pulse_time,
		id, draft.nodes[id].role == Paper.Board.JUNCTION)


func imprint(canvas: Node2D) -> void:
	canvas.draw_set_transform(position + ink.position, 0, ink.scale)
	canvas.set_meta(Sketch.FRAME_KEY, frame)
	for edge: Array in draft.edges:
		Notation.gesture_stroke(canvas, _xy(edge[0]), _xy(edge[1]), edge[2], Paper.INK,
			draft.board, Notation.STROKE_WIDTH, 0, 0, true)


# Timing is fixed on acceptance. Re-aim the paths when the player moves the camera.
func _project_tracks() -> void:
	if _replay == null:
		return
	for track in _replay.tracks:
		track.points = Notation.trace_path(_xy(track.from), _xy(track.to), track.kind, draft.board)
		track.measure()
	actors.queue_redraw()


func animate(replay: Replay, elapsed: float) -> void:
	if _replay != replay:
		_replay = replay
		_project_tracks()
	_time = replay.story_at(elapsed)
	for layer in ink.get_children():
		layer.material.set_shader_parameter("fade", replay.opacity(_time))
	actors.queue_redraw()
