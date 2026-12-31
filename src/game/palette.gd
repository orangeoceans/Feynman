extends Node2D
## The tabs use the same pen masks as the symbols inside open connections.

const Paper := preload("res://src/game/paper.gd")
const Group := preload("res://src/game/brush_group.gd")
const Chapters := preload("res://src/game/chapters.gd")
const Slots := Group.Slots
const P := Paper.P
const Sketch := Paper.Sketch
const TAB := Vector2(80, Paper.PALETTE_ROW.size.y)
const OPTION_WIDTH := 60.0
const GAP := 12.0
const PAD := 8.0

var groups := {}
var panel_top := Paper.PALETTE_ROW.position.y
var panel_end := 0.0
var _active := ""
var _time := -1.0
var _pulse := 0.0
var _frame := 0


func _ready() -> void:
	get_viewport().size_changed.connect(_dock)
	_dock()


func _dock() -> void:
	# The page is centered. Extra height below it belongs to the bottom bar.
	position.y = (get_viewport_rect().size.y - Paper.SIZE.y) * 0.5


func animate(time: float, pulse: float, frame: int) -> void:
	if _time == time and _frame == frame:
		return
	_time = time
	_pulse = pulse
	_frame = frame
	queue_redraw()


func configure(board: Dictionary) -> void:
	groups.clear()
	panel_end = Paper.PALETTE.position.x
	panel_top = Paper.PALETTE_ROW.position.y
	var hadrons: int = Chapters.catalog.campaign.find_custom(func(c): return c.id == "hadrons")
	var charges: bool = board.has("hadrons") or (hadrons >= 0 and board.get("chapter", -1) >= hadrons)
	for icon: int in Group.ORDER:
		var tools: Array = board.tools.filter(func(kind): return Group.family(kind) == icon)
		if tools.is_empty():
			continue
		var group := Group.new(icon, tools, charges)
		groups[icon] = group
		var bounds := panel(group)
		panel_end = maxf(panel_end, bounds.end.x)
		panel_top = minf(panel_top, bounds.position.y)
	_active = ""
	queue_redraw()


func tab(icon: int) -> Rect2:
	var x := groups.keys().find(icon) * TAB.x
	return Rect2(Paper.PALETTE_ROW.position + Vector2.RIGHT * x, TAB)


func panel(group: Group) -> Rect2:
	var origin := tab(group.symbol).position
	if group.option_count == 0:
		return Rect2(origin, Vector2.ZERO)
	var height := Paper.PALETTE.size.y - TAB.y if group.charges else TAB.y
	var width := group.option_count * OPTION_WIDTH + (group.options.size() - 1) * GAP + PAD * 2
	return Rect2(origin - Vector2.DOWN * height, Vector2(maxf(width, TAB.x), height))


func cell(group: Group, key: int, value) -> Rect2:
	var bounds := panel(group)
	if group.option_count == 1:
		return bounds
	var index: int = group.option_start[key] + group.options[key].find(value)
	var x := PAD + index * OPTION_WIDTH + group.options.keys().find(key) * GAP
	return Rect2(bounds.position + Vector2.RIGHT * x, Vector2(OPTION_WIDTH, bounds.size.y))


func pick(at: Vector2, active: String) -> String:
	if not Paper.PALETTE.has_point(at):
		return ""
	for icon: int in groups:
		var group: Group = groups[icon]
		if active in group.properties:
			group.selected = active
		if tab(icon).has_point(at):
			return group.selected
		if active in group.properties and panel(group).has_point(at):
			for key: int in group.options:
				for value in group.options[key]:
					if cell(group, key, value).has_point(at):
						group.selected = group.choose(key, value)
						return group.selected
	return ""


func present(brush: String, erasing: bool) -> void:
	show()
	var active := "" if erasing else brush
	if active != _active:
		_active = active
		queue_redraw()


func _draw() -> void:
	paint(self, _active)


func paint(canvas: Node2D, active: String) -> void:
	canvas.set_meta(Sketch.FRAME_KEY, _frame)
	for icon: int in groups:
		var group: Group = groups[icon]
		var rect := tab(icon)
		if active in group.properties:
			group.selected = active
			_outline(canvas, rect, panel(group))
			_options(canvas, group)
		var at := rect.get_center() + Paper.SlotInk.drift(_time, icon * 64.0) * 16.0
		var radius := 14.0 if icon in [Slots.LEPTON, Slots.QUARK] else 18.0
		Paper.SlotInk.draw(canvas, at, radius + 1.2 * _pulse, icon, maxf(_time, 0.0), true, 0)
	var eraser := Paper.ERASE.get_center()
	if active.is_empty():
		canvas.draw_circle(eraser, 23, Color(Color.WHITE, 0.16), true, -1, true)
	Paper.Icons.paint(canvas, eraser, Paper.Icons.Glyph.ERASER, Color.WHITE)


