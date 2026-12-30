extends RefCounted
## Forward the normal text drawing and collect only new ink for the next mist step.

var canvas: Node2D
var enabled := true
var pending: Array[Callable] = []
var _previous_offset := Vector2.ZERO
var _previous := {}
var _current := {}


# Each density target keeps its own draw list. Hide it before reusing that target
# so a stamp never gets printed on subsequent frames.
class Layer extends Node2D:
	var _commands: Array[Callable] = []

	func _init() -> void:
		var additive := ShaderMaterial.new()
		additive.shader = preload("res://src/game/lettering.gdshader")
		material = additive
		visible = false

	func submit(commands: Array[Callable], strength: float, previous_offset: Vector2) -> void:
		_commands = commands
		visible = not commands.is_empty() and strength > 0.0
		if visible:
			modulate.a = strength
			material.set_shader_parameter("previous_offset", previous_offset)
			queue_redraw()

	func _draw() -> void:
		# Spread the dose over a soft footprint just beyond the visible strokes.
		for offset in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_set_transform(offset * 1.6)
			var tint := Color(Color.RED, 0.4 if offset == Vector2.ZERO else 0.15)
			for command in _commands:
				command.call(self, tint)


func deposit(layer: Layer, strength: float) -> void:
	layer.submit(pending, strength, _previous_offset)
	if not pending.is_empty():
		pending = []
	_previous_offset = Vector2.ZERO


func begin_draw() -> void:
	_previous = _current
	_current = {}


func line(slot: String, font: Font, at: Vector2, value: String, alignment: HorizontalAlignment,
		width: float, size: int, ink: Color) -> void:
	canvas.draw_string(font, at, value, alignment, width, size, ink)
	if not enabled:
		return
	_current[slot] = value
	var old: String = _previous.get(slot, "")
	if value == old:
		return
	# Keep a shared prefix and suffix quiet, e.g. when just a level number changes.
	var first := 0
	var end := value.length()
	while first < mini(old.length(), end) and old[first] == value[first]:
		first += 1
	var tail := old.length()
	while end > first and tail > first and old[tail - 1] == value[end - 1]:
		tail -= 1
		end -= 1
	if end <= first:
		return
	if alignment == HORIZONTAL_ALIGNMENT_CENTER:
		at.x += (width - font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) * 0.5
	if first > 0:
		at.x += font.get_string_size(value.left(first), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_stamp(font, at, value.substr(first, end - first), size)


func _stamp(font: Font, at: Vector2, value: String, size: int) -> void:
	if not value.strip_edges().is_empty():
		pending.append(func(layer: Node2D, tint: Color) -> void:
			layer.draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint))


func figure(atlas: Texture2D, dest: Rect2, region: Rect2, ink: Color, source: String, split: float) -> void:
	canvas.draw_texture_rect_region(atlas, dest, region, ink)
	if not enabled:
		return
	_current["tile"] = region
	_current["atlas"] = atlas
	_current["source"] = source
	var old: Rect2 = _previous.tile if _previous.get("atlas") == atlas else Rect2()
	if old == region:
		return
	var compare := old.has_area()
	if compare:
		# Ignore reused math even if the new caption shifts its baseline.
		# The shader also skips any overlapping ink in the changed region.
		_previous_offset = (old.position - region.position) / atlas.get_size()
		var before: String = _previous["source"]
		var height := dest.size.y * split / region.size.y
		if before.get_slice("\n", 1) == source.get_slice("\n", 1):
			dest.size.y = height
			region.size.y = split
		elif before.get_slice("\n", 0) == source.get_slice("\n", 0):
			dest = dest.grow_side(SIDE_TOP, -height)
			region = region.grow_side(SIDE_TOP, -split)
	pending.append(func(layer: Node2D, tint: Color) -> void:
		tint.g = 1.0 if compare else 0.0
		layer.draw_texture_rect_region(atlas, dest, region, tint))


func stanza(label: Label, clip: Rect2) -> void:
	if not enabled or not label.is_visible_in_tree() or not label.get_global_rect().intersects(clip):
		return
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	var paragraph := TextParagraph.new()
	paragraph.width = label.size.x
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(label.text, font, size)
	var at := label.global_position
	for i in paragraph.get_line_count():
		var height := label.get_line_height(i)
		if at.y >= clip.position.y and at.y + height <= clip.end.y:
			var span := paragraph.get_line_range(i)
			var text := label.text.substr(span.x, span.y - span.x).strip_edges(false, true)
			var offset := Vector2(0, font.get_ascent(size))
			match label.horizontal_alignment:
				HORIZONTAL_ALIGNMENT_CENTER:
					offset.x = (label.size.x - paragraph.get_line_width(i)) * 0.5
				HORIZONTAL_ALIGNMENT_RIGHT:
					offset.x = label.size.x - paragraph.get_line_width(i)
			_stamp(font, at - canvas.global_position + offset, text, size)
		at.y += height + label.get_theme_constant("line_spacing")
