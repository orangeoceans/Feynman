extends RefCounted
## Read authored JSON in source order. Point order matters for picking and replay.

static func read(name: String) -> Dictionary:
	var path := "res://content/%s.json" % name
	var json := JSON.new()
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		push_error("Cannot open %s: %s" % [path, error_string(FileAccess.get_open_error())])
	elif json.parse(file.get_as_text()) != OK:
		push_error("%s line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
	elif json.data is Dictionary:
		return json.data
	else:
		push_error("Expected an object in " + path)
	return {}
