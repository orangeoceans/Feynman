extends RefCounted
## Transparent pen sprites warped over the existing diagram geometry.

const ATLAS := preload("res://assets/ink/sketch.png")
static var slots := _filtered(preload("res://assets/ink/slots.svg"))
static var _photons := _filtered(preload("res://assets/ink/photons.png"))
static var _stripe := _filtered(preload("res://assets/ink/stripe.svg"))
static var _badges := _filtered(preload("res://assets/ink/badges.svg"))
static var _stamps := _filtered(ATLAS)
static var _strips := _filtered(ATLAS, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC)
const HALF_WAVES := 40
const PITCH := 12.0
const PAD := 4.0
const FRAME_KEY := &"sketch_frame"
const FRAME_WIDTH := 256.0
const ATLAS_SIZE := Vector2(512, 256)
const ROW := 36.0
const STAMP_SIZE := 56.0
const STAMP_Y := 144.0

enum Brush { PEN, WAVE, ZIGZAG, STRIPE }
enum Stamp { BLOT, ARROW, RING, SQUARE, TRIANGLE, DASH, CLOSED_POINT, OPEN_POINT }


# Keep filtering local to the ink. The long, narrow brushes compress unevenly.
static func _filtered(ink: Texture2D, mode := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS) -> CanvasTexture:
	var texture := CanvasTexture.new()
	texture.diffuse_texture = ink
	texture.texture_filter = mode
	return texture


static func ribbon(canvas: CanvasItem, path: PackedVector2Array, tint: Color,
		width: float, brush: Brush, right := false) -> void:
	if brush == Brush.ZIGZAG:
		_zigzag(canvas, path, tint, width)
		return
	var points := PackedVector2Array()
	var distances := PackedFloat32Array([0.0])
	for at in path:
		if points.is_empty():
			points.append(at)
		elif not at.is_equal_approx(points[-1]):
			distances.append(distances[-1] + points[-1].distance_to(at))
			points.append(at)
	if points.size() < 2:
		return
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var triangles := PackedInt32Array()
	var end := points.size() - 1
	var extent := width * 1.55
	var wave := brush == Brush.WAVE
	var region := Rect2(Vector2(_frame_x(canvas) + 0.5, 0.5) / ATLAS_SIZE,
		Vector2(FRAME_WIDTH - 1.0, ROW - 1.0) / ATLAS_SIZE)
	if wave:
		var length := distances[-1]
		var count := clampi(roundi(length / 12.5), 1, HALF_WAVES)
		region = _wave_region(count, int(canvas.get_meta(FRAME_KEY, 0)))
		# Keep the phases facing the same way on the two sides of a badge.
		extent = minf(16.0, length) * (-1 if right and count % 2 else 1)
		# Extend only the transparent padding. The pen tip stays at the endpoint.
		var pad := PAD * length / (count * PITCH)
		points[0] += points[1].direction_to(points[0]) * pad
		points[-1] += points[-2].direction_to(points[-1]) * pad
		for i in range(1, end):
			distances[i] += pad
		distances[-1] += 2 * pad
	else:
		# Crop short strokes to the pen's aspect ratio. Squeezing the full
		# strip onto an arrowhead blurs its edges at some angles.
		var texels_per_unit := (ROW - 1.0) / (2.0 * extent)
		region.size.x = minf(region.size.x, distances[-1] * texels_per_unit / ATLAS_SIZE.x)
	for i in points.size():
		var before := points[maxi(i - 1, 0)].direction_to(points[i])
		var after := points[i].direction_to(points[mini(i + 1, end)])
		var axis := (before + after).normalized()
		if axis.is_zero_approx():
			axis = after
		# The photon sprite already contains the crests. Fit it along the beam.
		var side := axis.orthogonal() * extent
		var x := region.position.x + region.size.x * distances[i] / distances[-1]
		vertices.append(points[i] - side)
		vertices.append(points[i] + side)
		uvs.append(Vector2(x, region.position.y))
		uvs.append(Vector2(x, region.end.y))
		if i < end:
			var k := i * 2
			triangles.append_array([k, k + 1, k + 2, k + 2, k + 1, k + 3])
	var texture := _photons if wave else _strips
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, vertices,
		PackedColorArray([tint]), uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())


static func _wave_region(count: int, frame: int) -> Rect2:
	var frame_width := (HALF_WAVES + 1) * PITCH + 4 * PAD
	var width := count * PITCH + 2 * PAD
	var x := frame * frame_width + (frame_width - width if count > HALF_WAVES / 2 else 0.0)
	var row := mini(count - 1, HALF_WAVES - count)
	return Rect2(x / (frame_width * 2), row * 2.0 / HALF_WAVES,
		width / (frame_width * 2), 2.0 / HALF_WAVES)


