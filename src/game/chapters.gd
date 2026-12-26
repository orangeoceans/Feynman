extends RefCounted
## Ordered campaign catalog. Each builder returns fresh boards with stable IDs.

const Opening := preload("res://src/game/opening_levels.gd")
const Antimatter := preload("res://src/game/antimatter_levels.gd")
const Strong := preload("res://src/game/strong_levels.gd")
const Mixed := preload("res://src/game/mixed_levels.gd")
const Flavor := preload("res://src/game/flavor_levels.gd")
const Weak := preload("res://src/game/weak_levels.gd")

static var catalog := [
	{"title": "Electromagnetism", "short": "Opening", "build": Opening.all},
	{"title": "Matter and antimatter", "short": "Antiparticles", "build": Antimatter.all},
	{"title": "Weak interactions", "short": "Weak", "build": Weak.all},
	{"title": "Strong interactions", "short": "Strong", "build": Strong.strong},
	{"title": "Gluons", "short": "Gluons", "build": Strong.gluons},
	{"title": "Flavor", "short": "Flavor", "build": Flavor.all},
	{"title": "Mixed interactions", "short": "Mixed Interactions", "build": Mixed.all},
]
static var titles := catalog.map(func(entry): return entry.title)
static var short_names := catalog.map(func(entry): return entry.short)


static func all() -> Array[Dictionary]:
	var boards: Array[Dictionary] = []
	var seen := {}
	for chapter in catalog.size():
		for board: Dictionary in catalog[chapter].build.call():
			assert(not board.id.is_empty() and not seen.has(board.id), "Duplicate or missing ID: " + board.id)
			seen[board.id] = true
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
