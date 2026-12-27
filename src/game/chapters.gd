extends RefCounted
## Each session receives fresh copies of the validated campaign.

const Content := preload("res://src/game/content.gd")
const Pack := preload("res://src/game/level_pack.gd")

static var catalog := Content.read("chapters")
static var titles: Array = catalog.campaign.map(func(entry): return entry.title)
static var short_names: Array = catalog.campaign.map(func(entry): return entry.short)
static var _campaign := _load_campaign()


static func all() -> Array[Dictionary]:
	return _campaign.duplicate(true)


static func _load_campaign() -> Array[Dictionary]:
	var boards: Array[Dictionary] = []
	var seen := {}
	for chapter in catalog.campaign.size():
		var name: String = catalog.campaign[chapter].id
		var records: Array = Content.read("levels/" + name).get("levels", [])
		if records.is_empty():
			push_error("No levels in chapter " + name)
			return []
		for board: Dictionary in records:
			var id: String = board.get("id", "")
			if id.is_empty() or seen.has(id):
				push_error("Missing or duplicate level ID in %s: %s" % [name, id])
				return []
			var problem := Pack.prepare(board)
			if not problem.is_empty():
				push_error("%s/%s: %s" % [name, id, problem])
				return []
			seen[id] = true
			board.chapter = chapter
			boards.append(board)
	return boards


static func starts(boards: Array[Dictionary]) -> Array[int]:
	var boundaries: Array[int] = []
	for i in boards.size():
		if i == 0 or boards[i].chapter != boards[i - 1].chapter:
			boundaries.append(i)
	boundaries.append(boards.size())
	return boundaries
