extends Node2D
## Composite the inactive strokes and badges before applying opacity once.

const Paper := preload("res://src/game/paper.gd")

var _board: Dictionary
var _active := ""
var _inactive := Node2D.new()


func _ready() -> void:
	var group := CanvasGroup.new()
	group.self_modulate = Paper.MUTED
	add_child(group)
	group.add_child(_inactive)
	_inactive.draw.connect(_draw_inactive)
	hide()


func present(board: Dictionary, brush: String, erasing: bool, offset: Vector2) -> void:
	position = offset
	show()
	var active := "" if erasing else brush
	if is_same(board, _board) and active == _active:
		return
	_board = board
	_active = active
	queue_redraw()
	_inactive.queue_redraw()


func _draw() -> void:
	Paper.palette_controls(self, _board, _active)


func _draw_inactive() -> void:
	Paper.inactive_tools(_inactive, _board, _active, Paper.INK)
