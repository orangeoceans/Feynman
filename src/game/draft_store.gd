extends RefCounted
## Owns the editable lineup. A patch must never replace unrelated drafts.

const B := preload("res://src/game/boards.gd")
const Pack := preload("res://src/game/level_pack.gd")
const WRITE_ERROR := "Save failed. Copy your edits from Level JSON."

var originals: Array
var defaults := {}
var order: Array
var edits := {}
var history: Array[Dictionary] = []
var warning := ""
var destination := ""


func _init(boards: Array, path: String) -> void:
	originals = boards
	for board: Dictionary in boards:
		defaults[board.id] = board
	order = defaults.keys()
	destination = path
	if path.is_empty():
		return
	# Keep damaged files intact. On restart prefer the latest working recovery.
	var backups := [path + ".bak"]
	while FileAccess.file_exists(destination):
		var error := apply(FileAccess.get_file_as_string(destination))
		if error.is_empty():
			return
		warning = "Unreadable draft preserved. Saving new edits separately."
		destination += ".recovered"
		backups.push_front(destination + ".bak")
	for backup: String in backups:
		if FileAccess.file_exists(backup) and apply(FileAccess.get_file_as_string(backup)).is_empty():
			warning = "Loaded the last good backup. " + warning
			return


func level(id: String) -> Dictionary:
	return edits.get(id, defaults.get(id, {}))


func remember(index: int) -> void:
	history.append({"order": order.duplicate(), "edits": edits.duplicate(), "index": index})
	if history.size() > 48:
		history.pop_front()


func undo() -> int:
	var previous: Dictionary = history.pop_back()
	order = previous.order
	edits = previous.edits
	return previous.index


func insert(index: int, offset: int, board: Dictionary) -> void:
	remember(index)
	var new_level := board.duplicate(true)
	var id := "draft-" + Crypto.new().generate_random_bytes(8).hex_encode()
	new_level.merge({"id": id, "nodes": {}, "fixed": [], "guide": []}, true)
	if new_level.get("replay_policy") == B.REPLAY_COMPTON:
		new_level.replay_policy = B.REPLAY_QED
	new_level.erase("tag")
	new_level.erase("place_hint")
	new_level.erase("bends")
	new_level.erase("hadrons")
	edits[id] = new_level
	order.insert(index + offset, id)


func remove(index: int) -> void:
	remember(index)
	edits.erase(order[index])
	order.remove_at(index)


func store(board: Dictionary) -> void:
	if board == defaults.get(board.id, {}):
		edits.erase(board.id)
	else:
		edits[board.id] = board.duplicate(true)


func apply(raw: String, index := -1) -> String:
	var result := Pack.decode(raw, originals)
	if result.has("error"):
		return result.error
	var replace: bool = result.get("replace", false)
	var next: Array = result.order if replace else order.duplicate()
	if not replace:
		for board: Dictionary in result.levels.values():
			if board.id in order:
				continue
			if board.id not in result.get("migrated", []):
				return "That level was deleted. Import a full lineup or undo the deletion first."
			var at := next.size()
			while at > 0 and result.levels.get(next[at - 1], level(next[at - 1])).chapter > board.chapter:
				at -= 1
			next.insert(at, board.id)
		if next.size() > Pack.MAX_LEVELS:
			return "Too many levels in the merged lineup."
	if index >= 0:
		remember(index)
	order = next
	if replace:
		edits = {}
	for board: Dictionary in result.levels.values():
		store(board)
	return ""


func save() -> String:
	if destination.is_empty():
		return ""
	var data := Pack.encode(edits.values(), "", order if order != defaults.keys() else null)
	var check := Pack.decode(data, originals)
	if check.has("error"):
		return "Draft not saved. " + check.error
	var path := ProjectSettings.globalize_path(destination)
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return WRITE_ERROR
	file.store_string(data)
	file.flush()
	var status := file.get_error()
	file.close()
	if status != OK or FileAccess.get_file_as_string(temp) != data:
		DirAccess.remove_absolute(temp)
		return WRITE_ERROR
	if FileAccess.file_exists(path):
		# Stage the backup first so a failed copy cannot destroy either good file.
		var backup := path + ".bak"
		if DirAccess.copy_absolute(path, backup + ".tmp") != OK \
				or DirAccess.rename_absolute(backup + ".tmp", backup) != OK:
			DirAccess.remove_absolute(temp)
			return WRITE_ERROR
	if DirAccess.rename_absolute(temp, path) != OK:
		return WRITE_ERROR
	if OS.has_feature("web"):
		JavaScriptBridge.force_fs_sync()
	return ""
