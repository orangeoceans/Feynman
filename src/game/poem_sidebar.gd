extends Control

const Paper := preload("res://src/game/paper.gd")
const Type := preload("res://src/game/document_type.gd")
const WIDTH := 440
const SOURCE := "res://assets/poem/feynman.txt"
const TEXT_AREA := Rect2(55, 55, 346, 734)
const FADE_HEIGHT := 72.0

var sections := PackedStringArray()
var revealed := 0
var instant := false
var scroll: ScrollContainer
var poetry: VBoxContainer
var touch_index := -1
var touch_offset := 0.0


func _ready() -> void:
	size = Vector2(WIDTH, Paper.SIZE.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sections = FileAccess.get_file_as_string(SOURCE).strip_edges().split("\n\n", false)
	scroll = ScrollContainer.new()
	scroll.position = TEXT_AREA.position
	scroll.size = TEXT_AREA.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_force_pass_scroll_events = false
	scroll.gui_input.connect(_scroll_touch)
	add_child(scroll)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(Paper.HAIRLINE, 0.48)
	track.content_margin_left = 4.0
	track.content_margin_right = 4.0
	track.set_corner_radius_all(4)
	var thumb := track.duplicate() as StyleBoxFlat
	thumb.bg_color = Paper.MUTED
	var bar := scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, thumb)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 16)
	scroll.add_child(margin)
	poetry = VBoxContainer.new()
	poetry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poetry.alignment = BoxContainer.ALIGNMENT_END
	poetry.add_theme_constant_override("separation", 23)
	margin.add_child(poetry)
	_add_edge_fade()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Paper.SHELL)
	var page := Rect2(24, Paper.CARD.position.y, WIDTH - 34, Paper.CARD.size.y)
	draw_rect(Rect2(page.position + Vector2(0, 3), page.size), Paper.SHADOW)
	draw_rect(page, Paper.PAPER)
	draw_rect(page, Paper.HAIRLINE, false, 1)


func reveal(count: int, animate := true) -> void:
	var limit := mini(count, sections.size())
	if limit <= revealed:
		return
	var bar := scroll.get_v_scroll_bar()
	var at_end := bar.value >= bar.max_value - bar.page - 8.0
	for i in range(revealed, limit):
		var stanza := Label.new()
		stanza.text = sections[i]
		stanza.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stanza.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stanza.add_theme_font_override("font", Type.roman)
		stanza.add_theme_font_size_override("font_size", 22)
		stanza.add_theme_color_override("font_color", Paper.INK)
		stanza.add_theme_constant_override("line_spacing", 4)
		poetry.add_child(stanza)
		if i == limit - 1 and animate and not instant:
			stanza.modulate.a = 0.0
			stanza.create_tween().tween_property(stanza, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	revealed = limit
	if at_end:
		_scroll_to_end.call_deferred()


func _scroll_to_end() -> void:
	await get_tree().process_frame
	if touch_index < 0:
		scroll.scroll_vertical = ceili(scroll.get_v_scroll_bar().max_value)


func _add_edge_fade() -> void:
	var edge := Gradient.new()
	edge.colors = PackedColorArray([Color(Paper.PAPER, 0.5), Color(Paper.PAPER, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = edge
	texture.fill_to = Vector2(0.0, 1.0)
	texture.width = 1
	texture.height = int(FADE_HEIGHT)
	var fade := TextureRect.new()
	fade.position = TEXT_AREA.position
	fade.size = Vector2(TEXT_AREA.size.x - 15, FADE_HEIGHT)
	fade.texture = texture
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)


func _scroll_touch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_index < 0:
			touch_index = event.index
			touch_offset = scroll.scroll_vertical
		elif event.index == touch_index:
			touch_index = -1
	elif event is InputEventScreenDrag and event.index == touch_index:
		var bar := scroll.get_v_scroll_bar()
		touch_offset = clampf(touch_offset - event.relative.y, 0.0, maxf(0.0, bar.max_value - bar.page))
		scroll.scroll_vertical = roundi(touch_offset)
