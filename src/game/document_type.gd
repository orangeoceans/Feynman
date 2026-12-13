extends RefCounted
## The exported game loads these OpenType bytes directly, with no system font fallback.

static var roman := _load("lmroman10-regular")
static var italic := _load("lmroman10-italic")
static var mono := _load("lmmono10-regular")


static func _load(name: String) -> FontFile:
	var font := FontFile.new()
	font.data = FileAccess.get_file_as_bytes("res://assets/fonts/%s.otfdata" % name)
	return font
