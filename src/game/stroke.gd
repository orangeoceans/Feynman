extends RefCounted
## Stored edges are [tail, head, kind, optional signed bend].
## W charge arrows run against the stored edge in version 1 level packs.

const P := preload("res://src/game/particles.gd")
const Path := preload("res://src/game/stroke_path.gd")


static func backwards(kind: String) -> bool:
	return kind == P.W


static func make(a: Variant, b: Variant, kind: String, rise := 0.0, flip := false) -> Array:
	var edge := [b, a, kind] if flip else [a, b, kind]
	if not is_zero_approx(rise):
		edge.append(-rise if flip else rise)
	return edge


static func gesture(a: Variant, b: Variant, kind: String, rise := 0.0) -> Array:
	return make(a, b, kind, rise, backwards(kind))


static func retype(edge: Array, kind: String, reverse := false) -> Array:
	var swap := backwards(edge[2]) != backwards(kind)
	return make(edge[0], edge[1], kind, Path.bend(edge), swap != reverse)
