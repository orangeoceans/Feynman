extends Node2D
## Retain static canvas commands across pointer motion and animation. Rebuild
## only for a new drawing, an edit, or the change from sketch to clean ink.

const Paper := preload("res://src/game/paper.gd")
const Strip := preload("res://src/game/gluon_strip.gdshader")
const Sketch := preload("res://src/game/sketch_ink.gd")

var _draft: Paper.Diagram
var _revision := -1
var _settled := false
var _frame := -1
var _phase := 0.0
var _frames: Array[Node2D] = []
var _weak := Node2D.new()
var _waves: Array = []
var _strips: Array[Node2D] = []


func _ready() -> void:
	hide()
	z_index = -1
	# The ends of the scrolling W strokes tuck under the badges in the static frames.
	add_child(_weak)
	_weak.draw.connect(_draw_waves)
	for i in 2:
		var layer := Node2D.new()
		_frames.append(layer)
		add_child(layer)
		layer.draw.connect(_draw_frame.bind(layer, i))


func present(draft: Paper.Diagram, settled: bool, frame: int, phase: float) -> void:
	var changed := _draft != draft or _revision != draft.revision or _settled != settled
	if changed:
		_draft = draft
		_revision = draft.revision
		_settled = settled
		_rebuild()
	frame = 0 if settled else frame
	if changed or frame != _frame:
		_frame = frame
		# Hiding a CanvasItem invalidates its draw commands on the next show.
		_frames[frame].self_modulate.a = 1.0
		_frames[1 - frame].self_modulate.a = 0.0
		for layer in _strips:
			layer.material.set_shader_parameter("frame", -1.0 if settled else float(frame))
		_weak.set_meta(Sketch.FRAME_KEY, frame)
		_weak.queue_redraw()
	animate(phase)


func animate(phase: float) -> void:
	if phase == _phase:
		return
	_phase = phase
	for layer in _strips:
		layer.material.set_shader_parameter("phase", phase)
	if not _waves.is_empty():
		_weak.queue_redraw()


func _rebuild() -> void:
	_phase = -1.0
	for i in _frames.size():
		_frames[i].visible = i == 0 or not _settled
		_frames[i].queue_redraw()
	for layer in _strips:
		layer.free()
	_strips.clear()
	_waves.clear()
	for line: Dictionary in Paper.ink_plan(_draft, _settled).animated:
		if not line.has("gluon"):
			_waves.append(line)
		elif not line.gluon.is_empty():
			_add_strip(line.gluon)


func _draw_frame(layer: Node2D, index: int) -> void:
	layer.set_meta(Sketch.FRAME_KEY, index)
	Paper.draw_edges(layer, _draft, _settled, not _settled, 0.0, true)


func _draw_waves() -> void:
	for line: Dictionary in _waves:
		Paper.draw_line_ink(_weak, _draft, line, _phase, not _settled)


func _add_strip(shape: Dictionary) -> void:
	var material := ShaderMaterial.new()
	material.shader = Strip
	material.set_shader_parameter("dimensions", Vector4(shape.length, shape.inset, shape.pitch, shape.reach))
	material.set_shader_parameter("weight", shape.weight)
	material.set_shader_parameter("atlas", Sketch.ATLAS)
	for i in 2:
		var name_prefix := "first" if i == 0 else "second"
		var badge: Dictionary = shape.badges[i]
		var center: Vector2 = badge.center
		material.set_shader_parameter(name_prefix + "_badge", Vector3(center.x, center.y, badge.radius + shape.weight * 0.5))
		material.set_shader_parameter(name_prefix + "_color", badge.ink)
	var layer := Node2D.new()
	layer.material = material
	layer.draw.connect(_draw_strip.bind(layer, shape))
	_strips.append(layer)
	add_child(layer)


# Both colors share the same mesh, so their seam stays closed around bends.
func _draw_strip(layer: Node2D, shape: Dictionary) -> void:
	var path: PackedVector2Array = shape.path
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var extent: float = shape.reach + shape.weight
	for i in path.size():
		var side := path[maxi(0, i - 1)].direction_to(path[mini(i + 1, path.size() - 1)]).orthogonal()
		for sign_y in [-1.0, 1.0]:
			points.append(path[i] + side * extent * sign_y)
			uv.append(Vector2(shape.lengths[i], extent * sign_y))
		if i + 1 < path.size():
			var k := 2 * i
			indices.append_array([k, k + 1, k + 2, k + 2, k + 1, k + 3])
	RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(), indices, points,
		PackedColorArray([Color.WHITE]), uv)
