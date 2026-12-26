extends RefCounted
## Bends are signed distances from the chord to the middle of a circular arc.

const SPACING := 40.0
const OVERLAP_DISTANCE := 13.0
const PARALLEL := 0.9925
const OVERLAP_STEP := 8
const OVERLAP_LENGTH := 48
const END_INSET := 16


static func bend(edge: Array) -> float:
	return float(edge[3]) if edge.size() > 3 else 0.0


static func for_edge(nodes: Dictionary, edge: Array) -> PackedVector2Array:
	return centerline(nodes[edge[0]].at, nodes[edge[1]].at, bend(edge))


static func distance_squared(at: Vector2, path: PackedVector2Array) -> float:
	var best := INF
	for i in range(1, path.size()):
		var near := Geometry2D.get_closest_point_to_segment(at, path[i - 1], path[i])
		best = minf(best, at.distance_squared_to(near))
	return best


static func crosses(path: PackedVector2Array, other: PackedVector2Array,
		shared: PackedVector2Array) -> bool:
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		var axis := a.direction_to(b)
		var length := a.distance_to(b)
		if length < 0.01:
			continue
		for j in range(1, other.size()):
			var c := other[j - 1]
			var d := other[j]
			var hit: Variant = Geometry2D.segment_intersects_segment(a, b, c, d)
			if hit == null and absf(axis.cross(c - a)) < 0.02 and absf(axis.cross(d - a)) < 0.02:
				# Godot returns no intersection for collinear segments.
				var first := axis.dot(c - a)
				var last := axis.dot(d - a)
				var entry := maxf(0.0, minf(first, last))
				var exit := minf(length, maxf(first, last))
				if exit - entry > 0.02:
					return true
				if exit >= entry - 0.02:
					hit = a + axis * minf(entry, length)
			if hit is Vector2:
				var at_shared_node := false
				for point: Vector2 in shared:
					if hit.distance_squared_to(point) < 0.01:
						at_shared_node = true
						break
				if not at_shared_node:
					return true
	return false


static func centerline(a: Vector2, b: Vector2, rise: float) -> PackedVector2Array:
	var points := PackedVector2Array([a, b])
	if is_zero_approx(rise) or a.distance_squared_to(b) < 0.01:
		return points
	var count := maxi(8, ceili(a.distance_to(b) / 16.0))
	points.resize(count + 1)
	for i in count + 1:
		points[i] = a.lerp(b, float(i) / count)
	return warp(points, a, b, rise)


static func warp(points: PackedVector2Array, a: Vector2, b: Vector2, rise: float) -> PackedVector2Array:
	var length := a.distance_to(b)
	if is_zero_approx(rise) or length < 0.1:
		return points
	var axis := (b - a) / length
	var normal := axis.orthogonal()
	var half := length * 0.5
	var center_height := (rise * rise - half * half) / (2.0 * rise)
	var center := a.lerp(b, 0.5) + normal * center_height
	var radius := a.distance_to(center)
	var start := atan2(-center_height, -half)
	var sweep := -4.0 * atan2(rise, half)
	var mapped := PackedVector2Array()
	for point in points:
		var relative := point - a
		var angle := start + sweep * relative.dot(axis) / length
		var radial := axis * cos(angle) + normal * sin(angle)
		mapped.append(center + radial * (radius + relative.dot(normal) * signf(rise)))
	if points[0] == a:
		mapped[0] = a
	if points[-1] == b:
		mapped[-1] = b
	return mapped


static func at(a: Vector2, b: Vector2, rise: float, fraction: float) -> Vector2:
	return warp(PackedVector2Array([a.lerp(b, fraction)]), a, b, rise)[0]


static func authored(board: Dictionary, from: String, to: String, kind: String) -> float:
	for route: Array in board.get("bends", []):
		if route[2] == kind:
			if route[0] == from and route[1] == to:
				return bend(route)
			if route[0] == to and route[1] == from:
				return -bend(route)
	return 0.0


static func route(a: Vector2, b: Vector2, paths: Array, field: Rect2) -> float:
	var length := a.distance_to(b)
	if length < OVERLAP_LENGTH + END_INSET * 2:
		return 0.0
	var axis := a.direction_to(b)
	if not paths.any(func(path: PackedVector2Array) -> bool: return _overlaps(a, axis, length, path)):
		return 0.0
	var best := 0.0
	var best_score := -INF
	var orientation := 1.0 if a.x < b.x or (a.x == b.x and a.y < b.y) else -1.0
	for multiplier: float in [1.0, 1.55, -1.0, -1.55]:
		var base := clampf(length * 0.22, 32.0, 72.0)
		var rise := minf(length * 0.46, base * absf(multiplier)) * signf(multiplier) * orientation
		var score := -absf(rise) * 0.25
		for f: float in [0.05, 0.13, 0.26, 0.5, 0.74, 0.87, 0.95]:
			var point := at(a, b, rise, f)
			score += minf(_clearance(point, paths), SPACING * 1.5)
			if not field.has_point(point):
				score -= 160.0
		if score > best_score + 0.001:
			best = rise
			best_score = score
	return best


static func _overlaps(origin: Vector2, axis: Vector2, length: float, path: PackedVector2Array) -> bool:
	var run := 0
	for distance in range(END_INSET, floori(length) - END_INSET + 1, OVERLAP_STEP):
		var point := origin + axis * distance
		var close_to_segment := false
		for i in range(1, path.size()):
			var start := path[i - 1]
			var segment := path[i] - start
			var tangent := segment.normalized()
			var offset := point - start
			var along := offset.dot(tangent)
			if (absf(axis.dot(tangent)) >= PARALLEL and along >= 0.0 and along <= segment.length()
					and absf(offset.cross(tangent)) < OVERLAP_DISTANCE):
				close_to_segment = true
				break
		if close_to_segment:
			if run >= OVERLAP_LENGTH:
				return true
			run += OVERLAP_STEP
		else:
			run = 0
	return false


static func _clearance(point: Vector2, paths: Array) -> float:
	var nearest := INF
	for path: PackedVector2Array in paths:
		for i in range(1, path.size()):
			var start := path[i - 1]
			var end := path[i]
			var projection := Geometry2D.get_closest_point_to_segment(point, start, end)
			nearest = minf(nearest, point.distance_squared_to(projection))
	return sqrt(nearest)
