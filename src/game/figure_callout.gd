extends RefCounted
## Handwritten annotations live in board coordinates on the finished page.

const Diagram := preload("res://src/game/diagram.gd")
const Path := preload("res://src/game/stroke_path.gd")
const Sketch := preload("res://src/game/sketch_ink.gd")
const HAND := preload("res://assets/fonts/feynman-handwriting.ttf")
const INK := Color("#ffe2a7")


# Measure from the named endpoint regardless of the player's drawing direction.
static func target(draft: Diagram, mark: Dictionary) -> Vector2:
	var anchor = mark.anchor
	var id: String = anchor[0] if anchor is Array else anchor
	if not draft.nodes.has(id):
		return Vector2.INF
	if not mark.has("fraction"):
		return draft.nodes[id].at
	for i: int in draft.analysis.links[id]:
		var edge: Array = draft.edges[i]
		if mark.has("kind") and edge[2] != mark.kind:
			continue
		var other: String = edge[1] if edge[0] == id else edge[0]
		if anchor is Array and other != anchor[1]:
			continue
		var rise := Path.bend(edge) * (1.0 if edge[0] == id else -1.0)
		return Path.at(draft.nodes[id].at, draft.nodes[other].at, rise, mark.fraction)
	return Vector2.INF


static func draw(canvas: CanvasItem, draft: Diagram, mark: Dictionary) -> void:
	var point := target(draft, mark)
	if not point.is_finite():
		return
	# A hadron label refers to the entire bundle, including spectator lines.
	for group: Dictionary in draft.board.get("hadrons", []):
		if mark.anchor in group.legs and not mark.has("fraction"):
			point.y += -24 if mark.anchor == group.legs.front() else 24
			break
	var center := Vector2(mark.at[0], mark.at[1])
	var size := int(mark.get("size", 26 if mark.name.length() > 14 else 31))
	var half := HAND.get_string_size(mark.name, HORIZONTAL_ALIGNMENT_LEFT, -1, size) * 0.5
	canvas.draw_string(HAND, center - half + Vector2.DOWN * HAND.get_ascent(size),
		mark.name, HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK)

	var axis := center.direction_to(point)
	var gap := (half + Vector2(9, 4)) / axis.abs().max(Vector2.ONE * 0.001)
	var start := center + axis * minf(gap.x, gap.y)
	var end := point - axis * 15.0
	var control := start.lerp(end, 0.5) + axis.orthogonal() * float(mark.bend)
	_curve(canvas, start, control, end)
	var back := end.direction_to(control)
	for barb in [back.rotated(0.48) * 18, back.rotated(-0.5) * 15]:
		Sketch.ribbon(canvas, PackedVector2Array([end, end + barb]), INK, 3.0, Sketch.Brush.PEN)


static func _curve(canvas: CanvasItem, start: Vector2, control: Vector2, end: Vector2) -> void:
	var curve := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		curve.append(start.lerp(control, t).lerp(control.lerp(end, t), t))
	Sketch.ribbon(canvas, curve, INK, 3.0, Sketch.Brush.PEN)
