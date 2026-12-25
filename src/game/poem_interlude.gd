extends Control

signal stanza_shown(label: Label, clip: Rect2)

const Paper := preload("res://src/game/paper.gd")
const Type := preload("res://src/game/document_type.gd")
const SOURCE := "res://assets/poem/feynman.txt"
const TEXT_AREA := Rect2(147, 76, 826, 512)

var sections := FileAccess.get_file_as_string(SOURCE).strip_edges().split("\n\n", false)
var scroll := ScrollContainer.new()
var poetry := VBoxContainer.new()
var revealed: int:
	get:
		return poetry.get_child_count()
var _touch := -1
var _touch_offset := 0.0


func _ready() -> void:
	size = Paper.SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.position = TEXT_AREA.position
	scroll.size = TEXT_AREA.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.gui_input.connect(_scroll_touch)
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 16)
	scroll.add_child(margin)
	poetry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poetry.alignment = BoxContainer.ALIGNMENT_CENTER
	poetry.add_theme_constant_override("separation", 24)
	margin.add_child(poetry)
	reveal(false)


func present() -> void:
	_touch = -1
	show()
	await get_tree().process_frame
	scroll.scroll_vertical = ceili(scroll.get_v_scroll_bar().max_value)


func reveal(animate: bool) -> void:
	if revealed >= sections.size():
		return
	var stanza := Label.new()
	stanza.text = sections[revealed]
	stanza.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stanza.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stanza.add_theme_font_override("font", Type.italic)
	stanza.add_theme_font_size_override("font_size", 27)
	stanza.add_theme_color_override("font_color", Paper.INK)
	stanza.add_theme_constant_override("line_spacing", 4)
	var bar := scroll.get_v_scroll_bar()
	var previous_scroll := scroll.scroll_vertical
	var follow := is_visible_in_tree() and bar.value >= bar.max_value - bar.page - 2.0
	stanza.modulate.a = 0.0 if animate else 1.0
	poetry.add_child(stanza)
	if animate:
		stanza.create_tween().tween_property(stanza, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	if not follow and not animate:
		return
	# Wrapping and scroll limits settle on the next layout pass.
	await get_tree().process_frame
	if follow and _touch < 0 and scroll.scroll_vertical >= previous_scroll - 2:
		scroll.scroll_vertical = ceili(bar.max_value)
	if animate:
		await get_tree().process_frame
		stanza_shown.emit(stanza, scroll.get_global_rect())


func _scroll_touch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch < 0:
			_touch = event.index
			_touch_offset = scroll.scroll_vertical
		elif event.index == _touch:
			_touch = -1
	elif event is InputEventScreenDrag and event.index == _touch:
		var bar := scroll.get_v_scroll_bar()
		_touch_offset = clampf(_touch_offset - event.relative.y, 0.0, maxf(0.0, bar.max_value - bar.page))
		scroll.scroll_vertical = roundi(_touch_offset)
