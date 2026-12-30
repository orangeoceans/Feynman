extends RefCounted
## Versioned exchange between the game and other level authoring tools.

const B := preload("res://src/game/boards.gd")
const Path := preload("res://src/game/stroke_path.gd")
const P := preload("res://src/game/particles.gd")
const FORMAT := "feynman-levels"
const VERSION := 1
const MAX_SIZE := 1048576
const MAX_LEVELS := 128
const BASE_KINDS := ["solid", "wave", "circle", "triangle", "dash", "w", "z", "higgs", "curl", "nu_e", "nu_m",
	"quark", "charm", "strange", "up", "down", "top", "bottom", "qr", "qg", "qb", "rg", "gr", "rb", "br", "gb", "bg",
	"tau", "nu_t"]
const ROLES := ["junction", "terminal", "port"]
const FLAGS := ["directed", "reject_mismatch", "color", "bundles", "hold_incomplete",
	"free_four_way", "optional", "parallel_lines", "w_charge", "show_arrows"]
const RETIRED_OPENING := ["o-photon", "o-turn", "o-electron", "o-bridge", "o-solid", "o-p1", "o-place",
	"o-second-dot", "o-p2", "o-loop", "o-loop-rail", "o-p3"]
const RETIRED_ANTIMATTER := ["a-repair", "a-pair", "a-flip", "a-diagonals", "a-bridge", "a-crossed",
	"a-electron-pair", "a-p1", "a-p2", "a-p3"]
const RETIRED_WEAK := ["w-neutral", "w-sideways", "w-neutrino-pairs", "w-p2", "w-radiate-z", "w-p3-z",
	"w-muon", "w-dashed", "w-first-dash", "w-swap", "w-split", "w-charged-rails", "w-p1",
	"w-photon", "w-radiate", "w-p3"]
const RETIRED_STRONG := ["s-bridge", "s-fork", "s-four", "s-capacities", "s-rail",
	"s-p1", "s-p2", "s-mixed", "s-branch", "s-p3"]
const RETIRED_COLOR := ["c-swap", "c-choose", "c-p1", "c-pass", "c-tag", "c-retag",
	"c-p2", "c-fork-example", "c-fork", "c-backward", "c-p3"]
const RETIRED_FLAVOR := ["f-strands", "f-dots", "f-pilot", "f-p1", "f-p2", "f-p3", "f-bottom"]


static func kinds() -> Array:
	var particles := BASE_KINDS.duplicate()
	particles.append_array(P.FLAVORED_COLORS)
	return particles


static func encode(levels: Array, indent := "", order: Variant = null) -> String:
	var records := levels.duplicate(true)
	for board: Dictionary in records:
		for node: Dictionary in board.nodes.values():
			var at: Vector2 = node.at
			node.at = [at.x, at.y]
	var pack := {"format": FORMAT, "version": VERSION, "levels": records}
	if order != null:
		pack.order = order
	return JSON.stringify(pack, indent, true, true)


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
	var defaults := {}
	for base: Dictionary in originals:
		index[base.id] = base.chapter
		defaults[base.id] = base
	var replace: bool = pack.has("order")
	_migrate_retired(pack, index)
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
		# Older packs predate per-level presentation metadata.
		var base: Dictionary = defaults.get(board.id, {})
		for key in ["replay_policy", "show_arrows"]:
			if not board.has(key) and base.has(key):
				board[key] = base[key]
		var problem := prepare(board)
		if not problem.is_empty():
			return {"error": "%s: %s" % [board.id, problem]}
		if not board.has("replay_policy") and board.get("parallel_lines", false) \
				and board.get("species", [B.CIRCLE]) == [B.CIRCLE]:
			board.replay_policy = B.REPLAY_QED
		board.chapter = int(board.chapter)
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
	return {"levels": levels, "order": order, "replace": replace, "migrated": pack.get("migrated", [])}


