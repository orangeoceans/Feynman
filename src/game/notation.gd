extends RefCounted
## Draw particle strokes and the direction marks shared by their continuations.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Stroke := preload("res://src/game/stroke.gd")
const Path := preload("res://src/game/stroke_path.gd")
const Sketch := preload("res://src/game/sketch_ink.gd")
const ELECTRON_RADIUS := 12.0
const QUARK_RADIUS := 19.0
const STROKE_WIDTH := 5.0
const BADGE_RADIUS_SCALE := 4.0
const WAVE_STEPS := 28
const DISK_STEPS := 32
const EM_INK := Color("#ffd45c")
const WEAK_INK := Color("#a783c6")
const BOSON_SCROLL_RATE := 0.26
const NEUTRAL_CUTOUT := 0.55


static func stroke_ink(kind: String, board: Dictionary, ink: Color) -> Color:
	if kind == B.WAVE:
		return Color(EM_INK, ink.a)
	if kind in [P.W, P.Z]:
		return Color(WEAK_INK, ink.a)
	var hue := P.quark_color(kind)
	if not hue.is_empty():
		return Color(P.COLORS[hue], ink.a)
	# On color boards, an unassigned quark must not look like an assigned red one.
	if not board.get("color", false):
		if P.quark(kind):
			return Color(P.COLORS.r, ink.a)
		if kind == B.SOLID:
			var choices := P.choices(kind, board.get("species", []))
			if not choices.is_empty() and choices.all(P.quark):
				return Color(P.COLORS.r, ink.a)
	return ink


static func scrolls(kind: String) -> bool:
	return kind == P.W or kind in P.COLOR_CURLS


static func stroke(canvas: CanvasItem, a: Vector2, b: Vector2, kind: String, ink: Color,
		board: Dictionary, width := STROKE_WIDTH, amplitude := 8.0, bend := 0.0, phase := 0.0,
		joins := PackedVector2Array(), clips: Variant = null, sketch := false, monochrome := false) -> void:
	var length := a.distance_to(b)
	if length < 0.1:
		return
	if P.gluon(kind):
		var shape := gluon_geometry(Path.centerline(a, b, bend), kind, ink, width, amplitude)
		if monochrome:
			for badge in shape.get("badges", []):
				badge.ink = ink
		paint_gluon(canvas, shape, phase, [], sketch)
		return
	var marks: Array[Dictionary] = []
	if clips == null:
		marks = direction_marks(Path.centerline(a, b, bend), kind, ink, board, width)
		clips = marks.map(func(mark: Dictionary) -> PackedVector2Array: return mark.outline)
	if monochrome:
		for mark in marks:
			mark.ink = ink
	var line_ink := ink if monochrome else stroke_ink(kind, board, ink)
	if P.matter(kind):
		_matter(canvas, a, b, kind, line_ink, board, width, bend, joins, clips, sketch)
	elif kind == P.HIGGS:
		draw_higgs(canvas, Path.centerline(a, b, bend), line_ink, width, clips, sketch)
	elif sketch and kind == B.WAVE:
		draw_ink_path(canvas, Path.centerline(a, b, bend), line_ink, width, clips, Sketch.Brush.WAVE)
	else:
		var axis := (b - a) / length
		var path := Path.warp(_boson_path(a, b, kind, length, axis, amplitude, phase, sketch), a, b, bend)
		draw_ink_path(canvas, path, line_ink, width, clips, Sketch.Brush.ZIGZAG if sketch else -1)
	draw_marks(canvas, marks, sketch)


# W strokes are stored against their displayed charge arrow in level packs.
static func gesture_stroke(canvas: CanvasItem, a: Vector2, b: Vector2, kind: String, ink: Color,
		board: Dictionary, width := STROKE_WIDTH, bend := 0.0, phase := 0.0, sketch := false, monochrome := false) -> void:
	var edge := Stroke.gesture(a, b, kind, bend)
	stroke(canvas, edge[0], edge[1], kind, ink, board, width, 8.0, Path.bend(edge), phase, PackedVector2Array(), null, sketch, monochrome)