static func _zigzag(canvas: CanvasItem, path: PackedVector2Array, tint: Color, width: float) -> void:
	# Stamp each slant independently so the brush cannot pinch at a sharp turn.
	var origin := Vector2(_frame_x(canvas) + 10, Brush.ZIGZAG * ROW)
	var uvs := PackedVector2Array()
	for corner: Vector2 in [Vector2.ZERO, Vector2(64, 0), Vector2(64, ROW), Vector2(0, ROW)]:
		uvs.append((origin + corner) / ATLAS_SIZE)
	for i in range(1, path.size()):
		var slope := path[i] - path[i - 1]
		if slope.length_squared() < 1.0:
			continue
		var side := slope.normalized().orthogonal() * width * 1.5
		var a := path[i - 1] - slope / 6.0
		var b := path[i] + slope / 6.0
		var points := PackedVector2Array([a - side, b - side, b + side, a + side])
		# A sliver by the badge can be too short for a mip level to isolate the tooth.
		var texture: Texture2D = ATLAS if slope.length_squared() < 49 else _stamps
		canvas.draw_polygon(points, PackedColorArray([tint]), uvs, texture)


static func stripe(canvas: CanvasItem, piece: PackedVector2Array, start: Vector2, tip: Vector2,
		width: float, tint: Color, sketch: bool) -> void:
	var axis := start.direction_to(tip)
	var length := start.distance_to(tip)
	var uvs := PackedVector2Array()
	var origin := Vector2(_frame_x(canvas) + 30, (Brush.STRIPE + 0.5) * ROW)
	for point in piece:
		var along := (point - start).dot(axis)
		var across := (point - start).dot(axis.orthogonal()) / width
		if sketch:
			uvs.append((origin + Vector2(84 * along / length, ROW * across)) / ATLAS_SIZE)
		else:
			# Map in units of stroke width so even short stripes keep a round cap.
			uvs.append(Vector2((5.0 + (along - length) / width) / 6.0, 0.5 + across * 0.5))
	canvas.draw_polygon(piece, PackedColorArray([tint]), uvs, _stamps if sketch else _stripe)


static func stamp(canvas: CanvasItem, center: Vector2, radius: float, tint: Color,
		kind := Stamp.BLOT, angle := 0.0, stretch_y := 1.0, sketch := true, frame := -1) -> void:
	var size := Vector2(radius, radius * stretch_y)
	var corners := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
	var uvs := PackedVector2Array()
	var points := PackedVector2Array()
	var tile := _tile(canvas, kind, sketch, frame)
	for corner: Vector2 in corners:
		points.append(center + ((corner * 2.0 - Vector2.ONE) * size).rotated(angle))
		uvs.append(tile.position + corner * tile.size)
	var pen := _strips if stretch_y > 1.0 else _stamps
	canvas.draw_polygon(points, PackedColorArray([tint]), uvs, pen if sketch else _badges)


static func _tile(canvas: CanvasItem, kind: Stamp, sketch: bool, frame := -1) -> Rect2:
	if not sketch:
		# badges.svg has one cell each for ARROW, RING, SQUARE and TRIANGLE.
		return Rect2((kind - Stamp.ARROW) / 4.0, 0, 0.25, 1)
	var x := _frame_x(canvas) if frame < 0 else frame * FRAME_WIDTH
	var origin := Vector2(x, STAMP_Y) + Vector2(kind % 4, kind >> 2) * STAMP_SIZE
	return Rect2((origin + Vector2.ONE * 0.5) / ATLAS_SIZE, Vector2.ONE * (STAMP_SIZE - 1.0) / ATLAS_SIZE)


# Sample the rim and rotating face in a single mesh. Their shared boundary
# keeps the badge uniformly translucent even in a replay or preview.
static func diamond(canvas: CanvasItem, at: Vector2, radius: float, tint: Color,
		kind: Stamp, angle: float, sketch: bool) -> void:
	const TILT := PI * 0.25
	const HALF_SIDE := 0.90
	if kind == Stamp.SQUARE or (kind == Stamp.RING and not sketch):
		stamp(canvas, at, radius * HALF_SIDE, tint, kind, TILT, 1.0, sketch)
		return
	const STEPS := 16
	var rim := _tile(canvas, Stamp.SQUARE, sketch)
	var face := _tile(canvas, kind, sketch)
	var vertices := PackedVector2Array([at])
	var uv := PackedVector2Array([face.get_center()])
	var indices := PackedInt32Array()
	for i in STEPS:
		var axis := Vector2.from_angle(TAU * i / STEPS)
		var inset := axis * 0.59
		var edge := axis * (sqrt(2.0) * HALF_SIDE / (absf(axis.x) + absf(axis.y)))
		vertices.append_array([at + radius * inset, at + radius * inset, at + radius * edge])
		uv.append(face.get_center() + axis.rotated(-angle) * face.size * 0.375)
		for p: Vector2 in [inset, edge]:
			uv.append(rim.get_center() + p.rotated(-TILT) * rim.size * (0.5 / HALF_SIDE))
		var j := 1 + i * 3
		var k := 1 + ((i + 1) % STEPS) * 3
		indices.append_array([0, j, k, j+1, j+2, k+1, k+1, j+2, k+2])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, vertices,
		PackedColorArray([tint]), uv, PackedInt32Array(), PackedFloat32Array(),
		(_stamps if sketch else _badges).get_rid())


static func _frame_x(canvas: CanvasItem) -> float:
	return int(canvas.get_meta(FRAME_KEY, 0)) * FRAME_WIDTH
