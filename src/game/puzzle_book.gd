extends PanelContainer
## The campaign's starting boards and the player's accepted drawings.

signal level_selected(index: int)

const Paper := preload("res://src/game/paper.gd")
const Diagram := preload("res://src/game/diagram.gd")
const Ink := preload("res://src/game/editor_theme.gd")
const Icons := preload("res://src/game/action_icons.gd")
const NUMBER_WIDTH := 62

var _boards: Array
var _starts: Array[int]
var _solutions: Dictionary
var _unlocked: Callable
var _current := 0
var _chapter: OptionButton
var _scroll: ScrollContainer
var rows: VBoxContainer


func _ready() -> void:
	position = Vector2(69, 33)
	size = Vector2(982, 764)
	z_index = 20
	theme = Ink.make()
	var frame := Ink.surface(Color.TRANSPARENT, 20)
	frame.content_margin_top = 16
	frame.content_margin_bottom = 14
	add_theme_stylebox_override("panel", frame)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	_chapter = OptionButton.new()
	_chapter.custom_minimum_size = Vector2(270, 48)
	for chapter: String in Paper.SECTIONS:
		_chapter.add_item(chapter)
	_chapter.item_selected.connect(_show_chapter)
	header.add_child(_chapter)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(74, 48)
	close.pressed.connect(hide)
	header.add_child(close)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 8)
	_scroll.add_child(rows)


func open_levels(boards: Array, starts: Array[int], solutions: Dictionary, current: int, unlocked: Callable) -> void:
	_boards = boards
	_starts = starts
	_solutions = solutions
	_current = current
	_unlocked = unlocked
	_chapter.select(_boards[current].chapter)
	show()
	_show_chapter(_chapter.selected)
	_chapter.grab_focus()


func _show_chapter(chapter: int) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0
	for index in range(_starts[chapter], _starts[chapter + 1]):
		var row := _level_row(index, chapter)
		rows.add_child(row)
		if index == _current:
			_scroll_to.call_deferred(row)


func _scroll_to(row: Control) -> void:
	if is_instance_valid(row) and _scroll.is_ancestor_of(row):
		_scroll.ensure_control_visible(row)


func _level_row(index: int, chapter: int) -> Button:
	var board: Dictionary = _boards[index]
	var allowed: bool = _unlocked.call(index)
	var row := Button.new()
	row.custom_minimum_size.y = 148
	row.disabled = not allowed
	row.pressed.connect(_choose.bind(index))
	if index == _current:
		var current := Ink.surface(Color.TRANSPARENT, 0)
		current.set_border_width_all(1)
		current.border_color = Paper.HAIRLINE
		row.add_theme_stylebox_override("normal", current)

	var label := _label("%d.%d" % [chapter + 1, index - _starts[chapter] + 1])
	label.add_theme_font_size_override("font_size", 28)
	label.custom_minimum_size.x = NUMBER_WIDTH
	var content := HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 12)
	row.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 14
	content.offset_right = -12
	content.offset_top = 10
	content.offset_bottom = -10

	content.add_child(label)
	if allowed:
		var solution: Diagram = _solutions.get(index)
		content.add_child(_thumbnail(Diagram.new(board), false))
		content.add_child(_arrow(solution != null))
		content.add_child(_thumbnail(solution, true))
	else:
		var locked := _label("Locked")
		locked.modulate = Paper.MUTED
		content.add_child(locked)
	return row


func _choose(index: int) -> void:
	if _unlocked.call(index):
		hide()
		level_selected.emit(index)


func _arrow(has_solution: bool) -> Control:
	var arrow := Control.new()
	arrow.custom_minimum_size.x = 45
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if has_solution:
		arrow.resized.connect(arrow.queue_redraw)
		arrow.draw.connect(func():
			Icons.paint(arrow, arrow.size * 0.5, Icons.Glyph.ARROW, Paper.MUTED, 31.0))
	return arrow


func _thumbnail(draft: Diagram, settled: bool) -> Control:
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if draft == null:
		return area
	var ink := Node2D.new()
	area.add_child(ink)
	area.resized.connect(ink.queue_redraw)
	ink.draw.connect(func():
		var room := (area.size - Vector2(18, 14)) / Paper.FIELD.size
		var zoom := minf(room.x, room.y)
		if zoom <= 0.0:
			return
		ink.draw_set_transform(area.size * 0.5 - Paper.FIELD.get_center() * zoom, 0.0, Vector2.ONE * zoom)
		Paper.diagram(ink, draft, "", "", Vector2.ZERO, "", "", false, settled, -1, 0.0, 0, false))
	return area


func _label(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
