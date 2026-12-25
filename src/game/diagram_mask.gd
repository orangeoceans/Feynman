extends SubViewport
## Rasterize newly placed lines or an entire diagram once, at density resolution.

const Diagram := preload("res://src/game/diagram.gd")
const Notation := preload("res://src/game/notation.gd")
const Paper := preload("res://src/game/paper.gd")
const Path := preload("res://src/game/stroke_path.gd")

## The velocity pass reads the last deposit, independently of newly queued ink.
var dispersing := false
var _ink := Node2D.new()
var _material := ShaderMaterial.new()
var _lines: Array[Callable] = []
var _impression: Callable
var _impression_strength := 0.0
var _outgoing := false


func _init() -> void:
	disable_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_ink)
	_material.shader = preload("res://src/game/diagram_ink.gdshader")


func layer() -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = get_texture()
	sprite.centered = false
	sprite.visible = false
	sprite.material = _material
	return sprite


func resize(grid: Vector2i, extent: Vector2, layout: Transform2D) -> void:
	size = grid
	_ink.transform = layout
	_material.set_shader_parameter("pixel", Vector2.ONE / extent)


func place(draft: Diagram, offset: Vector2) -> void:
	# Capture the accepted edge now. More inputs can arrive before the next mist step.
	var index := draft.edges.size() - 1
	var edge: Array = draft.edges[index]
	_lines.append(Notation.stroke.bind(_ink, draft.nodes[edge[0]].at + offset, draft.nodes[edge[1]].at + offset,
		draft.stroke_kind(index), Paper.INK, draft.board, Notation.STROKE_WIDTH, 8.0, Path.bend(edge)))


func imprint(draft: Diagram, strength: float, outgoing := false, offset := Vector2.ZERO,
		settled := true, sketch_frame := -1) -> void:
	impress(_draw_diagram.bind(draft, offset, settled, sketch_frame), strength, outgoing)


func impress(draw_ink: Callable, strength: float, outgoing: bool) -> void:
	_lines.clear()
	_impression = draw_ink
	_impression_strength = strength
	_outgoing = outgoing


func clear_pending() -> void:
	_lines.clear()
	_impression = Callable()


func deposit(target: Sprite2D, line_strength: float) -> void:
	var whole := _impression.is_valid()
	var strength := _impression_strength if whole else line_strength
	target.visible = strength > 0.0 and (whole or not _lines.is_empty())
	dispersing = target.visible and whole and _outgoing
	if not target.visible:
		clear_pending()
		return
	target.modulate.a = strength
	_material.set_shader_parameter("disperse", dispersing)
	# Take only this step's commands. The mask stays idle between placements.
	_ink.draw.connect(_draw_mask.bind(_lines, _impression), CONNECT_ONE_SHOT)
	_lines = []
	_impression = Callable()
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_ink.queue_redraw()


func _draw_mask(lines: Array[Callable], impression: Callable) -> void:
	if impression.is_valid():
		impression.call(_ink)
	for line in lines:
		line.call()


func _draw_diagram(canvas: Node2D, draft: Diagram, offset: Vector2, settled: bool, sketch_frame: int) -> void:
	canvas.draw_set_transform(offset)
	Paper.diagram(canvas, draft, "", "", Vector2.ZERO, "", "", false, settled, -1,
		0.0, maxi(0, sketch_frame), sketch_frame >= 0)
	canvas.draw_set_transform(Vector2.ZERO)
