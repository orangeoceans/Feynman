extends RefCounted
## Draw one open connection. The ring and its pulse belong to the point itself.

const Slots := preload("res://src/game/connection_slots.gd")
const Notation := preload("res://src/game/notation.gd")
const P := preload("res://src/game/particles.gd")
const Sketch := preload("res://src/game/sketch_ink.gd")

const SIZES := [0.50, 0.285, 0.265, 0.23]
const SECONDS_PER_HUE := 0.5

static var _star := PackedVector2Array([Vector2.UP, Vector2(0.31, -0.31),
	Vector2.RIGHT, Vector2(0.31, 0.31), Vector2.DOWN, Vector2(-0.31, 0.31),
	Vector2.LEFT, Vector2(-0.31, -0.31), Vector2.UP])
static var _half := _semicircle()
static var _drift := _noise()


static func _noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.22
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.43
	return noise


# Each symbol drifts in two dimensions. Distances are fractions of the ring radius.
static func centers(count: int, time: float, id: String) -> PackedVector2Array:
	var moving := time >= 0.0 and not id.is_empty()
	var lane := (id.hash() % 4093) * 64.0
	var angle := -PI / 2 if count == 3 else (PI / 4 if count == 4 else 0.0)
	if moving and count > 1:
		angle += 0.75 * _drift.get_noise_2d(time * 0.7, lane)
	var points := PackedVector2Array()
	var extent: float = SIZES[count - 1] * 1.13
	var reach := 0.80 - extent
	for i in count:
		var offset := Vector2.ZERO if count == 1 else Vector2.from_angle(angle + TAU * i / count) * 0.42
		if moving:
			lane += 13.0
			var shift := Vector2(_drift.get_noise_2d(time, lane), _drift.get_noise_2d(time, lane + 6.0))
			offset += (shift * 0.39).limit_length(0.18 if count == 4 else 0.23)
		points.append(offset.limit_length(reach))
	if moving and count > 1:
		_separate(points, 2.0 * extent + 0.018, reach)
	return points


# Nudge touching pairs apart, sharing the correction until the rim stops one.
static func _separate(points: PackedVector2Array, spacing: float, reach: float) -> void:
	for pass_index in 10:
		var clear := true
		for i in points.size():
			for j in i:
				var delta := points[i] - points[j]
				var overlap := spacing - delta.length()
				if overlap > 0.001:
					var push := delta.normalized() * (0.5 * overlap)
					points[i] = (points[i] + push).limit_length(reach)
					points[j] = (points[j] - push).limit_length(reach)
					clear = false
		if clear:
			break


static func _semicircle() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 17:
		points.append(Vector2.from_angle(PI * (0.5 + i / 16.0)) * 0.78)
	return points


static func color_at(time: float, opposite := false) -> Color:
	var phase := time / SECONDS_PER_HUE
	if opposite:
		phase += P.HUES.size() * 0.5
	var i := floori(phase) % P.HUES.size()
	var a: Color = P.COLORS[P.HUES[i]]
	var b: Color = P.COLORS[P.HUES[(i + 1) % P.HUES.size()]]
	return a.lerp(b, smoothstep(0.1, 0.9, phase - floorf(phase)))


static func draw(canvas: CanvasItem, at: Vector2, r: float, kind: int, time: float, sketch: bool) -> void:
	var tilt := 0.0
	if sketch:
		tilt = 0.065 if canvas.get_meta(Sketch.FRAME_KEY, 0) else -0.065
	var pen := Transform2D(tilt, Vector2.ONE * r, 0, at)
	match kind:
		Slots.BLOCKED:
			for slope in [-1, 1]:
				var arm := pen.basis_xform(Vector2(0.65, 0.65 * slope))
				canvas.draw_line(at - arm, at + arm, Color.WHITE, r * 0.41, true)
		Slots.PHOTON:
			_dot(canvas, at, r * 0.35, Notation.EM_INK, sketch)
			for i in 4:
				var leaf := Vector2.from_angle(PI * 0.5 * i + tilt)
				_dot(canvas, at + leaf * r * 0.56, r * 0.45, Notation.EM_INK, sketch)
		Slots.WEAK:
			var star := pen * _star
			canvas.draw_colored_polygon(star.slice(0, -1), Notation.WEAK_INK)
			canvas.draw_polyline(star, Notation.WEAK_INK, 1.1, true)
		Slots.GLUON:
			Sketch.gluon_lobe(canvas, pen, color_at(time))
			pen.y = -pen.y
			Sketch.gluon_lobe(canvas, pen, color_at(time, true))
		Slots.NEUTRINO, Slots.UP, Slots.EITHER_LEPTON, Slots.EITHER_QUARK:
			var ink := color_at(time) if kind & Slots.EITHER_QUARK else Color.WHITE
			if sketch:
				Sketch.stamp(canvas, at, r * 1.03, ink, Sketch.Stamp.CLOSED_POINT)
			else:
				canvas.draw_circle(at, r * 0.79, ink, false, r * 0.36, true)
			if kind in [Slots.EITHER_LEPTON, Slots.EITHER_QUARK]:
				canvas.draw_colored_polygon(pen * _half, ink)
				var axis := pen.y * 0.74
				canvas.draw_line(at - axis, at + axis, ink, 0.8, true)
		_:
			_dot(canvas, at, r * 0.84, color_at(time) if kind == Slots.QUARK else Color.WHITE, sketch)


static func _dot(canvas: CanvasItem, at: Vector2, radius: float, ink: Color, sketch: bool) -> void:
	if sketch:
		Sketch.stamp(canvas, at, radius * 1.1, ink)
	else:
		canvas.draw_circle(at, radius, ink, true, -1, true)