static func diagram_marks(nodes: Dictionary, edges: Array, paths: Array, kinds: Array,
		board: Dictionary, ink: Color, width := STROKE_WIDTH) -> Dictionary:
	var links := {}
	var starts := PackedInt32Array()
	for i in edges.size():
		var kind: String = kinds[i]
		starts.append(int(kind in P.COLOR_CURLS and kind[0] > kind[1]))
		for end in 2:
			var id: String = edges[i][end]
			if not links.has(id):
				links[id] = []
			links[id].append(i)
	var markers: Array[Dictionary] = []
	var clips := {}
	var gluons := {}
	var badges := {}
	for i in edges.size():
		var kind: String = kinds[i]
		if clips.has(i) or not (P.gluon(kind) or _has_marker(kind)):
			continue
		# Neutral strokes and free-direction fermions can continue either way through a port.
		var free_direction: bool = kind == P.CURL or _neutral_marker(kind) \
			or (P.matter(kind) and not board.get("directed", false))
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
		if P.gluon(kind):
			gluons[i] = {"path": path, "kind": kind, "span": span}
			continue
		var marks := direction_marks(path, kind, ink, board, width)
		for mark in marks:
			mark.edge = i
		markers.append_array(marks)
		var disks := marks.map(func(mark: Dictionary) -> PackedVector2Array: return mark.outline)
		for index in span:
			clips[index] = disks
			badges[index] = marks
	return {"marks": markers, "clips": clips, "gluons": gluons, "badges": badges}


static func _neutral_marker(kind: String) -> bool:
	return kind in [B.WAVE, P.Z, P.HIGGS]


static func _has_marker(kind: String) -> bool:
	return _neutral_marker(kind) or kind == P.W or P.matter(kind)


static func dotted(kind: String, board: Dictionary) -> bool:
	if kind != B.SOLID:
		return P.upper_doublet_member(kind)
	var choices := P.choices(kind, board.get("species", []))
	return not choices.is_empty() and choices.all(P.upper_doublet_member)


static func _same_marker_kind(a: String, b: String, reversed: bool,
		board: Dictionary, ink: Color) -> bool:
	if a in P.COLOR_CURLS:
		return b == (a[1] + a[0] if reversed else a)
	if a == b:
		return true
	if (a == P.DASH and b == P.NU_E) or (a == P.NU_E and b == P.DASH):
		return true
	var specific := b if a == B.SOLID else a
	return (a == B.SOLID or b == B.SOLID) and (specific in [B.CIRCLE, P.QUARK] or specific in P.UP_TYPE_QUARKS) \
		and dotted(a, board) == dotted(b, board) and stroke_ink(a, board, ink) == stroke_ink(b, board, ink)


static func strand_count(kind: String, board: Dictionary) -> int:
	return 1 if P.quark(kind) and not board.get("bundles", false) else P.generation(kind)


# Playback uses the same samples as the ink. Bundles follow one of the real strands.
static func trace_path(a: Vector2, b: Vector2, kind: String, board: Dictionary,
		bend := 0.0, phase := 0.0, joins := PackedVector2Array()) -> PackedVector2Array:
	var length := a.distance_to(b)
	if length < 0.1:
		return PackedVector2Array([a, b])
	if P.gluon(kind) or kind == P.HIGGS:
		return Path.centerline(a, b, bend)
	var axis := (b - a) / length
	if not P.matter(kind):
		return Path.warp(_boson_path(a, b, kind, length, axis, 8.0, phase), a, b, bend)
	var count := strand_count(kind, board)
	if count % 2 == 1:
		return Path.centerline(a, b, bend)
	return _strand_path(a, b, bend, -2.6, joins)


static func _boson_path(a: Vector2, b: Vector2, kind: String, length: float,
		axis: Vector2, amplitude: float, phase: float, sketch := false) -> PackedVector2Array:
	var normal := axis.orthogonal()
	var cycles := maxi(1, roundi(length / 25.0))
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
			var tooth := height if i % 2 == 0 else -height
			if sketch:
				# Vary the corners by position so a scrolling W keeps its rhythm across a repeat.
				x += sin(x * 0.081) * minf(period * 0.12, minf(x, length - x) * 0.4)
				tooth *= 1.0 + 0.24 * sin(x * 0.061 + 0.4)
			var taper := minf(1.0, minf(x, length - x) / 9.0)
			path.append(a + axis * x + normal * tooth * taper)
		path.append(b)
	else:
		var samples := cycles * WAVE_STEPS
		for i in samples + 1:
			var t := float(i) / samples
			path.append(a.lerp(b, t) + normal * sin(t * TAU * cycles) * height)
	path[-1] = b
	return path


