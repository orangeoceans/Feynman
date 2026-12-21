extends RefCounted
## Draw particle strokes and the direction marks shared by their continuations.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Path := preload("res://src/game/stroke_path.gd")
const ELECTRON_RADIUS := 12.0
const QUARK_RADIUS := 19.0
const STROKE_WIDTH := 5.0
const WAVE_STEPS := 14
const WEAK_INK := Color("#a783c6")
const W_SCROLL_RATE := 0.26
const GLOW_LAYERS := [Vector2(18.0, 0.055), Vector2(11.0, 0.105), Vector2(5.0, 0.170)]


static func stroke_ink(kind: String, board: Dictionary, ink: Color) -> Color:
	if kind in [P.W, P.Z]:
		return Color(WEAK_INK, ink.a)
	if kind in P.COLORED_QUARKS:
		return Color(P.COLORS[kind[1]], ink.a)
	# On color boards, an unassigned quark must not look like an assigned red one.
	if not board.get("color", false):
		if P.quark(kind):
			return Color(P.COLORS.r, ink.a)
		if kind == B.SOLID:
			var choices := P.choices(kind, board.get("species", []))
			if not choices.is_empty() and choices.all(P.quark):
				return Color(P.COLORS.r, ink.a)
	return ink


static func stroke(canvas: CanvasItem, a: Vector2, b: Vector2, kind: String, ink: Color,
		board: Dictionary, width := STROKE_WIDTH, amplitude := 8.0, bend := 0.0, phase := 0.0,
		joins := PackedVector2Array(), clips: Variant = null, glow := true) -> void:
	var length := a.distance_to(b)
	if length < 0.1:
		return
	if clips == null:
		var marks := direction_marks(Path.centerline(a, b, bend), kind, ink, board, width)
		draw_marks(canvas, marks)
		clips = marks.map(func(mark: Dictionary) -> PackedVector2Array: return mark.disk)
	var axis := (b - a) / length
	var lit := glow and P.electrically_charged(kind)
	if P.matter(kind):
		_matter(canvas, a, b, kind, ink, board, width, bend, joins, clips, lit)
		return
	var line_ink := stroke_ink(kind, board, ink)
	var path := Path.warp(_boson_path(a, b, kind, length, axis, amplitude, phase), a, b, bend)
	draw_ink_path(canvas, path, line_ink, width, lit, clips)


static func diagram_marks(nodes: Dictionary, edges: Array, paths: Array, kinds: Array,
		board: Dictionary, ink: Color, width := STROKE_WIDTH) -> Dictionary:
	var links := {}
	var starts := PackedInt32Array()
	for i in edges.size():
		var kind: String = kinds[i]
		var start := int(kind in P.COLOR_CURLS and kind[0] > kind[1])
		starts.append(start)
		for end in 2:
			var id: String = edges[i][end]
			if not links.has(id):
				links[id] = []
			links[id].append(i)
	var markers: Array[Dictionary] = []
	var clips := {}
	for i in edges.size():
		if clips.has(i) or not _has_marker(kinds[i], board):
			continue
		var kind: String = kinds[i]
		# Neutral strokes and free-direction fermions can continue either way through a port.
		var free_direction: bool = _neutral_marker(kind) or (P.matter(kind) and not board.get("directed", false))
		var span: Array[int] = [i]
		clips[i] = []
		for side in 2:
			var current := i
			while true:
				var id: String = edges[current][(starts[current] + side) % 2]
				var neighbors: Array = links[id]
				if nodes[id].role != B.PORT or neighbors.size() != 2:
					break
				var next: int = neighbors[1] if neighbors[0] == current else neighbors[0]
				if clips.has(next) or not _same_marker_kind(kinds[current], kinds[next],
						starts[current] != starts[next], board, ink):
					break
				if free_direction:
					starts[next] = (int(edges[next][1] == id) + 1 - side) % 2
				elif edges[next][(starts[next] + 1 - side) % 2] != id:
					break
				clips[next] = []
				if side == 0:
					span.push_front(next)
				else:
					span.append(next)
				current = next
		var path := PackedVector2Array()
		for index in span:
			var part: PackedVector2Array = paths[index].duplicate()
			if starts[index] == 1:
				part.reverse()
			path.append_array(part if path.is_empty() else part.slice(1))
		if kind in P.COLOR_CURLS and starts[i] == 1:
			kind = kind[1] + kind[0]
		var marks := direction_marks(path, kind, ink, board, width)
		markers.append_array(marks)
		var disks := marks.map(func(mark: Dictionary) -> PackedVector2Array: return mark.disk)
		for index in span:
			clips[index] = disks
	return {"marks": markers, "clips": clips}


