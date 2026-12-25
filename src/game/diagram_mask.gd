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
var _solution: Diagram
var _solution_strength := 0.0
var _offset := Vector2.ZERO
var _settled := true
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
	_material.set_shader_parameter("spread", Vector2.ONE * 2.8 / extent)


func place(draft: Diagram, offset: Vector2) -> void:
	# Capture the accepted edge now. More inputs can arrive before the next mist step.
	var index := draft.edges.size() - 1
	var edge: Array = draft.edges[index]
	_lines.append(Notation.stroke.bind(_ink, draft.nodes[edge[0]].at + offset, draft.nodes[edge[1]].at + offset,
		draft.stroke_kind(index), Paper.INK, draft.board, Notation.STROKE_WIDTH, 8.0, Path.bend(edge)))


func imprint(draft: Diagram, strength: float, outgoing := false, offset := Vector2.ZERO, settled := true) -> void:
	_lines.clear()
	_solution = draft
	_solution_strength = strength
	_outgoing = outgoing
	_offset = offset
	_settled = settled


func clear_pending() -> void:
	_lines.clear()
	_solution = null


func deposit(target: Sprite2D, line_strength: float) -> void:
	var strength := _solution_strength if _solution != null else line_strength
	target.visible = strength > 0.0 and (_solution != null or not _lines.is_empty())
	dispersing = target.visible and _solution != null and _outgoing
	if not target.visible:
		clear_pending()
		return
	target.modulate.a = strength
	_material.set_shader_parameter("disperse", dispersing)
	# Take only this step's commands. The mask stays idle between placements.
	_ink.draw.connect(_draw_mask.bind(_lines, _solution, _offset, _settled), CONNECT_ONE_SHOT)
	_lines = []
	_solution = null
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_ink.queue_redraw()


func _draw_mask(lines: Array[Callable], solution: Diagram, offset: Vector2, settled: bool) -> void:
	if solution != null:
		_ink.draw_set_transform(offset)
		Paper.diagram(_ink, solution, "", "", Vector2.ZERO, "", "", false, settled, -1, 0.0, 0, false)
		_ink.draw_set_transform(Vector2.ZERO)
	for line in lines:
		line.call()
