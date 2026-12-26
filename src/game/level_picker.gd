extends PanelContainer
## A debug jump uses the campaign index and leaves completion tracking to the game.

signal level_selected(index: int)

const Chapters := preload("res://src/game/chapters.gd")
const Paper := preload("res://src/game/paper.gd")
const Ink := preload("res://src/game/editor_theme.gd")

var search: LineEdit
var levels: Tree
var open_button: Button
var _boards: Array
var _current := 0


func _ready() -> void:
	custom_minimum_size = Vector2(552, 568)
	position = (Paper.SIZE - custom_minimum_size) * 0.5
	z_index = 20
	theme = Ink.make()
	var frame := Ink.surface(Paper.PAPER, 22)
	frame.set_border_width_all(1)
	frame.border_color = Paper.WASH.lightened(0.22)
	frame.content_margin_top = 14
	frame.content_margin_bottom = 16
	add_theme_stylebox_override("panel", frame)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var title := Label.new()
	title.text = "Select level"
	title.add_theme_font_size_override("font_size", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(hide)
	header.add_child(close)

	search = LineEdit.new()
	search.placeholder_text = "Level number, name, or chapter"
	search.text_changed.connect(_filter)
	search.text_submitted.connect(func(_text: String): _choose())
	body.add_child(search)
	levels = Tree.new()
	levels.hide_root = true
	levels.size_flags_vertical = Control.SIZE_EXPAND_FILL
	levels.add_theme_constant_override("v_separation", 6)
	levels.add_theme_stylebox_override("panel", Ink.surface(Paper.PAPER.darkened(0.12)))
	levels.add_theme_stylebox_override("selected", Ink.surface(Paper.WASH))
	levels.add_theme_stylebox_override("selected_focus", Ink.surface(Paper.WASH))
	levels.item_selected.connect(func(): open_button.disabled = false)
	levels.item_activated.connect(_choose)
	body.add_child(levels)
	open_button = Button.new()
	open_button.text = "Open level"
	open_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	open_button.pressed.connect(_choose)
	body.add_child(open_button)


func open_levels(boards: Array, current: int) -> void:
	_boards = boards
	_current = current
	search.text = ""
	show()
	_filter("")
	search.grab_focus()


func _filter(query: String) -> void:
	var needle := query.strip_edges().to_lower()
	levels.clear()
	var root := levels.create_item()
	var group: TreeItem
	var choice: TreeItem
	var previous_chapter := -1
	for i in _boards.size():
		var board: Dictionary = _boards[i]
		var chapter: int = board.chapter
		var chapter_name: String = Chapters.titles[chapter]
		var id: String = board.id
		var label := id.substr(id.find("-") + 1).replace("-", " ").capitalize()
		if needle.is_valid_int():
			if i + 1 != int(needle):
				continue
		elif not needle.is_empty() and needle not in (label + " " + chapter_name).to_lower():
			continue
		if chapter != previous_chapter:
			group = levels.create_item(root)
			group.set_text(0, chapter_name)
			group.set_custom_color(0, Paper.MUTED)
			group.set_selectable(0, false)
			previous_chapter = chapter
		var row := levels.create_item(group)
		row.set_text(0, "%02d  ·  %s" % [i + 1, label])
		row.set_metadata(0, i)
		if choice == null or i == _current:
			choice = row
	open_button.disabled = choice == null
	if choice != null:
		choice.select(0)
		levels.scroll_to_item(choice, true)


func _choose() -> void:
	var choice := levels.get_selected()
	if choice != null:
		var index: int = choice.get_metadata(0)
		hide()
		level_selected.emit(index)
