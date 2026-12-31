extends RefCounted
## Gold triangles count signed thirds. The color glyph below them fills
## independently, including for electrically neutral hadrons.

const Sketch := preload("res://src/game/sketch_ink.gd")
const Notation := preload("res://src/game/notation.gd")
const P := preload("res://src/game/particles.gd")
const Fault := preload("res://src/game/hadrons.gd").Fault
const GOLD := Notation.EM_INK
const WARNING := Color("#ff8074")
const BRACKET_PAD := 29.0


static func marks(canvas: CanvasItem, at: Vector2, thirds: int, sketch := false, scale := 1.0) -> void:
	for i in absi(thirds):
		var x := (i - (absi(thirds) - 1) * 0.5) * 17.0
		Sketch.stamp(canvas, at + Vector2.RIGHT * x, 8 * scale, GOLD, Sketch.Stamp.TRIANGLE,
			PI if thirds < 0 else 0.0, 1.0, sketch)


static func draw(canvas: CanvasItem, nodes: Dictionary, group: Dictionary, state: Dictionary,
		sketch: bool, rejected := false, pulse := 0.0) -> void:
	var side := Vector2.LEFT if group.incoming else Vector2.RIGHT
	var top: Vector2 = nodes[group.legs.front()].at + Vector2.UP * BRACKET_PAD
	var bottom: Vector2 = nodes[group.legs.back()].at + Vector2.DOWN * BRACKET_PAD
	var mid := top.lerp(bottom, 0.5)
	var arc := PackedVector2Array()
	var shoulder := side * 72
	for i in 19:
		arc.append(top.bezier_interpolate(top + shoulder, top + shoulder, mid + shoulder, i / 18.0))
	for i in range(1, 19):
		arc.append((mid + shoulder).bezier_interpolate(bottom + shoulder, bottom + shoulder, bottom, i / 18.0))
	var span := 18 if group.legs.size() == 2 else 12
	var warn := 0.35 + 0.65 * pulse if rejected else 0.0
	var emphasis := warn if state.fault == Fault.CHARGE else 0.0
	var mismatch := warn if state.fault == Fault.COLOR else 0.0
	var width := (3.6 if sketch else 3.0) + 5.0 * mismatch
	for i in group.legs.size():
		var ink: Color = P.COLORS.get(state.colors[i], Color(1, 1, 1, 0.42))
		var segment := arc.slice(i * span, (i + 1) * span + 1)
		if sketch:
			Sketch.ribbon(canvas, segment, ink, width, Sketch.Brush.PEN)
		else:
			canvas.draw_polyline(segment, ink, width, true)
		marks(canvas, nodes[group.legs[i]].at + side * 39, state.parts[i], sketch, 1.0 + 0.18 * emphasis)

	var target := mid + side * 111
	var scale := 1.0 if state.full and not state.fault else 0.92 + pulse * 0.08
	if group.has("charge"):
		var q := int(group.charge)
		var count := maxi(1, absi(q))
		target += Vector2.UP * 24 * count
		_charge(canvas, target, q, state, sketch, scale + 0.14 * emphasis, side)
		target += Vector2.DOWN * 48 * count
	_color(canvas, target, state.colors, sketch, scale + 0.14 * mismatch)
	if rejected and state.fault:
		var at := mid + shoulder
		for d in [-7, 7]:
			var arm := Vector2(d, 7)
			canvas.draw_line(at - arm, at + arm, WARNING, 4, true)


# Encircle the original arrow, including a span that continues through ports.
static func warn_flow(canvas: CanvasItem, outlines: Array, pulse: float) -> void:
	for diamond: PackedVector2Array in outlines:
		var center := diamond[0].lerp(diamond[2], 0.5)
		var rim := PackedVector2Array()
		for point in diamond:
			rim.append(point.move_toward(center, -8 - pulse * 5))
		rim.append(rim[0])
		canvas.draw_polyline(rim, WARNING, 3, true)


# Two pieces along the base, then the tip. Flip the entire cluster for negative charge.
static func _trio(canvas: CanvasItem, at: Vector2, inks: Array, sketch: bool, scale: float, sign := 1) -> void:
	const OFFSETS := [Vector2(-11, 10), Vector2(11, 10), Vector2(0, -10)]
	for i in 3:
		var offset: Vector2 = OFFSETS[i] * Vector2(1, sign)
		Sketch.stamp(canvas, at + offset * scale, 10.5 * scale, inks[i], Sketch.Stamp.TRIANGLE,
			PI if sign < 0 else 0.0, 1.0, sketch)


static func _charge(canvas: CanvasItem, at: Vector2, q: int, state: Dictionary, sketch: bool,
		scale: float, side := Vector2.RIGHT) -> void:
	var thirds: int = state.thirds
	if q == 0:
		var ink := Color.WHITE if state.full and thirds == 0 else Color(1, 1, 1, 0.48)
		Sketch.diamond(canvas, at, 19 * scale, ink, Sketch.Stamp.RING, 0, sketch)
	var filled := thirds * signi(q)
	for unit in absi(q):
		_charge_unit(canvas, at + Vector2.DOWN * 48 * unit, signi(q), filled - 3 * unit, sketch, scale)

	# Keep the target visible. A neutral or opposite target cannot hold the first unit.
	if absi(thirds) > 3 and filled <= 0:
		_charge_unit(canvas, at + side * 52, signi(thirds), 3, sketch, scale)
		_charge_unit(canvas, at + side * 52 + Vector2.DOWN * 48, signi(thirds), absi(thirds) - 3, sketch, scale)
	elif filled > 3 and absi(q) == 1:
		_charge_unit(canvas, at + side * 52, signi(thirds), filled - 3, sketch, scale)


static func _charge_unit(canvas: CanvasItem, at: Vector2, direction: int, filled: int, sketch: bool, scale: float) -> void:
	var inks := []
	for i in 3:
		inks.append(GOLD if i < filled else Color(GOLD, 0.42))
	_trio(canvas, at, inks, sketch, scale, direction)


static func _color(canvas: CanvasItem, at: Vector2, colors: Array, sketch: bool, scale: float) -> void:
	if colors.size() == 3:
		var inks := []
		for hue in P.HUES:
			inks.append(Color(P.COLORS[hue], 1.0 if hue in colors else 0.4))
		_trio(canvas, at, inks, sketch, scale)
	elif colors[0] == colors[1] and colors[0] != "":
		Sketch.diamond(canvas, at, 18 * scale, P.COLORS[colors[0]], Sketch.Stamp.SQUARE, 0, sketch)
	else:
		# A single color sets its partner's hue. A wrong pair stays split.
		for i in 2:
			var other: Color = P.COLORS.get(colors[1 - i], Color.WHITE)
			var ink: Color = P.COLORS.get(colors[i], Color(other, 0.4))
			var half := at + Vector2.DOWN * (2 * i - 1) * 10 * scale
			Sketch.stamp(canvas, half, 19 * scale, ink, Sketch.Stamp.TRIANGLE, i * PI, 0.51, sketch)