static func direction_marks(path: PackedVector2Array, kind: String, ink: Color,
		board: Dictionary, width: float) -> Array[Dictionary]:
	if not _has_marker(kind):
		return []
	var lengths := _lengths(path)
	var length := lengths[-1]
	if length < 0.1 or (P.matter(kind) and length < 22.0):
		return []
	var badge_ink := stroke_ink(kind, board, ink)
	if P.electrically_charged(kind):
		badge_ink = Color(EM_INK, ink.a)
	elif _neutral_marker(kind):
		badge_ink = Color(Color.WHITE, ink.a)
	var mark := _mark(path, lengths, length * 0.5, -1 if Stroke.backwards(kind) else 1,
		minf(width * BADGE_RADIUS_SCALE, length * 0.3), badge_ink)
	mark.neutral = _neutral_marker(kind)
	mark.plain = P.electrically_charged(kind) and P.matter(kind) \
		and not board.get("directed", false) and not board.get("show_arrows", false)
	return [mark]


# Measure along the same centerline for curves, editing and replay. A moving
# interval lights the original bars, keeping the spacing fixed as the tail clears.
static func draw_higgs(canvas: CanvasItem, path: PackedVector2Array, ink: Color, width: float,
		clips := [], sketch := false, packet := Vector2(-INF, INF)) -> void:
	var distances := _lengths(path)
	var length := distances[-1]
	if length < 0.1:
		return
	var count := maxi(1, roundi(length / (2.1 * width)))
	for i in count:
		var d := length * (i + 0.5) / count
		if d < packet.x or d > packet.y:
			continue
		var at := _point_at(path, distances, d)
		if clips.any(func(disk): return Geometry2D.is_point_in_polygon(at, disk)):
			continue
		var tangent := _tangent(path, distances, d, minf(d, 1.0))
		if sketch:
			# Stretch along the pen's long axis to use its anisotropic filter.
			Sketch.stamp(canvas, at, width * 0.66, ink, Sketch.Stamp.SQUARE, tangent.angle(), 3.0)
		else:
			var side := tangent.orthogonal() * width * 1.6
			canvas.draw_line(at - side, at + side, ink, width * 1.08, true)


static func draw_gluon(canvas: CanvasItem, path: PackedVector2Array, kind: String, ink: Color,
		width := STROKE_WIDTH, amplitude := 8.0, phase := 0.0, packets: Array[Vector2] = [],
		sketch := false) -> void:
	paint_gluon(canvas, gluon_geometry(path, kind, ink, width, amplitude), phase, packets, sketch)


static func gluon_geometry(path: PackedVector2Array, kind: String, ink: Color, width: float,
		amplitude: float) -> Dictionary:
	var lengths := _lengths(path)
	var length := lengths[-1]
	# Fractional junction coordinates can leave a subpixel preview at drag start.
	if length < 1.0:
		return {}
	var reach := minf(amplitude * 1.55, length * 0.23)
	var weight := minf(width, reach * 0.68)
	var inset := minf(length * 0.30, minf(27.0, maxf(reach * 1.45, length * 0.13)))
	var span := length - 2.0 * inset
	var pitch := span / maxi(1, roundi(span / (reach * 1.3)))
	var colored := kind in P.COLOR_CURLS
	var badges := _gluon_marks(path, lengths, kind, ink, width)
	var radius: float = badges[0].radius + weight * 0.5
	var disks := badges.map(func(badge: Dictionary) -> PackedVector2Array: return _diamond(badge.center, radius))
	var slash := _slash(reach, weight)
	# The widest part of a slash is the flat seam. Only clip near a disk's edge.
	# The clean mask needs transparent padding beyond the nominal stroke.
	var padded := _slash(reach, weight * 1.8)
	var margin := padded[0].length()
	return {"path": path, "lengths": lengths, "length": length, "ink": ink, "weight": weight,
		"inset": inset, "reach": reach, "pitch": pitch, "colored": colored, "badges": badges,
		"disks": disks, "slash": slash, "padded": padded, "outer": radius + margin,
		"inner": maxf(0.0, radius / sqrt(2.0) - margin)}


