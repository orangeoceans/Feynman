extends RefCounted
## Versioned exchange between the game and other level authoring tools.

const Paper := preload("res://src/game/paper.gd")
const FORMAT := "feynman-levels"
const VERSION := 1
const MAX_SIZE := 1048576
const MAX_LEVELS := 128
const KINDS := ["solid", "wave", "circle", "triangle", "dash", "w", "z", "curl", "nu_e", "nu_m",
	"quark", "charm", "strange", "up", "down", "bottom", "qr", "qg", "qb", "rg", "gr", "rb", "br", "gb", "bg"]
const ROLES := ["junction", "terminal", "port"]
const FLAGS := ["directed", "reject_mismatch", "color", "bundles", "hold_incomplete", "free_four_way", "optional"]


static func encode(levels: Array, indent := "", order: Variant = null) -> String:
	var records := levels.duplicate(true)
	for board: Dictionary in records:
		for node: Dictionary in board.nodes.values():
			var at: Vector2 = node.at
			node.at = [at.x, at.y]
	var pack := {"format": FORMAT, "version": VERSION, "levels": records}
	if order != null:
		pack.order = order
	return JSON.stringify(pack, indent)


static func decode(raw: String, originals: Array) -> Dictionary:
	if raw.length() > MAX_SIZE:
		return {"error": "Level pack is too large."}
	var json := JSON.new()
	if json.parse(raw) != OK:
		return {"error": "JSON line %d: %s" % [json.get_error_line(), json.get_error_message()]}
	var pack = json.data
	if not pack is Dictionary or pack.get("format") != FORMAT or pack.get("version") != VERSION \
			or not pack.get("levels") is Array:
		return {"error": "Expected a Feynman level pack (version 1)."}
	var index := {}
	for base: Dictionary in originals:
		index[base.id] = base.chapter
	var order: Variant = pack.get("order")
	if pack.has("order") and (not order is Array or order.is_empty() or order.size() > MAX_LEVELS):
		return {"error": "Level order must contain 1–%d level IDs." % MAX_LEVELS}
	if pack.levels.size() > MAX_LEVELS:
		return {"error": "Too many level records."}
	var levels := {}
	for board in pack.levels:
		if not board is Dictionary or not board.get("id") is String:
			return {"error": "Each level must have an ID."}
		var chapter: Variant = board.get("chapter")
		var known := index.has(board.id)
		if levels.has(board.id) or (known and chapter != index[board.id]) or (not known and
				(order == null or not _draft_id(board.id) or not _number(chapter) or
				chapter != floor(chapter) or chapter < 0 or chapter > originals.back().chapter)):
			return {"error": "Unknown, repeated or moved level: %s." % board.id}
		var problem := _validate(board)
		if not problem.is_empty():
			return {"error": "%s: %s" % [board.id, problem]}
		for node: Dictionary in board.nodes.values():
			node.at = Vector2(node.at[0], node.at[1])
		board.chapter = int(board.chapter)
		board.free_junctions = int(board.free_junctions)
		levels[board.id] = board
	if order == null:
		return {"levels": levels}
	var seen := {}
	var last_chapter := -1
	for id in order:
		if not id is String or seen.has(id) or not (index.has(id) or levels.has(id)):
			return {"error": "Level order contains a missing or repeated level."}
		var chapter: int = index[id] if index.has(id) else levels[id].chapter
		if chapter < last_chapter:
			return {"error": "Keep levels grouped in chapter order."}
		last_chapter = chapter
		seen[id] = true
	for id in levels:
		if not seen.has(id):
			return {"error": "A level record is missing from the level order."}
	return {"levels": levels, "order": order}


static func _draft_id(id: String) -> bool:
	var suffix := id.trim_prefix("draft-")
	return id.begins_with("draft-") and suffix.length() == 16 and suffix == suffix.to_lower() \
		and suffix.is_valid_hex_number() and not suffix.begins_with("-") and not suffix.begins_with("+")


static func _validate(board: Dictionary) -> String:
	if not board.get("nodes") is Dictionary or board.nodes.size() > 64:
		return "Expected up to 64 named nodes."
	if board.has("place_hint") and not _position(board.place_hint):
		return "The placement cue must be a point inside the board."
	var nodes: Dictionary = board.nodes
	for id: String in nodes:
		var node = nodes[id]
		if id.is_empty() or id.begins_with("@") or id.length() > 40 or not node is Dictionary:
			return "Invalid node ID or record."
		if not node.get("role") in ROLES:
			return "Unknown role on node %s." % id
		if not (node.get("kind") in KINDS if node.role == "terminal" else node.get("kind") == ""):
			return "Invalid particle on node %s." % id
		if not _position(node.get("at")):
			return "Node %s is outside the board." % id
		if node.has("outgoing") and not node.outgoing is bool:
			return "Node %s needs a boolean outgoing flag." % id
		if node.has("capacity"):
			if node.role != "junction" or not _number(node.capacity) or (node.capacity != 3 and node.capacity != 4):
				return "Only junctions can specify a capacity of 3 or 4."
			node.capacity = int(node.capacity)
	if not board.get("fixed") is Array or board.fixed.size() > 128:
		return "Expected an array of up to 128 fixed strokes."
	var pairs := {}
	for edge in board.fixed:
		if not edge is Array or edge.size() != 3 or not _pair(nodes, edge[0], edge[1]) \
				or not edge[2] in KINDS:
			return "Invalid fixed stroke. Check its endpoints and particle."
		var key := [edge[0], edge[1]]
		key.sort()
		if pairs.has(key):
			return "Two fixed strokes join the same pair of nodes."
		pairs[key] = true
	if not _kinds(board.get("tools")) or board.tools.is_empty() or board.tools.size() > 8 \
			or not board.get("brush") in board.tools:
		return "Choose 1–8 distinct brushes and a starting brush from that palette."
	if board.has("compare_brushes") and (not _kinds(board.compare_brushes) or board.compare_brushes.size() != 2
			or not board.compare_brushes.all(func(kind: String) -> bool: return kind in board.tools)):
		return "A comparison needs two different brushes from this board's palette."
	if not _number(board.get("free_junctions")) or board.free_junctions != floor(board.free_junctions) \
			or board.free_junctions < 0 or board.free_junctions > 8:
		return "Free junctions must be between 0 and 8."
	for key: String in FLAGS:
		if board.has(key) and not board[key] is bool:
			return "%s must be true or false." % key
	if board.has("species") or board.has("forces"):
		if not _kinds(board.get("species")) or not _kinds(board.get("forces")) \
				or not board.get("directed") is bool:
			return "Advanced rules need species, forces and a directed flag."
	for key: String in ["guide", "tag"]:
		var pair = board.get(key)
		if not pair is Array and (board.has(key) or key == "guide"):
			return "%s must be an array." % key
		if pair == null or (key == "guide" and pair.is_empty()):
			continue
		if pair.size() != 2 or not _pair(nodes, pair[0], pair[1]):
			return "%s needs two distinct existing nodes." % key
	return ""


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


static func _position(at: Variant) -> bool:
	return (at is Array and at.size() == 2 and _number(at[0]) and _number(at[1])
		and Paper.FIELD.grow(0.1).has_point(Vector2(at[0], at[1])))


static func _pair(nodes: Dictionary, a: Variant, b: Variant) -> bool:
	return a is String and b is String and a != b and nodes.has(a) and nodes.has(b)


static func _kinds(values: Variant) -> bool:
	if not values is Array:
		return false
	var seen := {}
	for kind in values:
		if not kind in KINDS or seen.has(kind):
			return false
		seen[kind] = true
	return true