static func _migrate_retired(pack: Dictionary, index: Dictionary) -> void:
	var order: Variant = pack.get("order")
	if pack.has("order") and (not order is Array or order.size() > MAX_LEVELS):
		return
	if pack.levels.size() > MAX_LEVELS:
		return
	var retired := {}
	if index.has("o-nested"):
		for id: String in RETIRED_OPENING:
			retired[id] = 0
	if index.has("a-triangle"):
		for id: String in RETIRED_ANTIMATTER:
			retired[id] = 1
	if index.has("w-z-finale"):
		for id: String in RETIRED_WEAK:
			retired[id] = 2
	if index.has("s-color-relay"):
		for id: String in RETIRED_STRONG:
			retired[id] = 3
	if index.has("c-diamond"):
		for id: String in RETIRED_COLOR:
			retired[id] = 4
	if index.has("f-maze"):
		for id: String in RETIRED_FLAVOR:
			retired[id] = 5
	var replacements := {}
	for board in pack.levels:
		if board is Dictionary and retired.has(board.get("id")) and board.get("chapter") == retired[board.id]:
			var id: String = board.id
			board.id = "draft-" + id.sha256_text().left(16)
			replacements[id] = board.id
	if order == null and not replacements.is_empty():
		pack.migrated = replacements.values()
		order = index.keys()
		var draft_chapters := {}
		for id: String in replacements:
			draft_chapters[replacements[id]] = retired[id]
		for id: String in replacements:
			var boundary: int = order.size()
			for i in order.size():
				var key: String = order[i]
				if index.get(key, draft_chapters.get(key, -1)) > retired[id]:
					boundary = i
					break
			order.insert(boundary, replacements[id])
		pack.order = order
	elif order is Array and order.any(func(id: Variant) -> bool: return retired.has(id)):
		var kept := ["o-solid-continuation", "o-wave-continuation", "a-arrow"]
		var inserted := {}
		var revised := []
		for id in order:
			if retired.has(id):
				var chapter: int = retired[id]
				if not inserted.has(chapter):
					revised.append_array(index.keys().filter(func(key: String) -> bool:
						return index[key] == chapter and key not in kept and key not in order))
					inserted[chapter] = true
				if replacements.has(id):
					revised.append(replacements[id])
			else:
				revised.append(id)
		pack.order = revised


static func _draft_id(id: String) -> bool:
	var suffix := id.trim_prefix("draft-")
	return id.begins_with("draft-") and suffix.length() == 16 and suffix == suffix.to_lower() \
		and suffix.is_valid_hex_number() and not suffix.begins_with("-") and not suffix.begins_with("+")


# Campaign files and editor imports share the same format inside each record.
static func prepare(board: Dictionary) -> String:
	var problem := validate(board)
	if not problem.is_empty():
		return problem
	for node: Dictionary in board.nodes.values():
		node.at = Vector2(node.at[0], node.at[1])
	board.free_junctions = int(board.free_junctions)
	return ""


