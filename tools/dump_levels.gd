extends SceneTree
## Run headless with a destination after -- to seed the inline editor.

const Chapters := preload("res://src/game/chapters.gd")
const Pack := preload("res://src/game/level_pack.gd")
const Paper := preload("res://src/game/paper.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Pass an output path after --.")
		quit(1)
		return
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		printerr("Could not write ", args[0])
		quit(1)
		return
	var field := Paper.FIELD
	var data: Dictionary = JSON.parse_string(Pack.encode(Chapters.all()))
	data.merge({"chapters": Chapters.short_names, "replayPolicies": Pack.B.REPLAY_POLICIES,
		"kinds": Pack.kinds(), "roles": Pack.ROLES, "flags": Pack.FLAGS,
		"maxLevels": Pack.MAX_LEVELS, "maxSize": Pack.MAX_SIZE,
		"field": [field.position.x, field.position.y, field.end.x, field.end.y]})
	file.store_string(JSON.stringify(data))
	quit()
