extends Node2D
## The tabs use the same pen masks as the symbols inside open connections.

const Paper := preload("res://src/game/paper.gd")
const Group := preload("res://src/game/brush_group.gd")
const Chapters := preload("res://src/game/chapters.gd")
const Slots := Group.Slots
const P := Paper.P
const Sketch := Paper.Sketch
const TAB := Vector2(80, 60)
const ROW := 42.0
const PAD := 6.0

var groups := {}
var lift := 72.0
var panel_end := 0.0
var _active := ""


func configure(board: Dictionary) -> void:
	groups.clear()
	panel_end = Paper.PALETTE.position.x
	lift = 72.0
	var hadrons: int = Chapters.catalog.campaign.find_custom(func(c): return c.id == "hadrons")
	var charges: bool = board.has("hadrons") or (hadrons >= 0 and board.get("chapter", -1) >= hadrons)
	for icon: int in Group.ORDER:
		var tools: Array = board.tools.filter(func(kind): return Group.family(kind) == icon)
		if tools.is_empty():
			continue
		var group := Group.new(icon, tools, charges)
		groups[icon] = group
		# Reserve the largest panel so switching particle never moves the board.
		var bounds := panel(group)
		panel_end = maxf(panel_end, bounds.end.x)
		lift = minf(lift, Paper.PALETTE.end.y - bounds.end.y)
	_active = ""
	queue_redraw()


func tab(icon: int) -> Rect2:
	var x := groups.keys().find(icon) * TAB.x
	return Rect2(Paper.PALETTE.position + Vector2.RIGHT * x, TAB)


func panel(group: Group) -> Rect2:
	var origin := tab(group.symbol).position + Vector2.DOWN * TAB.y
	var height := group.rows * ROW + PAD * 2
	if group.charges:
		height = maxf(height, group.columns[Group.MEMBER].size() * 60.0 + PAD * 2)
	return Rect2(origin, Vector2(group.columns.size() * TAB.x, height))


func cell(group: Group, key: int, value) -> Rect2:
	var bounds := panel(group)
	var col := group.columns.keys().find(key)
	var values: Array = group.columns[key]
	var height := (bounds.size.y - PAD * 2) / values.size()
	return Rect2(bounds.position + Vector2(col * TAB.x, PAD + values.find(value) * height),
		Vector2(TAB.x, height))


func pick(at: Vector2, active: String) -> String:
	if at.y < Paper.PALETTE.position.y:
		return ""
	for icon: int in groups:
		var group: Group = groups[icon]
		if active in group.properties:
			group.selected = active
		if tab(icon).has_point(at):
			return group.selected
		if active in group.properties and panel(group).has_point(at):
			for key: int in group.columns:
				for value in group.columns[key]:
					if cell(group, key, value).has_point(at):
						group.selected = group.choose(key, value)
						return group.selected
	return ""


func present(brush: String, erasing: bool, offset: Vector2) -> void:
	position = offset
	show()
	var active := "" if erasing else brush
	if active != _active:
		_active = active
		queue_redraw()


func _draw() -> void:
	paint(self, _active)


func paint(canvas: Node2D, active: String) -> void:
	for icon: int in groups:
		var group: Group = groups[icon]
		var rect := tab(icon)
		if active in group.properties:
			group.selected = active
			_outline(canvas, rect, panel(group))
			_options(canvas, group)
		var kind := group.selected
		var at := rect.get_center()
		match icon:
			Slots.QUARK:
				_dot(canvas, at, 14, P.COLORS.get(P.quark_color(kind), P.COLORS.r))
			Slots.GLUON when kind in P.COLOR_CURLS:
				Paper.SlotInk.gluon(canvas, at, 19, P.COLORS[kind[0]], P.COLORS[kind[1]])
			_:
				var radius := 14 if icon == Slots.LEPTON else 18
				Paper.SlotInk.draw(canvas, at, radius, icon, 0.0, true, 0)
	var eraser := Paper.ERASE.get_center()
	if active.is_empty():
		canvas.draw_circle(eraser, 23, Color(Color.WHITE, 0.16), true, -1, true)
	Paper.Icons.paint(canvas, eraser, Paper.Icons.Glyph.ERASER, Color.WHITE)


func _options(canvas: Node2D, group: Group) -> void:
	var bounds := panel(group)
	for key: int in group.columns:
		var x := bounds.position.x + group.columns.keys().find(key) * TAB.x
		if x > bounds.position.x:
			for y in range(14, int(bounds.size.y) - 8, 12):
				_dot(canvas, Vector2(x, bounds.position.y + y), 2.1, Paper.MUTED)
		for value in group.columns[key]:
			var at := cell(group, key, value).get_center()
			var selected: bool = group.properties[group.selected][key] == value
			if key == Group.MEMBER and group.charges:
				at.y -= 9
				Paper.HadronInk.marks(canvas, at + Vector2.DOWN * 26,
					Paper.Diagram.ChapterRules.Hadrons.thirds(value), true, 0.8)
			_choice(canvas, at, key, value, selected)


static func _choice(canvas: Node2D, at: Vector2, key: int, value, selected: bool) -> void:
	var ink := Paper.PAPER if selected else Color.WHITE
	if selected:
		var width := 52.0 if key in [Group.GENERATION, Group.PAIR] else 38.0
		Paper.box(canvas, Rect2(at - Vector2(width * 0.5, 17), Vector2(width, 34)), Color.WHITE, 11)
	match key:
		Group.GENERATION:
			for i in value:
				var center: Vector2 = at + Vector2.DOWN * (i - (value - 1) * 0.5) * 7.5
				var half := Vector2(14 + i % 2, -0.6 + 0.35 * i)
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


static func _outline(canvas: Node2D, rect: Rect2, bounds: Rect2) -> void:
	# Trace the tab and its panel with a single continuous, slightly uneven line.
	var a := rect.position + Vector2(4, 3)
	var b := rect.end - Vector2(4, 0)
	var corners := PackedVector2Array([a, Vector2(b.x - 1, a.y - 1)])
	if bounds.size.x > TAB.x:
		corners.append(Vector2(b.x, b.y))
		corners.append(Vector2(bounds.end.x - 5, b.y - 1))
	if bounds.size.x > 0:
		b = bounds.end - Vector2(4, 2)
	corners.append(b)
	corners.append(Vector2(a.x + 1, b.y + 1))
	var path := PackedVector2Array()
	for i in corners.size():
		var corner := corners[i]
		var start := corner.move_toward(corners[i - 1], 13)
		var end := corner.move_toward(corners[(i + 1) % corners.size()], 13)
		for n in 7:
			path.append(start.bezier_interpolate(corner, corner, end, n / 6.0))
	path.append(path[0])
	canvas.draw_polyline(path, Color.WHITE, 2.8, true)
