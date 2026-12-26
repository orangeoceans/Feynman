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
var _impressions: Array[Dictionary] = []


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
		settled := true, after_pending := false) -> void:
	impress(_draw_diagram.bind(draft, offset, settled), strength, outgoing, after_pending)


func impress(draw_ink: Callable, strength: float, outgoing: bool, after_pending := false) -> void:
	_lines.clear()
	if not after_pending:
		_impressions.clear()
	_impressions.append({"draw": draw_ink, "strength": strength, "outgoing": outgoing})


func clear_pending() -> void:
	_lines.clear()
	_impressions.clear()


func deposit(target: Sprite2D, line_strength: float) -> void:
	var impression: Dictionary = _impressions.pop_front() if not _impressions.is_empty() else {}
	var strength: float = impression.get("strength", line_strength)
	target.visible = strength > 0.0 and (not impression.is_empty() or not _lines.is_empty())
	dispersing = target.visible and impression.get("outgoing", false)
	if not target.visible:
		_lines.clear()
		return
	target.modulate.a = strength
	_material.set_shader_parameter("disperse", dispersing)
	# Take only this step's commands. The mask stays idle between placements.
	_ink.draw.connect(_draw_mask.bind(_lines, impression.get("draw", Callable())), CONNECT_ONE_SHOT)
	_lines = []
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_ink.queue_redraw()


func _draw_mask(lines: Array[Callable], impression: Callable) -> void:
	if impression.is_valid():
		impression.call(_ink)
	for line in lines:
		line.call()


func _draw_diagram(canvas: Node2D, draft: Diagram, offset: Vector2, settled: bool) -> void:
	canvas.draw_set_transform(offset)
	Paper.diagram(canvas, draft, "", "", Vector2.ZERO, "", "", false, settled, -1,
		0.0, 0, false)
	canvas.draw_set_transform(Vector2.ZERO)
