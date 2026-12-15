extends RefCounted
## All marks on a line render from its single edge record.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Path := preload("res://src/game/stroke_path.gd")
const ELECTRON_RADIUS := 12.0
const MUON_TRIANGLE := [Vector2(0, -17), Vector2(16, 11), Vector2(-16, 11)]
const MUON_RADIUS := 20.0
const STROKE_WIDTH := 5.0
const WAVE_STEPS := 14


static func stroke_ink(kind: String, board: Dictionary, ink: Color) -> Color:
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
		board: Dictionary, width := STROKE_WIDTH, amplitude := 8.0, bend := 0.0) -> void:
	var length := a.distance_to(b)
	if length < 0.1:
		return
	var axis := (b - a) / length
	if P.matter(kind):
		_matter(canvas, a, b, axis, kind, ink, board, width, bend)
		return
	canvas.draw_polyline(Path.warp(_boson_path(a, b, kind, length, axis, amplitude), a, b, bend), ink, width, true)
	if kind in P.COLOR_CURLS:
		var height := minf(amplitude, length / 6.0)
		var middle := Path.at(a, b, bend, 0.5)
		_color_flow(canvas, middle - axis.orthogonal() * height * 1.55, axis, kind, width, length, ink.a)


static func strand_count(kind: String, board: Dictionary) -> int:
	return P.generation(kind) if P.muon_family(kind) or board.get("bundles", false) else 1


# Playback uses the same samples as the ink. Bundles follow one of the real strands.
static func trace_path(a: Vector2, b: Vector2, kind: String, board: Dictionary, bend := 0.0) -> PackedVector2Array:
	var length := a.distance_to(b)
	if length < 0.1:
		return PackedVector2Array([a, b])
	var axis := (b - a) / length
	if not P.matter(kind):
		return Path.warp(_boson_path(a, b, kind, length, axis, 8.0), a, b, bend)
	var count := strand_count(kind, board)
	if count % 2 == 1:
		return Path.centerline(a, b, bend)
	var path := PackedVector2Array()
	var samples := maxi(2, ceili(length / 3.0))
	var parallel := P.muon_family(kind)
	for i in samples + 1:
		path.append(_strand_point(a, axis, length, length * i / samples, -2.6, parallel))
	if not parallel:
		path[-1] = b
	return Path.warp(path, a, b, bend)


static func _boson_path(a: Vector2, b: Vector2, kind: String, length: float,
		axis: Vector2, amplitude: float) -> PackedVector2Array:
	var normal := axis.orthogonal()
	var cycles := maxi(1, roundi(length / (21.0 if kind == P.CURL or kind in P.COLOR_CURLS else 25.0)))
	var height := minf(amplitude, length / 6.0)
	var path := PackedVector2Array()
	if kind == P.W or kind == P.Z:
		path.append(a)
		for i in cycles:
			var start := a + axis * length * float(i) / cycles
			var step := axis * length / cycles
			if kind == P.W:
				path.append_array(PackedVector2Array([
					start + step * 0.25 + normal * height,
					start + step * 0.75 - normal * height, start + step,
				]))
			else:
				path.append_array(PackedVector2Array([
					start + step * 0.25, start + step * 0.25 + normal * height,
					start + step * 0.75 + normal * height, start + step * 0.75,
					start + step,
				]))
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


static func _strand_point(a: Vector2, axis: Vector2, length: float, x: float, offset: float,
		parallel: bool) -> Vector2:
	# Muon strands keep their spacing across ports and underneath junction dots.
	if not parallel:
		offset *= smoothstep(0.0, 13.0, minf(x, length - x))
	return a + axis * x + axis.orthogonal() * offset