static func _neutral_marker(kind: String) -> bool:
	return kind == P.Z or P.neutrino(kind)


static func _has_marker(kind: String, board: Dictionary) -> bool:
	return _neutral_marker(kind) or kind == P.W or kind in P.COLOR_CURLS \
		or (P.matter(kind) and (board.get("directed", false) or board.get("chapter", -1) == 2))


static func _same_marker_kind(a: String, b: String, reversed: bool,
		board: Dictionary, ink: Color) -> bool:
	if a in P.COLOR_CURLS:
		return b == (a[1] + a[0] if reversed else a)
	if a == b:
		return true
	if (a == P.DASH and b == P.NU_E) or (a == P.NU_E and b == P.DASH):
		return true
	var specific := b if a == B.SOLID else a
	return (a == B.SOLID or b == B.SOLID) and specific in [B.CIRCLE, P.QUARK] \
		and stroke_ink(a, board, ink) == stroke_ink(b, board, ink)


static func strand_count(kind: String, board: Dictionary) -> int:
	return P.generation(kind) if P.muon_family(kind) or board.get("bundles", false) else 1


# Playback uses the same samples as the ink. Bundles follow one of the real strands.
static func trace_path(a: Vector2, b: Vector2, kind: String, board: Dictionary,
		bend := 0.0, phase := 0.0, joins := PackedVector2Array()) -> PackedVector2Array:
	var length := a.distance_to(b)
	if length < 0.1:
		return PackedVector2Array([a, b])
	var axis := (b - a) / length
	if not P.matter(kind):
		return Path.warp(_boson_path(a, b, kind, length, axis, 8.0, phase), a, b, bend)
	var count := strand_count(kind, board)
	if count % 2 == 1:
		return Path.centerline(a, b, bend)
	return _strand_path(a, b, bend, -2.6, joins)


static func _boson_path(a: Vector2, b: Vector2, kind: String, length: float,
		axis: Vector2, amplitude: float, phase: float) -> PackedVector2Array:
	var normal := axis.orthogonal()
	var cycles := maxi(1, roundi(length / (21.0 if kind == P.CURL or kind in P.COLOR_CURLS else 25.0)))
	var height := minf(amplitude, length / 6.0)
	var path := PackedVector2Array()
	if kind == P.W or kind == P.Z:
		var scroll := fposmod(-phase, 1.0) if kind == P.W else 0.0
		var period := length / cycles
		var first := ceili(-2.0 * (scroll + 0.25))
		# Move the actual corners, so their height never depends on the sample grid.
		path.append(a)
		for i in range(first, first + 2 * cycles):
			var x := (scroll + 0.25 + float(i) * 0.5) * period
			if x <= 0.001 or x >= length - 0.001:
				continue
			var taper := minf(1.0, minf(x, length - x) / 9.0)
			var tooth := height if i % 2 == 0 else -height
			path.append(a + axis * x + normal * tooth * taper)
		path.append(b)
	else:
		var samples := cycles * WAVE_STEPS
		for i in samples + 1:
			var t := float(i) / samples
			var wave := t * TAU * cycles
			var at := a.lerp(b, t)
			if kind == P.CURL or kind in P.COLOR_CURLS:
				at += axis * height * 0.80 * sin(wave) + normal * height * (cos(wave) - 1.0)
			else:
				at += normal * sin(wave) * height
			path.append(at)
	path[-1] = b
	return path


