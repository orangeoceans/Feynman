extends SceneTree

const Game := preload("res://src/scenes/main.tscn")
const Workbench := preload("res://src/spatial/workbench.gd")
const S := Workbench.Structure.S
const F := Workbench.Structure.F
const Chapters := preload("res://src/game/chapters.gd")
const Paper := Workbench.Paper
const SOLUTIONS := [
	[["a1", "b1", F], ["a2", "b2", F], ["a3", "b3", F]],
	[["b1", "b2", S], ["c1", "c2", S], ["a1", "c1", F], ["b1", "c2", F], ["b2", "d2", F]],
	[["a1", "a2", S], ["a3", "a4", S], ["a5", "a0", S], ["b0", "b1", S], ["b2", "b3", S],
		["b4", "b5", S], ["a1", "b1", F], ["a2", "b2", F], ["a4", "b4", F], ["a5", "b5", F]],
	[["a1", "a2", S], ["a3", "a0", S], ["b2", "b3", S], ["b6", "b7", S], ["c0", "c1", S],
		["c2", "c3", S], ["a1", "b2", F], ["a2", "b4", F], ["a3", "b6", F], ["b1", "c0", F],
		["b3", "c1", F], ["b7", "c3", F]],
]

var game := Game.instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _button(p: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT, double := false) -> void:
	var event := InputEventMouseButton.new()
	event.double_click = double
	event.position = game.to_global(p)
	event.pressed = pressed
	event.button_index = button
	root.push_input(event, true)