static func _matter(canvas: CanvasItem, a: Vector2, b: Vector2, axis: Vector2,
		kind: String, ink: Color, board: Dictionary, width: float, bend: float) -> void:
	var line_ink := stroke_ink(kind, board, ink)
	var count := strand_count(kind, board)
	var length := a.distance_to(b)
	var normal := axis.orthogonal()
	var dashed := P.dashed(kind)
	if count == 1 and not dashed:
		canvas.draw_polyline(Path.centerline(a, b, bend), line_ink, width, true)
		for end: Vector2 in [a, b]:
			canvas.draw_circle(end, width / 2, line_ink, true, -1, true)
	else:
		var parallel := P.muon_family(kind)
		for i in count:
			var offset := 5.2 * (i - (count - 1) * 0.5)
			var samples := maxi(2, ceili(length / 3.0))
			var path := PackedVector2Array()
			for j in samples + 1:
				if dashed and j % 8 > 4:
					continue
				var x := length * j / samples
				path.append(_strand_point(a, axis, length, x, offset, parallel))
				if dashed and j % 8 == 4:
					canvas.draw_polyline(Path.warp(path, a, b, bend), line_ink, width if count == 1 else width * 0.55, true)
					path.clear()
			if path.size() > 1:
				canvas.draw_polyline(Path.warp(path, a, b, bend), line_ink, width if count == 1 else width * 0.55, true)
	if not board.get("directed", false) or length < 22.0:
		return
	var at := Path.at(a, b, bend, 0.5)
	var head := minf(36.0, length * 0.42)
	var half_width := minf(width * 2.45, head * 0.45)
	_arrow(canvas, at + axis * head * 0.55, axis, line_ink, head, half_width)
	if board.get("bundles", false) and P.quark(kind):
		var north := normal if normal.y <= 0 else -normal
		var gap := maxf(13.0, half_width + 6.0)
		if kind in [P.UP, P.CHARM]:
			for d: int in [-4, 4]:
				canvas.draw_circle(at + north * gap + axis * d, 2.7, line_ink, true, -1, true)
		else:
			canvas.draw_circle(at - north * gap, 2.7, line_ink, true, -1, true)


static func _color_flow(canvas: CanvasItem, tail: Vector2, axis: Vector2, tag: String,
		width: float, length: float, alpha: float) -> void:
	var reach := minf(43.0, length * 0.34)
	var head := minf(25.0, reach * 0.77)
	var half_width := minf(width * 2.0, head * 0.48)
	for direction: int in [1, -1]:
		var tint := Color(P.COLORS[tag[0 if direction == 1 else 1]], alpha)
		var heading := axis * direction
		var tip := tail + heading * reach
		canvas.draw_line(tail, tip, tint, minf(width, half_width), true)
		_arrow(canvas, tip, heading, tint, head, half_width)


static func _arrow(canvas: CanvasItem, tip: Vector2, axis: Vector2, tint: Color,
		length: float, half_width: float) -> void:
	var back := tip - axis * length
	var side := axis.orthogonal() * half_width
	canvas.draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), tint)


static func terminal(canvas: CanvasItem, at: Vector2, kind: String, ink: Color, paper: Color,
		board: Dictionary) -> void:
	var shape := P.shape(kind)
	if board.get("bundles", false) and shape in [B.TRIANGLE, P.NU_M]:
		shape = P.NU_E if shape == P.NU_M else B.CIRCLE
	match shape:
		B.CIRCLE:
			canvas.draw_circle(at, ELECTRON_RADIUS, ink, true, -1, true)
		P.NU_E:
			canvas.draw_circle(at, 11, paper, true, -1, true)
			canvas.draw_arc(at, 11, -1.28, TAU - 1.86, 32, ink, 4.0, true)
		B.TRIANGLE, P.NU_M:
			var points := PackedVector2Array()
			for corner: Vector2 in MUON_TRIANGLE:
				points.append(at + corner)
			canvas.draw_colored_polygon(points, paper if shape == P.NU_M else ink)
			if shape == P.NU_M:
				var start := points[0].lerp(points[1], 0.23)
				canvas.draw_polyline(PackedVector2Array([start, points[1], points[2], points[0]]), ink, 4.2, true)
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
			_polygon(canvas, at, 6, 13.25, 0.0, stroke_ink(kind, board, ink))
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
