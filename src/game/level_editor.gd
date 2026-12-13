extends PanelContainer
## Drafts are keyed by stable campaign ID. Only Playtest hands a board to the game.

const Pack := preload("res://src/game/level_pack.gd")
const Canvas := preload("res://src/game/editor_canvas.gd")
const Paper := preload("res://src/game/paper.gd")
const Ink := preload("res://src/game/editor_theme.gd")
const Path := preload("res://src/game/stroke_path.gd")
const P := preload("res://src/game/particles.gd")
const CHAPTERS := ["Opening", "Antiparticles", "Weak", "Strong", "Color", "Generations"]
const PATH := "user://level-drafts.json"
const SELECT := 0
const ADD := 1
const CONNECT := 2

signal closed
signal test_requested(index: int, board: Dictionary)

var originals: Array
var defaults := {}
var order: Array = []
var edits := {}
var history: Array[Dictionary] = []
var save_path := PATH
var index := -1
var board: Dictionary
var selected := ""
var edge := -1
var drag_before: Dictionary
var grip := Vector2.ZERO
var draw_from := ""
var draw_origin := Vector2.ZERO
var draw_moved := false
var mode := SELECT
var add_role := 0
var tool_kind := 2
var terminal_kind := 2
var root: VBoxContainer
var workspace: VBoxContainer
var exchange: VBoxContainer
var canvas: Canvas
var picker: OptionButton
var targets: OptionButton
var roles: OptionButton
var kinds: OptionButton
var outgoing: Button
var four: Button
var reverse: Button
var erase: Button
var undo: Button
var level_menu: PopupMenu
var mode_buttons := {}
var info: Label
var message: Label
var json: TextEdit
var paste_reply: JavaScriptObject
var paste_denied: JavaScriptObject


func _ready() -> void:
	# The parent draws the game in a fixed logical coordinate system, not a Control rect.
	size = Paper.SIZE
	theme = Ink.make()
	var panel := Ink.surface(Paper.PAPER, Paper.HAIRLINE)
	panel.content_margin_left = 40.0
	panel.content_margin_right = 40.0
	panel.content_margin_top = 26.0
	panel.content_margin_bottom = 18.0
	add_theme_stylebox_override("panel", panel)
	root = VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	var row := _row(root)
	var heading := Label.new()
	heading.text = "Level editor"
	heading.add_theme_font_size_override("font_size", 27)
	row.add_child(heading)
	picker = _options(row, "Campaign level", [])
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.item_selected.connect(open_level)
	_build_level_menu(row)
	_button(row, "Back to game", func(): closed.emit())
	workspace = VBoxContainer.new()
	workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace.add_theme_constant_override("separation", 10)
	root.add_child(workspace)
	canvas = Canvas.new()
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace.add_child(canvas)
	canvas.pressed.connect(_press)
	canvas.moved.connect(_move)
	canvas.released.connect(_finish)
	row = _row(workspace)
	info = Label.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(info)
	roles = _options(row, "Point type", Pack.ROLES)
	roles.item_selected.connect(_change_role)
	kinds = _options(row, "Particle", Pack.KINDS)
	kinds.item_selected.connect(_change_kind)
	targets = _options(row, "Find a point or stroke by name", [])
	targets.custom_minimum_size.x = 178
	targets.item_selected.connect(_pick_target)
	outgoing = _toggle(row, "Outgoing", func(value: bool): _node_flag("outgoing", value))
	four = _toggle(row, "4-way junction", func(value: bool): _node_flag("capacity", value))
	reverse = _button(row, "Reverse stroke", _reverse_edge)
	erase = _button(row, "Delete", _erase)
	row = _row(workspace)
	undo = _button(row, "Undo", _undo)
	_spacer(row)
	for value: int in [SELECT, CONNECT, ADD]:
		var tool := _button(row, ["Move", "+ Point", "Draw"][value], func(): _set_mode(value))
		tool.toggle_mode = true
		tool.custom_minimum_size.x = 111
		mode_buttons[value] = tool
	_spacer(row)
	var play := _button(row, "Playtest", _play)
	play.custom_minimum_size.x = 133
	for state: String in ["normal", "hover", "pressed"]:
		play.add_theme_stylebox_override(state, Ink.surface(Paper.INK if state == "normal" else Paper.GRAPHITE, Paper.INK))
	for color: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		play.add_theme_color_override(color, Paper.PAPER)
	_build_exchange()
	message = Label.new()
	message.add_theme_font_size_override("font_size", 16)
	message.add_theme_color_override("font_color", Paper.GRAPHITE)
	message.custom_minimum_size.y = 22
	message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	root.add_child(message)