static func paint_gluon(canvas: CanvasItem, shape: Dictionary, phase: float,
		packets: Array[Vector2], sketch: bool, static_only := false) -> void:
	if shape.is_empty():
		return
	var path: PackedVector2Array = shape.path
	var lengths: PackedFloat32Array = shape.lengths
	var length: float = shape.length
	var reach: float = shape.reach
	var weight: float = shape.weight
	var pitch: float = shape.pitch
	var inset: float = shape.inset
	var ink: Color = shape.ink
	var badges: Array = shape.badges
	var colored: bool = shape.colored
	var probe := minf(reach * 0.4, inset)
	var coverage: Array[Vector2] = [Vector2(0.0, length)]
	if not packets.is_empty():
		coverage = packets
	for packet: Vector2 in coverage:
		_gluon_stub(canvas, path, lengths, Vector2(maxf(0.0, packet.x), minf(inset, packet.y)),
			ink, weight, shape, sketch)
		_gluon_stub(canvas, path, lengths, Vector2(maxf(length - inset, packet.x), minf(length, packet.y)),
			ink, weight, shape, sketch)
	for side in (0 if static_only else 2):
		# Each half follows its color flow. Extend the pattern into a short fade at each end.
		var shift := fposmod(phase if side == 0 else -phase, 1.0) * pitch if colored else 0.0
		var start := inset + shift
		var fade := pitch * 0.5
		var distance := start + floorf((inset - fade - start) / pitch) * pitch
		while distance <= length - inset + fade:
			var tint: Color = badges[side if colored else 0].ink
			tint.a *= smoothstep(-fade, 0.0, minf(distance - inset, length - inset - distance))
			tint.a *= _packet_alpha(packets, side, distance, reach * 0.6)
			if tint.a > 0.0:
				var at := _point_at(path, lengths, distance)
				var half := minf(probe, minf(distance, length - distance))
				var axis := _tangent(path, lengths, distance, half)
				_gluon_stripe(canvas, at, -axis if side == 0 else axis, tint, shape, sketch)
			distance += pitch
	for i in badges.size():
		var badge: Dictionary = badges[i]
		if packets.is_empty():
			_draw_mark(canvas, badge, sketch)
			continue
		badge = badge.duplicate()
		var tint: Color = badge.ink
		tint.a *= _packet_alpha(packets, i, badge.distance, reach * 0.6)
		if tint.a > 0.0:
			badge.ink = tint
			_draw_mark(canvas, badge, sketch)


static func _gluon_marks(path: PackedVector2Array, lengths: PackedFloat32Array,
		kind: String, ink: Color, width: float) -> Array[Dictionary]:
	var length := lengths[-1]
	var colored := kind in P.COLOR_CURLS
	var radius := minf(width * BADGE_RADIUS_SCALE, length * (0.20 if colored else 0.30))
	var badges: Array[Dictionary] = []
	for side in (2 if colored else 1):
		var direction := 1 if side == 0 else -1
		var distance := length * 0.5 + (direction * radius * 1.12 if colored else 0.0)
		var tint := Color(P.COLORS[kind[side]], ink.a) if colored else ink
		var badge := _mark(path, lengths, distance, direction, radius, tint)
		badge.distance = distance
		badge.neutral = not colored
		badge.plain = false
		badges.append(badge)
	return badges


static func _slash(reach: float, width: float) -> PackedVector2Array:
	var slope := Vector2(0.76, -1.0)
	var edge := slope.normalized().orthogonal() * (width * 0.5)
	var seam := Vector2.RIGHT * (width * 0.5 * slope.length())
	var polygon := PackedVector2Array([seam, -seam])
	for i in 9:
		polygon.append(slope * reach + edge.rotated(PI * i / 8.0))
	return polygon


static func _gluon_stripe(canvas: CanvasItem, at: Vector2, axis: Vector2, ink: Color,
		shape: Dictionary, sketch: bool) -> void:
	if axis.is_zero_approx():
		return
	var tip: Vector2 = at + (axis * 0.76 + axis.orthogonal()) * shape.reach
	var clips := []
	for i in shape.badges.size():
		var center: Vector2 = shape.badges[i].center
		if maxf(at.distance_to(center), tip.distance_to(center)) < shape.inner:
			return
		if Geometry2D.get_closest_point_to_segment(center, at, tip).distance_to(center) < shape.outer:
			clips.append(shape.disks[i])
	var mask: PackedVector2Array = shape.slash if sketch else shape.padded
	var stripe := Transform2D(axis, -axis.orthogonal(), at) * mask
	var pieces: Array[PackedVector2Array] = [stripe]
	for disk: PackedVector2Array in clips:
		var outside: Array[PackedVector2Array] = []
		for piece in pieces:
			outside.append_array(Geometry2D.clip_polygons(piece, disk))
		pieces = outside
	for piece in pieces:
		# A stripe grazing a badge can leave a zero-area fragment.
		if clips.is_empty() or not Geometry2D.triangulate_polygon(piece).is_empty():
			Sketch.stripe(canvas, piece, at, tip, shape.weight, ink, sketch)