func _options(canvas: Node2D, group: Group) -> void:
	var bounds := panel(group)
	for key: int in group.options:
		var values: Array = group.options[key]
		if group.option_start[key] > 0:
			var divider := cell(group, key, values[0]).position.x - GAP * 0.5
			_divider(canvas, divider, bounds)
		for value in values:
			var at := cell(group, key, value).get_center()
			var selected: bool = group.properties[group.selected][key] == value
			if key == Group.MEMBER and group.charges:
				at.y -= 9
				Paper.HadronInk.marks(canvas, at + Vector2.DOWN * 26,
					Paper.Diagram.ChapterRules.Hadrons.thirds(value), true, 0.8)
			_choice(canvas, at, key, value, selected)


func _divider(canvas: Node2D, x: float, bounds: Rect2) -> void:
	# Uneven spacing and two repeatable pen passes keep the dots from flickering.
	const DOTS := [Vector2(-0.7, 0.2), Vector2(0.5, -0.9), Vector2(1.1, 0.6),
		Vector2(-0.4, -0.3), Vector2(-1.1, 0.5), Vector2(0.4, -0.2)]
	var count := roundi(bounds.size.y / 12.0)
	for i in count:
		var mark: Vector2 = DOTS[(i + _frame + int(x / GAP)) % DOTS.size()]
		var y := bounds.get_center().y + (i - (count - 1) * 0.5) * 9.5
		Sketch.stamp(canvas, Vector2(x, y) + mark, 2.35 + mark.y * 0.35,
			Color(Color.WHITE, 0.78), Sketch.Stamp.BLOT, mark.x * 0.45, 1.22)


func _choice(canvas: Node2D, at: Vector2, key: int, value, selected: bool) -> void:
	var ink := Paper.PAPER if selected else Color.WHITE
	if selected:
		var width := 52.0 if key in [Group.GENERATION, Group.PAIR] else 38.0
		# Rock the same pen imprint slightly so the highlight keeps its silhouette.
		var angle := -0.015 if _frame == 0 else 0.015
		Sketch.stamp(canvas, at, width * 0.56, Color.WHITE, Sketch.Stamp.SQUARE, angle, 34.0 / width, true, 0)
	at += Paper.SlotInk.drift(_time, at.x + at.y * 2.0) * 5.0
	match key:
		Group.GENERATION:
			for i in value:
				var center: Vector2 = at + Vector2.DOWN * (i - (value - 1) * 0.5) * 7.5
				var half := Vector2(14 + (i + _frame) % 2, -0.6 + 0.35 * i + 0.65 * _frame)
				canvas.draw_polyline([center - half, center + Vector2(0, -0.35), center + half], ink, 3, true)
				_dot(canvas, center - half, 1.6, ink)
				_dot(canvas, center + half, 1.6, ink)
		Group.MEMBER:
			Sketch.stamp(canvas, at, 11, ink, Sketch.Stamp.BLOT if value == P.DOWN else Sketch.Stamp.RING)
		Group.COLOR:
			_dot(canvas, at, 11, P.COLORS[value])
		Group.BOSON:
			if value == P.W:
				_dot(canvas, at, 13, Paper.Notation.EM_INK)
				Sketch.stamp(canvas, at, 8, Paper.PAPER, Sketch.Stamp.TRIANGLE, PI * 0.5)
			else:
				Sketch.stamp(canvas, at, 12, ink, Sketch.Stamp.RING)
		Group.PAIR:
			for i in 2:
				_dot(canvas, at + Vector2(21 * i - 10.5, 0), 8.5, P.COLORS[value[i]])


static func _dot(canvas: Node2D, at: Vector2, r: float, ink: Color) -> void:
	Sketch.stamp(canvas, at, r, ink, Sketch.Stamp.BLOT)


func _outline(canvas: Node2D, rect: Rect2, bounds: Rect2) -> void:
	# Two pen passes around the same hit regions. Bow the longer edges a little.
	var tilt := 0.9 if _frame == 0 else 0.28
	var a := rect.position + Vector2(4, 3)
	var b := rect.end - Vector2(4, 3)
	if bounds.size.x > 0:
		a.y = bounds.position.y + 3
	var corners := PackedVector2Array([a + Vector2(tilt, 0)])
	if bounds.size.x > TAB.x:
		corners.append(Vector2(bounds.end.x - 5, a.y - tilt))
		corners.append(Vector2(bounds.end.x - 4 + tilt, rect.position.y - 1))
		corners.append(Vector2(b.x - tilt, rect.position.y))
	else:
		corners.append(Vector2(b.x - tilt, a.y - tilt))
	corners.append(b)
	corners.append(Vector2(a.x, b.y + tilt))
	var path := PackedVector2Array()
	for i in corners.size():
		var corner := corners[i]
		var next := corners[(i + 1) % corners.size()]
		var start := corner.move_toward(corners[i - 1], 13)
		var end := corner.move_toward(next, 13)
		for n in 7:
			path.append(start.bezier_interpolate(corner, corner, end, n / 6.0))
		var tip := next.move_toward(corner, 13)
		var bow := end.direction_to(tip).orthogonal() * tilt * minf(2.2, end.distance_to(tip) * 0.03)
		for n in range(1, 7):
			path.append(end.bezier_interpolate(end + bow, tip + bow, tip, n / 7.0))
	path.append(path[0])
	canvas.draw_polyline(path, Color.WHITE, 2.8, true)