func _build_level_menu(row: HBoxContainer) -> void:
	var menu := MenuButton.new()
	menu.text = "Level tools…"
	menu.flat = false
	menu.custom_minimum_size.y = 48.0
	row.add_child(menu)
	level_menu = menu.get_popup()
	for label: String in ["Insert before", "Insert after", "Delete level", "Restore original", "Level JSON…"]:
		level_menu.add_item(label)
	level_menu.index_pressed.connect(func(item: int):
		match item:
			0, 1: _insert_level(item)
			2: _delete_level()
			3: _restore()
			4: _open_exchange()
	)


func _spacer(row: HBoxContainer) -> void:
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)


func _set_mode(value: int) -> void:
	_release()
	mode = value
	_select("", -1)


func configure(levels: Array) -> void:
	originals = levels
	for level: Dictionary in originals:
		defaults[level.id] = level
	order = defaults.keys()
	if not save_path.is_empty() and FileAccess.file_exists(save_path):
		var result := Pack.decode(FileAccess.get_file_as_string(save_path), originals)
		if result.has("levels"):
			_install(result)
		else:
			message.text = "Saved draft could not be read. " + result.error
	_rebuild_picker()


func _rebuild_picker() -> void:
	picker.clear()
	for i in order.size():
		var level := _level(order[i])
		var label: String = level.id.substr(2).replace("-", " ").capitalize() if defaults.has(level.id) else "New level"
		picker.add_item("%02d  ·  %s / %s" % [i + 1, CHAPTERS[level.chapter], label])


func _level(id: String) -> Dictionary:
	return edits.get(id, defaults.get(id, {}))


func open_campaign_level(id: String, fallback: int) -> void:
	var at := order.find(id)
	open_level(at if at >= 0 else mini(fallback, order.size() - 1))


func open_level(value: int) -> void:
	_release()
	index = value
	picker.select(index)
	board = _level(order[index]).duplicate(true)
	tool_kind = Pack.KINDS.find(board.brush)
	mode = ADD if board.nodes.is_empty() else SELECT
	_select("", -1)
	message.text = "Draft saved on this device." if edits.has(board.id) else "Original level"
	if exchange.visible:
		_write_current_json()


func _insert_level(offset: int) -> void:
	if order.size() >= Pack.MAX_LEVELS:
		return
	_release()
	_remember()
	var at := index + offset
	var new_level := board.duplicate(true)
	var id := "draft-" + Crypto.new().generate_random_bytes(8).hex_encode()
	new_level.merge({"id": id, "nodes": {}, "fixed": [], "guide": []}, true)
	new_level.erase("tag")
	new_level.erase("place_hint")
	new_level.erase("bends")
	edits[id] = new_level
	order.insert(at, id)
	_rebuild_picker()
	open_level(at)
	_save()


func _delete_level() -> void:
	if order.size() <= 1:
		return
	_release()
	_remember()
	var removed := index
	edits.erase(board.id)
	order.remove_at(index)
	_rebuild_picker()
	open_level(mini(removed, order.size() - 1))
	_save()
	message.text = "Level %d deleted from your draft. Undo to restore it." % (removed + 1)


func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	return row