static func direction_marks(path: PackedVector2Array, kind: String, ink: Color,
		board: Dictionary, width: float) -> Array[Dictionary]:
	if not _has_marker(kind, board):
		return []
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		lengths.append(lengths[-1] + path[i - 1].distance_to(path[i]))
	var length := lengths[-1]
	if length < 0.1 or (P.matter(kind) and length < 22.0):
		return []
	var line_ink := stroke_ink(kind, board, ink)
	if kind in P.COLOR_CURLS:
		var radius := minf(width * 2.5, length * 0.15)
		return [
			_mark(path, lengths, length * 0.5 + radius * 1.12, 1, radius, Color(P.COLORS[kind[0]], ink.a)),
			_mark(path, lengths, length * 0.5 - radius * 1.12, -1, radius, Color(P.COLORS[kind[1]], ink.a)),
		]
	var mark := _mark(path, lengths, length * 0.5, -1 if kind == P.W else 1,
		minf(width * 3.6, length * 0.3), line_ink)
	mark.neutral = _neutral_marker(kind)
	return [mark]


static func _point_at(path: PackedVector2Array, lengths: PackedFloat32Array, distance: float) -> Vector2:
	var i := clampi(lengths.bsearch(distance), 1, path.size() - 1)
	return path[i - 1].lerp(path[i], inverse_lerp(lengths[i - 1], lengths[i], distance))


static func _mark(path: PackedVector2Array, lengths: PackedFloat32Array, distance: float,
		direction: int, radius: float, ink: Color) -> Dictionary:
	var center := _point_at(path, lengths, distance)
	var delta := minf(radius * 0.25, minf(distance, lengths[-1] - distance))
	var axis := _point_at(path, lengths, distance - delta).direction_to(_point_at(path, lengths, distance + delta))
	var angle := (axis * direction).angle()
	var disk := PackedVector2Array()
	for i in 32:
		disk.append(center + Vector2.from_angle(angle + TAU * i / 32) * radius)
	return {"center": center, "angle": angle, "radius": radius, "ink": ink, "disk": disk}


static func draw_marks(canvas: CanvasItem, marks: Array[Dictionary]) -> void:
	for mark in marks:
		_draw_mark(canvas, mark)


static func _draw_mark(canvas: CanvasItem, mark: Dictionary) -> void:
	if mark.get("neutral", false):
		draw_neutral_marker(canvas, mark.center, mark.radius, mark.ink)
		return
	# Two half disks leave the triangular cutout transparent against the chamber.
	for half in 2:
		var polygon := PackedVector2Array()
		for i in 17:
			polygon.append(mark.disk[(half * 16 + i) % 32])
		var notch := [Vector2(-0.58, 0), Vector2(-0.58, 0.5), Vector2(0.77, 0)]
		if half == 1:
			notch = [Vector2(0.77, 0), Vector2(-0.58, -0.5), Vector2(-0.58, 0)]
		for point: Vector2 in notch:
			polygon.append(mark.center + point.rotated(mark.angle) * mark.radius)
		canvas.draw_colored_polygon(polygon, mark.ink)


static func draw_neutral_marker(canvas: CanvasItem, at: Vector2, radius: float, ink: Color) -> void:
	var cutout := radius * 0.55
	canvas.draw_arc(at, (radius + cutout) * 0.5, 0.0, TAU, 32, ink, radius - cutout, true)
	canvas.draw_circle(at, radius * 0.27, ink, true, -1, true)


static func draw_ink_path(canvas: CanvasItem, path: PackedVector2Array, ink: Color, width: float,
		glow := false, clips: Array = []) -> void:
	var segments: Array[PackedVector2Array] = [path]
	for disk: PackedVector2Array in clips:
		var outside: Array[PackedVector2Array] = []
		for segment in segments:
			outside.append_array(Geometry2D.clip_polyline_with_polygon(segment, disk))
		segments = outside
	for segment in segments:
		if glow:
			for layer: Vector2 in GLOW_LAYERS:
				canvas.draw_polyline(segment, Color(ink, ink.a * layer.y), width + layer.x, true)
		canvas.draw_polyline(segment, ink, width, true)


