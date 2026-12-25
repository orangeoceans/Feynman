extends RefCounted
## Transparent pen sprites warped over the existing diagram geometry.

const ATLAS := preload("res://assets/ink/sketch.png")
const FRAME_KEY := &"sketch_frame"
const FRAME_WIDTH := 256.0
const ATLAS_SIZE := Vector2(512, 256)
const ROW := 36.0
const STAMP_SIZE := 56.0
const STAMP_Y := 144.0

enum Brush { PEN, WAVE, ZIGZAG, STRIPE }
enum Stamp { BLOT, ARROW, RING, SQUARE, TRIANGLE, DASH, OPEN_RING, POINTER }


static func ribbon(canvas: CanvasItem, path: PackedVector2Array, tint: Color,
		width: float, brush: Brush) -> void:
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
	var offset := _frame_x(canvas)
	for i in points.size():
		var before := points[maxi(i - 1, 0)].direction_to(points[i])
		var after := points[i].direction_to(points[mini(i + 1, end)])
		var axis := (before + after).normalized()
		if axis.is_zero_approx():
			axis = after
		var side := axis.orthogonal() * width * 1.55
		var u := distances[i] / distances[-1]
		vertices.append(points[i] - side)
		vertices.append(points[i] + side)
		uvs.append(_strip_uv(brush, u, 0.0, offset))
		uvs.append(_strip_uv(brush, u, 1.0, offset))
		if i < end:
			var k := i * 2
			triangles.append_array([k, k + 1, k + 2, k + 2, k + 1, k + 3])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, vertices,
		PackedColorArray([tint]), uvs, PackedInt32Array(), PackedFloat32Array(), ATLAS.get_rid())


static func stripe(canvas: CanvasItem, piece: PackedVector2Array, start: Vector2, tip: Vector2,
		width: float, tint: Color) -> void:
	var axis := start.direction_to(tip)
	var length := start.distance_to(tip)
	var uvs := PackedVector2Array()
	var offset := _frame_x(canvas)
	for point in piece:
		var at := point - start
		uvs.append(_strip_uv(Brush.STRIPE, clampf(at.dot(axis) / length, 0.0, 1.0),
			clampf(at.dot(axis.orthogonal()) / width + 0.5, 0.0, 1.0), offset))
	canvas.draw_polygon(piece, PackedColorArray([tint]), uvs, ATLAS)


static func stamp(canvas: CanvasItem, center: Vector2, radius: float, tint: Color,
		kind := Stamp.BLOT, angle := 0.0) -> void:
	var corners := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
	var uvs := PackedVector2Array()
	var points := PackedVector2Array()
	var origin := Vector2(_frame_x(canvas) + kind % 4 * STAMP_SIZE, STAMP_Y + (kind >> 2) * STAMP_SIZE)
	for corner: Vector2 in corners:
		points.append(center + ((corner * 2.0 - Vector2.ONE) * radius).rotated(angle))
		uvs.append((origin + corner * (STAMP_SIZE - 1.0) + Vector2(0.5, 0.5)) / ATLAS_SIZE)
	canvas.draw_polygon(points, PackedColorArray([tint]), uvs, ATLAS)


static func _frame_x(canvas: CanvasItem) -> float:
	return int(canvas.get_meta(FRAME_KEY, 0)) * FRAME_WIDTH


static func _strip_uv(brush: Brush, u: float, v: float, offset: float) -> Vector2:
	return Vector2(offset + 0.5 + u * (FRAME_WIDTH - 1.0), brush * ROW + 0.5 + v * (ROW - 1.0)) / ATLAS_SIZE