static func _packet_alpha(packets: Array[Vector2], side: int, distance: float, feather: float) -> float:
	if packets.is_empty():
		return 1.0
	var packet := packets[mini(side, packets.size() - 1)]
	var ramp := minf(feather, (packet.y - packet.x) * 0.5)
	return smoothstep(0.0, ramp, minf(distance - packet.x, packet.y - distance)) if ramp > 0.0 else 0.0


static func _gluon_stub(canvas: CanvasItem, path: PackedVector2Array, lengths: PackedFloat32Array,
		span: Vector2, ink: Color, width: float, shape: Dictionary, sketch: bool) -> void:
	if span.y <= span.x:
		return
	var stub := PackedVector2Array([_point_at(path, lengths, span.x)])
	for i in range(lengths.bsearch(span.x, false), lengths.bsearch(span.y)):
		stub.append(path[i])
	stub.append(_point_at(path, lengths, span.y))
	var clips := []
	for i in shape.badges.size():
		if Path.distance_squared(shape.badges[i].center, stub) < shape.outer * shape.outer:
			clips.append(shape.disks[i])
	draw_ink_path(canvas, stub, ink, width, clips, Sketch.Brush.PEN if sketch else -1)


static func _lengths(path: PackedVector2Array) -> PackedFloat32Array:
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		lengths.append(lengths[-1] + path[i - 1].distance_to(path[i]))
	return lengths


static func _point_at(path: PackedVector2Array, lengths: PackedFloat32Array, distance: float) -> Vector2:
	var i := clampi(lengths.bsearch(distance), 1, path.size() - 1)
	return path[i - 1].lerp(path[i], inverse_lerp(lengths[i - 1], lengths[i], distance))


static func _mark(path: PackedVector2Array, lengths: PackedFloat32Array, distance: float,
		direction: int, radius: float, ink: Color) -> Dictionary:
	var center := _point_at(path, lengths, distance)
	var delta := minf(radius * 0.25, minf(distance, lengths[-1] - distance))
	var angle := (_tangent(path, lengths, distance, delta) * direction).angle()
	return {"center": center, "angle": angle, "radius": radius, "ink": ink, "outline": _diamond(center, radius)}


static func _tangent(path: PackedVector2Array, lengths: PackedFloat32Array, distance: float, delta: float) -> Vector2:
	return _point_at(path, lengths, distance - delta).direction_to(_point_at(path, lengths, distance + delta))