static func _strand_path(a: Vector2, b: Vector2, bend: float, offset: float,
		joins: PackedVector2Array) -> PackedVector2Array:
	var length := a.distance_to(b)
	var side := a.direction_to(b).orthogonal() * offset
	var samples := maxi(2, ceili(length / 3.0))
	var path := PackedVector2Array()
	for i in samples + 1:
		path.append(a.lerp(b, float(i) / samples) + side)
	path = Path.warp(path, a, b, bend)
	if joins.is_empty() or is_zero_approx(offset):
		return path
	# Meet the adjacent strand on its common normal, even when the track bends at a port.
	var start := a + joins[0] * offset - path[0] if joins[0] != Vector2.ZERO else Vector2.ZERO
	var end := b + joins[1] * offset - path[-1] if joins[1] != Vector2.ZERO else Vector2.ZERO
	var blend := minf(13.0, length * 0.5)
	for i in path.size():
		var distance := length * i / samples
		path[i] += start * (1.0 - smoothstep(0.0, blend, distance))
		path[i] += end * (1.0 - smoothstep(0.0, blend, length - distance))
	return path


static func _matter(canvas: CanvasItem, a: Vector2, b: Vector2,
		kind: String, ink: Color, board: Dictionary, width: float, bend: float,
		joins: PackedVector2Array, clips: Array, glow: bool) -> void:
	var line_ink := stroke_ink(kind, board, ink)
	var count := strand_count(kind, board)
	var dashed := P.neutrino(kind) or kind in P.UP_TYPE_QUARKS
	if count == 1 and not dashed:
		draw_ink_path(canvas, Path.centerline(a, b, bend), line_ink, width, glow, clips)
		for end: Vector2 in [a, b]:
			if not clips.any(func(disk: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(end, disk)):
				canvas.draw_circle(end, width / 2, line_ink, true, -1, true)
	else:
		var strand_width := width if count == 1 else width * 0.55
		for i in count:
			var offset := 5.2 * (i - (count - 1) * 0.5)
			var path := _strand_path(a, b, bend, offset, joins)
			if dashed:
				# Shared sample indices align the dashes across every strand in the bundle.
				for j in range(0, path.size() - 1, 8):
					draw_ink_path(canvas, path.slice(j, j + 5), line_ink, strand_width, glow, clips)
			else:
				draw_ink_path(canvas, path, line_ink, strand_width, glow, clips)


static func terminal(canvas: CanvasItem, at: Vector2, kind: String, ink: Color, paper: Color,
		board: Dictionary) -> void:
	if kind in [P.W, P.Z]:
		ink = stroke_ink(kind, board, ink)
	match P.shape(kind):
		B.CIRCLE:
			canvas.draw_circle(at, ELECTRON_RADIUS, ink, true, -1, true)
		B.WAVE:
			_polygon(canvas, at, 4, 14.0, PI * 0.25, ink)
		P.CURL:
			_polygon(canvas, at, 4, 13.0, 0.0, ink)
			if kind in P.COLOR_CURLS:
				for i in 2:
					var hue := kind[i]
					var tint := Color(P.COLORS[hue].lerp(paper, 0.4), ink.a)
					_color_mark(canvas, at + Vector2(8 * i - 4, 0), hue, 2.75, tint)
		P.QUARK:
			_polygon(canvas, at, 3, QUARK_RADIUS, -PI * 0.5, stroke_ink(kind, board, ink))
			if kind in P.COLORED_QUARKS:
				_color_mark(canvas, at, kind[1], 4.5, Color(paper, ink.a))


static func _color_mark(canvas: CanvasItem, at: Vector2, hue: String, radius: float, tint: Color) -> void:
	match hue:
		"r": canvas.draw_circle(at, radius, tint, true, -1, true)
		"g": _polygon(canvas, at, 3, radius, -PI * 0.5, tint)
		"b": _polygon(canvas, at, 4, radius, PI * 0.25, tint)


static func _polygon(canvas: CanvasItem, at: Vector2, sides: int, radius: float, angle: float, fill: Color) -> void:
	var points := PackedVector2Array()
	for i in sides:
		points.append(at + Vector2.from_angle(angle + TAU * i / sides) * radius)
	canvas.draw_colored_polygon(points, fill)
