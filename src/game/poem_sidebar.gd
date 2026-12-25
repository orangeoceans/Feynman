extends Control

signal stanza_shown(label: Label, clip: Rect2)

const Paper := preload("res://src/game/paper.gd")
const Handwriting := preload("res://assets/fonts/feynman-handwriting.ttf")
const InkWiggle := preload("res://src/game/handwriting.gdshader")
const WIDTH := 440
const SOURCE := "res://assets/poem/feynman.txt"
const TEXT_AREA := Rect2(50, 55, 390, 669)

var sections := PackedStringArray()
var revealed := 0
var instant := false
var scroll: ScrollContainer
var poetry: VBoxContainer
var touch_index := -1
var touch_offset := 0.0
var _ink_material := ShaderMaterial.new()


func _ready() -> void:
	_ink_material.shader = InkWiggle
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
	track.bg_color = Color.TRANSPARENT
	track.content_margin_left = 2.0
	track.content_margin_right = 2.0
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
	margin.add_theme_constant_override("margin_right", 10)
	scroll.add_child(margin)
	poetry = VBoxContainer.new()
	poetry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poetry.alignment = BoxContainer.ALIGNMENT_END
	poetry.add_theme_constant_override("separation", 23)
	margin.add_child(poetry)


func reveal(count: int, animate := true) -> void:
	var limit := mini(count, sections.size())
	if limit <= revealed:
		return
	var bar := scroll.get_v_scroll_bar()
	var at_end := bar.value >= bar.max_value - bar.page - 8.0
	var first := revealed
	for i in range(revealed, limit):
		var stanza := Label.new()
		stanza.text = sections[i]
		stanza.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stanza.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stanza.material = _ink_material
		stanza.add_theme_font_override("font", Handwriting)
		stanza.add_theme_font_size_override("font_size", 19)
		stanza.add_theme_color_override("font_color", Paper.INK)
		stanza.add_theme_constant_override("line_spacing", 4)
		poetry.add_child(stanza)
		if i == limit - 1 and animate and not instant:
			stanza.modulate.a = 0.0
			stanza.create_tween().tween_property(stanza, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	revealed = limit
	_finish_reveal.call_deferred(first, limit, at_end)


func set_ink_frame(frame: int) -> void:
	_ink_material.set_shader_parameter("alternate", frame == 1)


func _finish_reveal(first: int, limit: int, at_end: bool) -> void:
	# Wait for wrapping and automatic scrolling before locating the new ink.
	await get_tree().process_frame
	if at_end and touch_index < 0:
		scroll.scroll_vertical = ceili(scroll.get_v_scroll_bar().max_value)
	await get_tree().process_frame
	for i in range(first, limit):
		stanza_shown.emit(poetry.get_child(i), scroll.get_global_rect())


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
