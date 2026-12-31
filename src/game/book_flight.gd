extends Node2D
## Keep the miniature and the receiving book bright while the page below fades.

const Paper := preload("res://src/game/paper.gd")
const Chamber := preload("res://src/game/cloud_chamber.gd")
const ARRIVAL := 0.72
const DURATION := ARRIVAL + 0.36

var _thumbnail := Node2D.new()
var _book := Node2D.new()
var _draft: Paper.Diagram
var _phase := 0.0
var _origin := Vector2.ZERO
var _arrived := false


func _ready() -> void:
	add_child(_thumbnail)
	_thumbnail.draw.connect(_draw_thumbnail)
	add_child(_book)
	_book.position = Paper.BOOK.get_center()
	_book.draw.connect(Paper.book_icon.bind(_book, Vector2.ZERO))
	hide()


func _draw_thumbnail() -> void:
	_thumbnail.draw_set_transform(-_origin)
	Paper.diagram(_thumbnail, _draft, "", "", Vector2.ZERO, "", "", false, true, -1, _phase)


func launch(draft: Paper.Diagram, phase: float) -> void:
	_draft = draft
	_phase = phase
	var bounds := Rect2(draft.nodes.values().front().at, Vector2.ZERO)
	for path in draft.centerlines:
		for point in path:
			bounds = bounds.expand(point)
	_origin = bounds.get_center()
	_arrived = false
	_thumbnail.queue_redraw()
	_thumbnail.visible = true
	_thumbnail.modulate.a = 0.0
	_book.scale = Vector2.ONE
	_book.modulate.a = 1.0
	show()


func seek(seconds: float, chamber: Chamber) -> void:
	if not visible:
		return
	var target := _book.position
	if seconds < ARRIVAL:
		var t := smoothstep(0.12, ARRIVAL, seconds)
		var lift := _origin + Vector2(80, -190)
		_thumbnail.position = _origin.bezier_interpolate(lift, target + Vector2(-140, 4), target, t)
		_thumbnail.scale = Vector2.ONE * lerpf(0.39, 0.04, t * t)
		_thumbnail.modulate.a = smoothstep(0.04, 0.18, seconds) * (1.0 - smoothstep(0.94, 1.0, t))
		return
	if not _arrived:
		_arrived = true
		_thumbnail.hide()
		chamber.dissolve_ink(Paper.book_icon.bind(target, 60.0))
		chamber.puff(target, 1.1)
		chamber.puff(target, 1.9)
		chamber.disturb(chamber.to_local(to_global(target)))
	var pulse := minf(1.0, (seconds - ARRIVAL) / (DURATION - ARRIVAL))
	_book.scale = Vector2.ONE * (1.0 + 0.48 * sin(PI * sqrt(pulse)))
	_book.modulate.a = 1.0 - smoothstep(0.52, 1.0, pulse)
	if seconds >= DURATION:
		hide()
		_draft = null
