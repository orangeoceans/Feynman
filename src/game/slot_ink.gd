extends RefCounted
## Draw one open connection. The ring and its pulse belong to the point itself.

const Slots := preload("res://src/game/connection_slots.gd")
const Notation := preload("res://src/game/notation.gd")
const P := preload("res://src/game/particles.gd")
const Sketch := preload("res://src/game/sketch_ink.gd")

const SIZES := [0.50, 0.285, 0.265, 0.23]
const SECONDS_PER_HUE := 0.5

# One SVG cell per silhouette, with two pen passes and a clean book row.
const CELL := 128.0
const COLUMNS := {
	Slots.LEPTON: 1, Slots.QUARK: 1, Slots.NEUTRINO: 2, Slots.UP: 2,
	Slots.EITHER_LEPTON: 3, Slots.EITHER_QUARK: 3,
	Slots.PHOTON: 4, Slots.WEAK: 5, Slots.GLUON: 6, Slots.BLOCKED: 7, Slots.HIGGS: 8,
}
static var _drift := _noise()


static func _noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.22
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.43
	return noise


static func drift(time: float, lane: float, limit := 0.23) -> Vector2:
	if time < 0.0:
		return Vector2.ZERO
	var shift := Vector2(_drift.get_noise_2d(time, lane), _drift.get_noise_2d(time, lane + 6.0))
	return (shift * 0.39).limit_length(limit)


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
			offset += drift(time, lane, 0.18 if count == 4 else 0.23)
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


static func color_at(time: float, opposite := false) -> Color:
	var phase := time / SECONDS_PER_HUE
	if opposite:
		phase += P.HUES.size() * 0.5
	var i := floori(phase) % P.HUES.size()
	var a: Color = P.COLORS[P.HUES[i]]
	var b: Color = P.COLORS[P.HUES[(i + 1) % P.HUES.size()]]
	return a.lerp(b, smoothstep(0.1, 0.9, phase - floorf(phase)))


static func draw(canvas: CanvasItem, at: Vector2, r: float, kind: int, time: float, sketch: bool,
		variant: int, tint := Color.WHITE) -> void:
	var frame := int(canvas.get_meta(Sketch.FRAME_KEY, 0)) if sketch else 2
	if kind == Slots.GLUON:
		gluon(canvas, at, r, color_at(time) * tint, color_at(time, true) * tint, frame)
		return
	var column: int = COLUMNS.get(kind, 0)
	var cell := Rect2(Vector2(column, frame) * CELL, Vector2.ONE * CELL)
	var half := Vector2.ONE * r * (32.0 / 24.0)
	# Each unspecified connection gets one stroke. Vary its length and
	# lean by node and slot, independently of drift and camera position.
	if column == 0 and sketch:
		half.y *= 0.86 + (variant % 5) * 0.045
	var rect := Rect2(at - half, half * 2.0)
	if column == 0 and sketch and variant & 1:
		rect.size.x *= -1.0
	var ink := Color.WHITE
	match kind:
		Slots.PHOTON:
			ink = Notation.EM_INK
		Slots.WEAK:
			ink = Notation.WEAK_INK
		Slots.QUARK, Slots.UP, Slots.EITHER_QUARK:
			ink = color_at(time)
	canvas.draw_texture_rect_region(Sketch.slots, rect, cell, ink * tint)


static func gluon(canvas: CanvasItem, at: Vector2, r: float, top: Color, bottom: Color, frame := 0) -> void:
	# Both colors sample the same continuous mask at the waist.
	var half := Vector2.ONE * r * (32.0 / 24.0)
	var rect := Rect2(at - half, Vector2(half.x * 2.0, half.y))
	var cell := Rect2(Vector2(COLUMNS[Slots.GLUON], frame) * CELL, Vector2(CELL, CELL * 0.5))
	canvas.draw_texture_rect_region(Sketch.slots, rect, cell, top)
	rect.position.y = at.y
	cell.position.y += cell.size.y
	canvas.draw_texture_rect_region(Sketch.slots, rect, cell, bottom)