static func validate(board: Dictionary, spatial := false) -> String:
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
		if not (_known_kind(node.get("kind")) if node.role == "terminal" else node.get("kind") == ""):
			return "Invalid particle on node %s." % id
		if spatial:
			if not coordinates(node.get("at"), 3):
				return "Node %s needs three coordinates." % id
		elif not _position(node.get("at")):
			return "Node %s is outside the board." % id
		if node.has("outgoing") and not node.outgoing is bool:
			return "Node %s needs a boolean outgoing flag." % id
		if node.has("capacity"):
			if node.role != "junction" or not _number(node.capacity) or (node.capacity != 3 and node.capacity != 4):
				return "Only junctions can specify a capacity of 3 or 4."
			node.capacity = int(node.capacity)
	if board.has("hadrons") and not _valid_hadrons(board):
		return "Use two or three distinct quark terminals per hadron and a whole charge."
	if not board.get("fixed") is Array or board.fixed.size() > 128:
		return "Expected an array of up to 128 fixed strokes."
	var pairs := {}
	for edge in board.fixed:
		if not _stroke(nodes, edge):
			return "Invalid fixed stroke. Check its endpoints and particle."
		var key := [edge[0], edge[1]]
		key.sort()
		if board.get("parallel_lines", false):
			var rise := Path.bend(edge)
			key.append(rise if key[0] == edge[0] else -rise)
		if pairs.has(key):
			return "Two fixed strokes overlap between the same points."
		pairs[key] = true
	if board.has("bends") and (not board.bends is Array or board.bends.size() > 128
			or not board.bends.all(func(edge: Variant) -> bool: return _stroke(nodes, edge) and edge.size() == 4)):
		return "Invalid curve hints."
	if not _kinds(board.get("tools")) or board.tools.is_empty() or board.tools.size() > 8 \
			or not board.get("brush") in board.tools:
		return "Choose 1–8 distinct brushes and a starting brush from that palette."
	if board.has("compare_brushes") and (not _kinds(board.compare_brushes) or board.compare_brushes.size() != 2
			or not board.compare_brushes.all(func(kind: String) -> bool: return kind in board.tools)):
		return "A comparison needs two different brushes from this board's palette."
	if not _number(board.get("free_junctions")) or board.free_junctions != floor(board.free_junctions) \
			or board.free_junctions < 0 or board.free_junctions > 8:
		return "Free junctions must be between 0 and 8."
	if board.has("replay_policy") and not board.replay_policy in B.REPLAY_POLICIES:
		return "Unknown replay policy."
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


static func _valid_hadrons(board: Dictionary) -> bool:
	if not board.hadrons is Array or not board.get("directed", false) or not board.get("color", false) \
			or not board.has("species"):
		return false
	var used := {}
	for i in board.hadrons.size():
		var group = board.hadrons[i]
		# Older editor drafts stored only a list of fixed valence terminals.
		if group is Array and not group.is_empty() and group[0] is String and board.nodes.has(group[0]):
			group = {"legs": group, "incoming": board.nodes[group[0]].at[0] < B.FIELD.get_center().x}
			board.hadrons[i] = group
		if not group is Dictionary or not group.get("incoming") is bool or not group.get("legs") is Array \
				or group.legs.size() not in [2, 3] or not valid_hadron(board.nodes, group):
			return false
		if group.has("charge"):
			var q = group.charge
			if not _number(q) or q != floor(q) or abs(q) > group.legs.size() - 1:
				return false
			group.charge = int(q)
		for id: String in group.legs:
			if used.has(id):
				return false
			used[id] = true
	return true


static func valid_hadron(nodes: Dictionary, group: Dictionary) -> bool:
	for id in group.legs:
		if not id is String or not nodes.has(id) or nodes[id].role != B.TERMINAL:
			return false
		if nodes[id].kind != P.QUARK and nodes[id].kind not in P.FLAVORED_COLORS:
			return false
	return true


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


static func _stroke(nodes: Dictionary, edge: Variant) -> bool:
	return (edge is Array and edge.size() in [3, 4] and _pair(nodes, edge[0], edge[1])
		and _known_kind(edge[2]) and (edge.size() == 3 or (_number(edge[3]) and absf(edge[3]) <= 500.0)))


static func coordinates(value: Variant, dimensions: int) -> bool:
	return value is Array and value.size() == dimensions and value.all(_number)


static func _position(at: Variant) -> bool:
	return coordinates(at, 2) and B.FIELD.grow(0.1).has_point(Vector2(at[0], at[1]))


static func _pair(nodes: Dictionary, a: Variant, b: Variant) -> bool:
	return a is String and b is String and a != b and nodes.has(a) and nodes.has(b)


static func _known_kind(value: Variant) -> bool:
	return value in BASE_KINDS or value in P.FLAVORED_COLORS


static func _kinds(values: Variant) -> bool:
	if not values is Array:
		return false
	var seen := {}
	for kind in values:
		if not _known_kind(kind) or seen.has(kind):
			return false
		seen[kind] = true
	return true