func _button(row: Node, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(88, 48)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(action)
	row.add_child(button)
	return button


func _options(row: Node, label: String, values: Array) -> OptionButton:
	var control := OptionButton.new()
	control.tooltip_text = label
	control.custom_minimum_size = Vector2(128, 48)
	control.fit_to_longest_item = false
	control.get_popup().max_size = Vector2i(600, 470)
	control.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	control.add_theme_font_size_override("font_size", 20)
	for value: String in values:
		control.add_item(value.capitalize())
	row.add_child(control)
	return control


func _toggle(row: Node, label: String, action: Callable) -> Button:
	var control := _button(row, label, func(): pass)
	control.toggle_mode = true
	control.toggled.connect(action)
	return control


func _select(node: String, stroke: int) -> void:
	selected = node
	edge = stroke
	_refresh()


func _pick_target(item: int) -> void:
	var value: Variant = targets.get_item_metadata(item)
	if mode == CONNECT and value is String and not value.is_empty():
		_connect_node(value)
		return
	_select(value if value is String else "", value if value is int else -1)


func _refresh() -> void:
	canvas.board = board
	canvas.selected = selected
	canvas.edge = edge if mode == SELECT else -1
	canvas.queue_redraw()
	targets.clear()
	targets.add_item("Find a piece…")
	targets.set_item_metadata(0, "")
	var item := 0
	for id: String in board.nodes:
		targets.add_item("%s  ·  %s" % [id, board.nodes[id].role])
		targets.set_item_metadata(targets.item_count - 1, id)
		if id == selected:
			item = targets.item_count - 1
	for i in board.fixed.size():
		if mode != SELECT:
			break
		var stroke: Array = board.fixed[i]
		targets.add_item("%s → %s  ·  %s" % stroke)
		targets.set_item_metadata(targets.item_count - 1, i)
		if i == edge:
			item = targets.item_count - 1
	targets.select(item)

	var node: Dictionary = board.nodes.get(selected, {})
	roles.visible = mode == ADD or (mode == SELECT and not node.is_empty())
	if mode == ADD:
		roles.select(add_role)
	elif not node.is_empty():
		roles.select(Pack.ROLES.find(node.role))
	if mode == CONNECT:
		kinds.select(tool_kind)
	elif mode == ADD:
		kinds.select(terminal_kind)
	elif edge >= 0:
		kinds.select(Pack.KINDS.find(board.fixed[edge][2]))
	elif node.get("role") == "terminal":
		kinds.select(Pack.KINDS.find(node.kind))
	kinds.visible = (mode == CONNECT or (mode == ADD and add_role == Pack.ROLES.find("terminal"))
		or (mode == SELECT and (edge >= 0 or node.get("role") == "terminal")))
	targets.visible = mode != ADD and (mode == CONNECT or (node.is_empty() and edge < 0))
	outgoing.visible = mode == SELECT and node.get("role") == "terminal" and board.get("directed", false)
	outgoing.set_pressed_no_signal(node.get("outgoing", false))
	outgoing.text = "Outgoing" if outgoing.button_pressed else "Incoming"
	four.visible = mode == SELECT and node.get("role") == "junction"
	four.set_pressed_no_signal(node.get("capacity", 3) == 4)
	four.text = "4-way" if four.button_pressed else "3-way"
	reverse.visible = mode == SELECT and edge >= 0
	erase.visible = mode == SELECT and (not selected.is_empty() or edge >= 0)
	erase.text = "Remove stroke" if edge >= 0 else "Remove point"
	for value: int in mode_buttons:
		mode_buttons[value].set_pressed_no_signal(value == mode)
	undo.disabled = history.is_empty()
	level_menu.set_item_disabled(0, order.size() >= Pack.MAX_LEVELS)
	level_menu.set_item_disabled(1, order.size() >= Pack.MAX_LEVELS)
	level_menu.set_item_disabled(2, order.size() <= 1)
	level_menu.set_item_disabled(3, not defaults.has(board.id) or not edits.has(board.id))
	if mode == ADD:
		info.text = "Tap an empty spot to place a %s." % Pack.ROLES[add_role]
	elif mode == CONNECT:
		info.text = "Drag between two points." if selected.is_empty() else "Tap an end point, or drag to start again."
	elif not node.is_empty():
		info.text = "%s selected · drag to move" % node.role.capitalize()
	elif edge >= 0:
		info.text = "Fixed stroke selected"
	elif board.nodes.is_empty():
		info.text = "Use + Point to start your level."
	else:
		info.text = "Drag a point to move it. Tap a piece to edit it."


func _nearest(at: Vector2) -> String:
	var node := ""
	var distance := minf(40.0, 25.0 / canvas._scale())
	for id: String in board.nodes:
		var near: float = at.distance_to(board.nodes[id].at)
		if near < distance:
			node = id
			distance = near
	return node


func _press(at: Vector2) -> void:
	var node := _nearest(at)
	if mode == ADD and node.is_empty():
		if board.nodes.size() >= 64:
			message.text = "This board already has 64 nodes."
			return
		var before := board.duplicate(true)
		var i := 1
		while board.nodes.has("n%d" % i):
			i += 1
		var role: String = Pack.ROLES[add_role]
		board.nodes["n%d" % i] = {"at": at, "role": role,
			"kind": Pack.KINDS[terminal_kind] if role == "terminal" else ""}
		selected = "n%d" % i
		mode = SELECT
		_record(before)
	elif mode == ADD:
		info.text = "Tap a little farther from that point."
	elif mode == CONNECT:
		if node.is_empty():
			_select("", -1)
		else:
			draw_from = node
			draw_origin = at
			_clear_preview()
			canvas.preview_from = node
			canvas.preview_to = board.nodes[node].at
			canvas.preview_kind = Pack.KINDS[tool_kind]
	elif mode == SELECT:
		var nearby := -1
		if node.is_empty():
			var distance := minf(26.0, 14.0 / canvas._scale())
			for i in board.fixed.size():
				var path := Path.for_edge(board.nodes, board.fixed[i])
				for j in range(1, path.size()):
					var point := Geometry2D.get_closest_point_to_segment(at, path[j - 1], path[j])
					if at.distance_to(point) < distance:
						distance = at.distance_to(point)
						nearby = i
		_select(node, nearby)
		drag_before = board.duplicate(true) if not node.is_empty() else {}
		if not drag_before.is_empty():
			grip = board.nodes[node].at - at


func _connect_node(node: String) -> void:
	if selected.is_empty() or selected == node:
		_select(node if selected.is_empty() else "", -1)
		return
	var kind: String = Pack.KINDS[tool_kind]
	for stroke: Array in board.fixed:
		if selected in [stroke[0], stroke[1]] and node in [stroke[0], stroke[1]] and (
				not board.get("parallel_lines", false) or P.matter(stroke[2]) == P.matter(kind)):
			message.text = "Those nodes already share a stroke."
			_select("", -1)
			return
	if board.fixed.size() >= 128:
		message.text = "This board already has 128 fixed strokes."
		return
	var before := board.duplicate(true)
	var stroke := [selected, node, kind]
	var rise := canvas.route(selected, board.nodes[node].at, node, kind)
	if not is_zero_approx(rise):
		stroke.append(rise)
	board.fixed.append(stroke)
	selected = ""
	edge = board.fixed.size() - 1
	_record(before)


func _move(at: Vector2) -> void:
	if not draw_from.is_empty() and (draw_moved or at.distance_to(draw_origin) > 9.0):
		draw_moved = true
		var target := _nearest(at)
		canvas.preview_from = draw_from
		canvas.snap = target if target != draw_from else ""
		canvas.preview_to = at if canvas.snap.is_empty() else board.nodes[canvas.snap].at
		canvas.preview_kind = Pack.KINDS[tool_kind]
		canvas.queue_redraw()
	elif not drag_before.is_empty() and board.nodes.has(selected):
		board.nodes[selected].at = (at + grip).clamp(Paper.FIELD.position, Paper.FIELD.end)
		canvas.queue_redraw()


func _finish(at: Vector2) -> void:
	var origin := draw_from
	var dragged := draw_moved or at.distance_to(draw_origin) > 9.0
	_release()
	if origin.is_empty():
		return
	if not dragged:
		_connect_node(origin)
		return
	var target := _nearest(at) if Paper.FIELD.has_point(at) else ""
	if target.is_empty() or target == origin:
		_select("", -1)
		message.text = "No stroke added. Drop on another point."
		return
	selected = origin
	_connect_node(target)


func _clear_preview() -> void:
	draw_moved = false
	canvas.preview_from = ""
	canvas.snap = ""
	canvas.queue_redraw()


func _release() -> void:
	draw_from = ""
	_clear_preview()
	if not drag_before.is_empty():
		var before := drag_before
		drag_before = {}
		_record(before)


func _unhandled_key_input(event: InputEvent) -> void:
	if not workspace.is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_Z and (event.ctrl_pressed or event.meta_pressed):
		_undo()
	elif event.keycode == KEY_DELETE and mode == SELECT and (not selected.is_empty() or edge >= 0):
		_erase()
	elif event.keycode == KEY_ESCAPE:
		_release()
		_select("", -1)
	else:
		return
	get_viewport().set_input_as_handled()


func _change_role(value: int) -> void:
	if mode == ADD:
		add_role = value
		_refresh()
		return
	if selected.is_empty():
		return
	var before := board.duplicate(true)
	var node: Dictionary = board.nodes[selected]
	node.role = Pack.ROLES[value]
	node.kind = (Pack.KINDS[terminal_kind] if node.kind.is_empty() else node.kind) if node.role == "terminal" else ""
	if node.role != "terminal":
		node.erase("outgoing")
	if node.role != "junction":
		node.erase("capacity")
	_record(before)


func _change_kind(value: int) -> void:
	if mode == ADD:
		terminal_kind = value
		return
	if mode == CONNECT:
		tool_kind = value
		_refresh()
		return
	var before := board.duplicate(true)
	if edge >= 0:
		board.fixed[edge][2] = Pack.KINDS[value]
	elif not selected.is_empty() and board.nodes[selected].role == "terminal":
		board.nodes[selected].kind = Pack.KINDS[value]
	_record(before)


func _node_flag(key: String, value: bool) -> void:
	if selected.is_empty():
		return
	var before := board.duplicate(true)
	if key == "capacity":
		board.nodes[selected][key] = 4 if value else 3
	else:
		board.nodes[selected][key] = value
	_record(before)


func _reverse_edge() -> void:
	if edge < 0:
		return
	var before := board.duplicate(true)
	var stroke: Array = board.fixed[edge]
	board.fixed[edge] = [stroke[1], stroke[0], stroke[2], -Path.bend(stroke)] if stroke.size() > 3 \
		else [stroke[1], stroke[0], stroke[2]]
	_record(before)


func _erase() -> void:
	var before := board.duplicate(true)
	if edge >= 0:
		board.fixed.remove_at(edge)
	elif not selected.is_empty():
		board.nodes.erase(selected)
		board.fixed = board.fixed.filter(func(stroke: Array): return selected not in stroke.slice(0, 2))
		if board.has("bends"):
			board.bends = board.bends.filter(func(stroke: Array): return selected not in stroke.slice(0, 2))
		if selected in board.guide:
			board.guide = []
		if selected in board.get("tag", []):
			board.erase("tag")
	selected = ""
	edge = -1
	_record(before)


func _remember() -> void:
	history.append({"order": order.duplicate(), "edits": edits.duplicate(), "index": index})
	if history.size() > 48:
		history.pop_front()


func _store(after: Dictionary) -> void:
	if after == defaults.get(after.id, {}):
		edits.erase(after.id)
	else:
		edits[after.id] = after.duplicate(true)


func _record(before: Dictionary) -> void:
	if before != board:
		_remember()
		_store(board)
		_save()
	_refresh()


func _undo() -> void:
	_release()
	if history.is_empty():
		return
	var previous: Dictionary = history.pop_back()
	order = previous.order
	edits = previous.edits
	_rebuild_picker()
	open_level(previous.index)
	_save()
	message.text = "Edit undone."


func _restore() -> void:
	var before := board
	board = defaults[board.id].duplicate(true)
	selected = ""
	edge = -1
	_record(before)


func _save() -> void:
	message.text = "Draft saved on this device."
	if save_path.is_empty():
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		message.text = "Could not save locally. Copy your edits from Level JSON."
	else:
		file.store_string(Pack.encode(edits.values(), "", order if order != defaults.keys() else null))
		file.close()
		if OS.has_feature("web"):
			JavaScriptBridge.force_fs_sync()


func _build_exchange() -> void:
	exchange = VBoxContainer.new()
	exchange.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(exchange)
	var row := _row(exchange)
	_button(row, "Current level", _write_current_json)
	_button(row, "All edits", func(): _write_json(edits.values(), order))
	_button(row, "Copy JSON", func(): DisplayServer.clipboard_set(json.text))
	_button(row, "Paste JSON", _paste_json)
	_button(row, "Apply JSON", _apply_json)
	_button(row, "Back to board", func():
		exchange.hide()
		workspace.show()
	)
	json = TextEdit.new()
	json.size_flags_vertical = Control.SIZE_EXPAND_FILL
	json.placeholder_text = "Paste a version 1 Feynman level pack."
	json.add_theme_font_size_override("font_size", 19)
	exchange.add_child(json)
	exchange.hide()


func _open_exchange() -> void:
	workspace.hide()
	exchange.show()
	_write_current_json()


func _write_current_json() -> void:
	if defaults.has(board.id):
		_write_json([board])
	else:
		_write_json(edits.values(), order)
		message.text = "New levels are shared with the full draft lineup."


func _write_json(levels: Array, lineup: Variant = null) -> void:
	json.text = Pack.encode(levels, "  ", lineup)
	message.text = "Edit or paste JSON, then Apply JSON."


func _paste_json() -> void:
	if not OS.has_feature("web"):
		_receive_paste([DisplayServer.clipboard_get()])
		return
	var clipboard: Variant = JavaScriptBridge.get_interface("navigator").clipboard
	if clipboard == null:
		message.text = "Paste directly into the text field."
		return
	paste_reply = JavaScriptBridge.create_callback(_receive_paste)
	paste_denied = JavaScriptBridge.create_callback(func(_args: Array):
		message.text = "Clipboard unavailable. Paste directly into the text field."
	)
	clipboard.readText().then(paste_reply, paste_denied)


func _receive_paste(args: Array) -> void:
	if not exchange.is_visible_in_tree():
		return
	if args.is_empty() or str(args[0]).is_empty():
		message.text = "Clipboard is empty."
	else:
		json.text = str(args[0])
		message.text = "Pasted JSON. Choose Apply JSON to update the drafts."


func _apply_json() -> void:
	var result := Pack.decode(json.text, originals)
	if result.has("error"):
		message.text = result.error
		return
	if not result.has("order") and result.levels.keys().any(func(id: String): return id not in order):
		message.text = "That level was deleted. Import a full lineup or undo the deletion first."
		return
	_remember()
	var id: String = board.id
	_install(result)
	_rebuild_picker()
	open_campaign_level(id, index)
	_save()
	message.text = "Applied %d level(s) to your local drafts." % result.levels.size()


func _install(result: Dictionary) -> void:
	if result.has("order"):
		order = result.order
		edits = {}
	for after: Dictionary in result.levels.values():
		_store(after)


func _play() -> void:
	_release()
	var result := Pack.decode(Pack.encode([board], "", [board.id]), originals)
	if result.has("error"):
		message.text = result.error
		return
	test_requested.emit(index, board.duplicate(true))
