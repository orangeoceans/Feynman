extends Control

signal stanza_shown(label: Label, clip: Rect2)

const Paper := preload("res://src/game/paper.gd")
const Type := preload("res://src/game/document_type.gd")
const Content := preload("res://src/game/content.gd")
const Backdrop := preload("res://src/game/poem_backdrop.gd")
const ALIGN := {"left": HORIZONTAL_ALIGNMENT_LEFT, "center": HORIZONTAL_ALIGNMENT_CENTER,
	"right": HORIZONTAL_ALIGNMENT_RIGHT}
const TEXT_AREA := Rect2(147, 76, 826, 512)

var stanzas: Array[Dictionary] = []
var stanza_spacing: int
var fade_out_seconds: float
var has_next: bool:
	get: return revealed < stanzas.size()
var next_delay: float:
	get: return stanzas[revealed].delay_seconds if has_next else 0.0
var scroll := ScrollContainer.new()
var backdrop := Backdrop.new()
var poetry := VBoxContainer.new()
var revealed: int:
	get:
		return poetry.get_child_count()
var _touch := -1
var _touch_offset := 0.0


func _init(data: Dictionary = Content.read("poem")) -> void:
	stanza_spacing = int(data.stanza_spacing)
	fade_out_seconds = data.fade_out_seconds
	for entry: Dictionary in data.stanzas:
		var stanza: Dictionary = data.defaults.merged(entry.get("display", {}), true)
		stanza.text = "\n".join(entry.lines)
		stanzas.append(stanza)


func _ready() -> void:
	size = Paper.SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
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
	poetry.add_theme_constant_override("separation", stanza_spacing)
	margin.add_child(poetry)
	reveal(false)


func present(animate := true) -> void:
	_touch = -1
	backdrop.scatter(TEXT_AREA, animate)
	show()
	await get_tree().process_frame
	scroll.scroll_vertical = ceili(scroll.get_v_scroll_bar().max_value)


func reveal(animate: bool) -> void:
	if not has_next:
		return
	var section := stanzas[revealed]
	var fonts := {"italic": Type.italic, "roman": Type.roman, "mono": Type.mono}
	var stanza := Label.new()
	stanza.text = section.text
	stanza.horizontal_alignment = ALIGN[section.align]
	stanza.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stanza.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stanza.add_theme_font_override("font", fonts[section.font])
	stanza.add_theme_font_size_override("font_size", int(section.font_size))
	stanza.add_theme_color_override("font_color", Paper.INK)
	stanza.add_theme_constant_override("line_spacing", int(section.line_spacing))
	var bar := scroll.get_v_scroll_bar()
	var previous_scroll := scroll.scroll_vertical
	var follow := is_visible_in_tree() and bar.value >= bar.max_value - bar.page - 2.0
	poetry.add_child(stanza)
	if animate and section.fade_in_seconds > 0.0:
		stanza.modulate.a = 0.0
		stanza.create_tween().tween_property(stanza, "modulate:a", 1.0, section.fade_in_seconds).set_trans(Tween.TRANS_SINE)
	var vapor: bool = animate and section.vapor
	if not follow and not vapor:
		return
	# Wrapping and scroll limits settle on the next layout pass.
	await get_tree().process_frame
	if follow and _touch < 0 and scroll.scroll_vertical >= previous_scroll - 2:
		scroll.scroll_vertical = ceili(bar.max_value)
	if vapor:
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