static func _diamond(center: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([center + Vector2.RIGHT * radius, center + Vector2.DOWN * radius,
		center + Vector2.LEFT * radius, center + Vector2.UP * radius])


static func _disk(center: Vector2, radius: float) -> PackedVector2Array:
	var disk := PackedVector2Array()
	for i in DISK_STEPS:
		disk.append(center + Vector2.from_angle(TAU * i / DISK_STEPS) * radius)
	return disk


static func draw_marks(canvas: CanvasItem, marks: Array[Dictionary], sketch := false) -> void:
	for mark in marks:
		_draw_mark(canvas, mark, sketch)


static func _draw_mark(canvas: CanvasItem, mark: Dictionary, sketch: bool) -> void:
	var kind := Sketch.Stamp.ARROW
	if mark.neutral:
		kind = Sketch.Stamp.RING
	elif mark.plain:
		kind = Sketch.Stamp.SQUARE
	Sketch.diamond(canvas, mark.center, mark.radius, mark.ink, kind, mark.angle, sketch)


static func draw_neutral_marker(canvas: CanvasItem, at: Vector2, radius: float, ink: Color) -> void:
	var cutout := radius * NEUTRAL_CUTOUT
	canvas.draw_arc(at, (radius + cutout) * 0.5, 0.0, TAU, 64, ink, radius - cutout, true)


static func draw_ink_path(canvas: CanvasItem, path: PackedVector2Array, ink: Color, width: float,
		clips: Array = [], brush := -1) -> void:
	var segments: Array[PackedVector2Array] = [path]
	for disk: PackedVector2Array in clips:
		var outside: Array[PackedVector2Array] = []
		for segment in segments:
			outside.append_array(Geometry2D.clip_polyline_with_polygon(segment, disk))
		segments = outside
	for segment in segments:
		if segment.size() < 2:
			continue
		if brush >= 0:
			var right := segment[0].distance_squared_to(path[0]) > segment[-1].distance_squared_to(path[-1])
			Sketch.ribbon(canvas, segment, ink, width, brush, right)
		else:
			canvas.draw_polyline(segment, ink, width, true)
		# The wave sprites include their own pressure-sensitive pen tips.
		if brush in [-1, Sketch.Brush.PEN] and ink.a == 1.0:
			for tip: Vector2 in [segment[0], segment[-1]]:
				canvas.draw_circle(tip, width * (0.42 if brush >= 0 else 0.5), ink, true, -1, true)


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
		kind: String, line_ink: Color, board: Dictionary, width: float, bend: float,
		joins: PackedVector2Array, clips: Array, sketch: bool) -> void:
	var count := strand_count(kind, board)
	var use_dots := dotted(kind, board)
	var brush := Sketch.Brush.PEN if sketch else -1
	if count == 1 and not use_dots:
		draw_ink_path(canvas, Path.centerline(a, b, bend), line_ink, width, clips, brush)
	else:
		var thickness := 1.7 if P.neutrino(kind) else 1.0
		var strand_width := width if count == 1 else width * (0.68 if use_dots else 0.55)
		for i in count:
			var offset := 5.2 * (i - (count - 1) * 0.5)
			var path := _strand_path(a, b, bend, offset, joins)
			if use_dots:
				for j in range(0, path.size(), 4):
					var at := path[j]
					if clips.any(func(disk: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, disk)):
						continue
					if sketch:
						var tangent := path[maxi(j - 1, 0)].direction_to(path[mini(j + 1, path.size() - 1)])
						Sketch.stamp(canvas, at, strand_width * 0.85, line_ink, Sketch.Stamp.DASH, tangent.angle(), thickness)
					else:
						canvas.draw_circle(at, strand_width * 0.5, line_ink, true, -1, true)
			else:
				draw_ink_path(canvas, path, line_ink, strand_width, clips, brush)


static func terminal(canvas: CanvasItem, at: Vector2, kind: String, ink: Color, paper: Color,
		board: Dictionary, sketch := false) -> void:
	if kind in [P.W, P.Z]:
		ink = stroke_ink(kind, board, ink)
	match P.shape(kind):
		B.CIRCLE:
			if sketch:
				Sketch.stamp(canvas, at, ELECTRON_RADIUS, ink)
			else:
				canvas.draw_circle(at, ELECTRON_RADIUS, ink, true, -1, true)
		B.WAVE:
			if sketch:
				Sketch.stamp(canvas, at, 11.0, ink, Sketch.Stamp.SQUARE)
			else:
				_polygon(canvas, at, 4, 14.0, PI * 0.25, ink)
		P.CURL:
			if sketch:
				Sketch.stamp(canvas, at, 10.0, ink, Sketch.Stamp.SQUARE, PI * 0.25)
			else:
				_polygon(canvas, at, 4, 13.0, 0.0, ink)
			if kind in P.COLOR_CURLS:
				for i in 2:
					var hue := kind[i]
					var tint := Color(P.COLORS[hue].lerp(paper, 0.4), ink.a)
					_color_mark(canvas, at + Vector2(8 * i - 4, 0), hue, 2.75, tint)
		P.QUARK:
			var quark_ink := stroke_ink(kind, board, ink)
			if sketch:
				Sketch.stamp(canvas, at - Vector2(0, 4), QUARK_RADIUS * 0.83, quark_ink, Sketch.Stamp.TRIANGLE)
			else:
				_polygon(canvas, at, 3, QUARK_RADIUS, -PI * 0.5, quark_ink)
			var hue := P.quark_color(kind)
			if not hue.is_empty():
				_color_mark(canvas, at, hue, 4.5, Color(paper, ink.a))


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