func _drag(a: Vector2, b: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	_button(a, true, button)
	var event := InputEventMouseMotion.new()
	event.position = game.to_global(b)
	event.relative = b - a
	root.push_input(event, true)
	_button(b, false, button)


func _tap(p: Vector2) -> void:
	_button(p, true)
	_button(p, false)


func _touch(id: int, at: Vector2, state: int, double := false) -> void:
	var event = InputEventScreenDrag.new() if state == 0 else InputEventScreenTouch.new()
	if state != 0:
		event.pressed = state > 0
		event.double_tap = double
	event.index = id
	event.position = game.to_global(at)
	root.push_input(event, true)


func _picking() -> void:
	var view := Workbench.Model.new()
	root.add_child(view)
	var board := Paper.Board.make([S], S)
	board.orbit = Vector2.ZERO
	for pair in [["a", Vector3(-90, 0, -30)], ["b", Vector3(90, 0, -30)],
			["c", Vector3(0, -90, 30)], ["d", Vector3(0, 90, 30)]]:
		board.nodes[pair[0]] = {"at": Vector2(pair[1].x, pair[1].y), "xyz": pair[1],
			"role": Paper.Board.JUNCTION, "kind": ""}
	var drawing := Workbench.Structure.new(board)
	_expect(drawing.add("c", "d", S) and drawing.add("a", "b", S), "projected crossing is legal")
	view.build(drawing, false)
	view.home()
	var center := view.at("a").lerp(view.at("b"), 0.5)
	_expect(view.erase_at(center) == 0 and view.erase_at(center + Vector2.RIGHT * 6) == 1,
		"prefer the front line at a crossing and the closest stroke beside it")
	view.turn(Vector2(PI / 0.008, 0))
	_expect(view.erase_at(center) == 1, "turning the structure updates picking depth")
	view.free()


func _run() -> void:
	_picking()
	game.get_node("Music").autoplay = false
	root.add_child(game)
	var campaign = game.draft
	_tap(Paper.BOOK.get_center())
	var book = game.puzzle_book
	book._show_chapter(Chapters.titles.size())
	_expect(book.rows.get_child_count() == SOLUTIONS.size(), "the book lists each spatial puzzle")
	book.rows.get_child(0).pressed.emit()
	var bench: Workbench = game.workbench
	_expect(bench.visible and not book.visible, "selecting a spatial page opens the workbench")
	var view := bench.view
	var home := view.at("a1")
	var center := Workbench.Model.FIELD.get_center()
	_tap(Paper.CHECK.get_center() + bench.check_offset)
	_expect(bench.rejected and bench.replay != null and not view.settled,
		"unfinished structures replay without accepting")
	bench._process(bench.replay.play_time)
	_expect(bench.replay == null and not bench.faults.stops.is_empty() and not view.settled,
		"spatial warnings stay attached to the draft after replay")
	_button(home, true, MOUSE_BUTTON_WHEEL_UP)
	_expect(view.zoom > 1 and view.at("a1").is_equal_approx(home), "zoom holds the cursor anchor")
	_drag(center, center + Vector2(30, 20), MOUSE_BUTTON_RIGHT)
	_expect(view.at("a1").distance_to(home + Vector2(30, 20)) < 0.01, "pan translates the projection")
	_drag(Vector2(120, 200), Vector2(520, 215))
	_expect(view.opacity("a1") > view.opacity("b3"), "turning around reverses front and back")
	_button(center, true, MOUSE_BUTTON_LEFT, true)
	_button(center, false)
	_expect(view.at("a1").is_equal_approx(home) and view.zoom == 1.0, "double-click restores the camera")
	_drag(home, center)
	_touch(2, home, 1)
	_touch(4, center, 1)
	_touch(4, center + Vector2(-115, 15), 0)
	_touch(2, home, -1)
	_touch(4, center, -1)
	_expect(view.zoom > 1 and not view.pan.is_zero_approx(), "pinch adjusts zoom and pan together")
	_expect(bench.draft.strokes.is_empty() and bench.source.is_empty() and not bench.draft.can_place(),
		"multi-touch and blank space cannot place connections or new points")
	_touch(1, center, 1, true)
	_touch(1, center, -1)
	_expect(view.at("a1").is_equal_approx(home), "double-tap restores the camera")
	_drag(home, view.at("b2"))
	_drag(view.at("a2"), view.at("b1"))
	_expect(bench.draft.strokes.size() == 1 and bench.flash > 0, "true 3D intersection flashes and is rejected")
	_tap(Paper.UNDO.get_center())
	_expect(bench.draft.strokes.is_empty(), "undo")
	_tap(Paper.REDO.get_center())
	_expect(bench.draft.strokes.size() == 1, "redo")
	_tap(Paper.ERASE.get_center() + bench.palette.position)
	_tap(home.lerp(view.at("b2"), 0.5))
	_expect(bench.draft.strokes.is_empty(), "erase an angled stroke")
	_tap(Paper.RESET.get_center())
	for i in SOLUTIONS.size():
		_expect(bench.level == i, "next advances to structure %d" % i)
		for step: Array in SOLUTIONS[i]:
			if bench.brush != step[2]:
				_tap(bench.palette.tab(Workbench.Palette.Group.family(step[2])).get_center() + bench.palette.position)
			var a := view.at(step[0])
			var b := view.at(step[1])
			if i == 0:
				_tap(a)
				_tap(b)
			elif i == 1:
				_touch(0, a, 1)
				_touch(0, b, 0)
				_touch(0, b, -1)
			else:
				_drag(a, b)
			_expect(bench.draft.strokes.has(step), "connection %s in %d" % [str(step), i])
		_expect(bench.draft.analysis.valid, "spatial solution %d" % i)
		if i == 2:
			var hit := center + Vector2(115.0934, 186.8141)
			for zoom in [1.0, 0.6, 3.0]:
				view.navigate(hit, hit, zoom)
				var pick := view.erase_at(hit)
				_expect(pick >= 0 and bench.draft.strokes[pick] == ["b0", "b1", S], "Lantern erases the targeted solid")
			view.home()
		_tap(Paper.CHECK.get_center() + bench.check_offset)
		_expect(view.settled and bench.replay != null, "accepted ink is clean")
		bench._process(0.9)
		_drag(Vector2(70, 250), Vector2(130, 300))
		if bench.replay != null:
			for track in bench.replay.tracks:
				_expect((view.position + view.actors.transform * track.points[0]).distance_to(view.at(track.from)) < 0.01,
					"the replay stays attached to the rotating model")
		bench._process(10)
		_tap(Paper.CHECK.get_center() + bench.check_offset)
	var camera := view.orbit
	_tap(Paper.BOOK.get_center())
	_expect(book.visible and book._chapter.selected == Chapters.titles.size()
		and book._solutions.has(game.boards.size()) and not bench.is_processing(),
		"the book opens on the 3D chapter with solved diagrams")
	book.hide()
	_expect(view.orbit == camera and bench.visible and bench.is_processing(), "closing restores the spatial view")
	_tap(Paper.RETRY.get_center() + bench.check_offset)
	_expect(not view.settled and bench.draft.analysis.valid, "retry restores an editable sketch")
	_tap(Paper.BOOK.get_center())
	_expect(book._solutions.has(game.boards.size()), "the last accepted drawing remains in the book during edits")
	book._show_chapter(0)
	book.rows.get_child(0).pressed.emit()
	_expect(not bench.visible and game.draft == campaign, "return to intact campaign")
	var key := InputEventKey.new()
	key.keycode = KEY_3
	key.pressed = true
	root.push_input(key, true)
	_expect(bench.visible and bench.draft.analysis.valid, "spatial drawing survives mode switch")
	game.free()
	print("Spatial playthrough finished with %d failures" % failures)
	quit(int(failures > 0))
