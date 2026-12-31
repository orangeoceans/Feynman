extends Node2D
## An independent set of spatial drafts. Switching back leaves the campaign untouched.

signal closed
signal book_requested

const Palette := preload("res://src/game/palette.gd")
const Structure := preload("res://src/spatial/structure.gd")
const Model := preload("res://src/spatial/model.gd")
const Chapters := preload("res://src/game/chapters.gd")
const Paper := preload("res://src/game/paper.gd")
const Replay := preload("res://src/game/solution_replay.gd")
const Notation := preload("res://src/game/notation.gd")
const Chamber := preload("res://src/game/cloud_chamber.gd")
const MOUSE := -1
const IDLE := -2
const TAP := 10.0

enum Gesture { NONE, DRAW, ERASE, ORBIT, PAN, PINCH }

var palette := Palette.new()
var check_offset: Vector2:
	get:
		return palette.position + (Vector2.DOWN * 72 if completed.has(level) else Paper.EDIT_CHECK_OFFSET)
var labels := Paper.Lettering.new()
var view := Model.new()
var boards := Structure.levels()
var drafts := {}
var completed := {}
var accepted := {}
var level := 0
var draft: Structure
var chamber: Chamber
var brush := ""
var erasing := false
var rejected := false
var faults := Paper.CheckFeedback.new()
var replay: Replay
var elapsed := 0.0
var gesture := Gesture.NONE
var finger := IDLE
var touches := {}
var source := ""
var cursor := Vector2.ZERO
var anchor := Vector2.ZERO
var second_tap := false
var flash := 0.0
var blocked := ""


func _ready() -> void:
	labels.canvas = self
	labels.enabled = false
	add_child(view)
	add_child(palette)
	view.highlights.draw.connect(_draw_handles)
	open(0)


func append_pages(pages: Array, solutions: Dictionary) -> void:
	for i in boards.size():
		var page := Model.book_page(boards[i])
		page.chapter = Chapters.titles.size()
		if accepted.has(i):
			var solved := page.duplicate()
			solved.fixed = accepted[i]
			solutions[pages.size()] = Paper.Diagram.new(solved)
		pages.append(page)


func open(index: int) -> void:
	cancel()
	level = wrapi(index, 0, boards.size())
	if not drafts.has(level):
		drafts[level] = Structure.new(boards[level])
	draft = drafts[level]
	faults = Paper.CheckFeedback.new()
	brush = draft.board.brush
	palette.configure(draft.board)
	erasing = false
	_refresh()
	view.home()


func _refresh() -> void:
	replay = null
	faults.edited(draft)
	rejected = false
	flash = 0.0
	source = ""
	view.build(draft, completed.has(level))
	queue_redraw()


func cancel() -> void:
	finger = IDLE
	gesture = Gesture.NONE
	touches.clear()
	source = ""
	queue_redraw()


func _process(delta: float) -> void:
	if not source.is_empty() and not chamber.still:
		view.highlights.queue_redraw()
	if flash > 0.0:
		flash = maxf(0.0, flash - delta)
		queue_redraw()
	if replay != null:
		elapsed += delta
		if elapsed >= replay.play_time:
			_finish_replay()
		elif elapsed >= 0.0:
			view.animate(replay, elapsed)
			view.highlights.queue_redraw()


func _finish_replay() -> void:
	replay = null
	view.build(draft, completed.has(level), faults)
	queue_redraw()


func _submit() -> void:
	if finger != IDLE:
		return
	if replay != null:
		_finish_replay()
	elif completed.has(level):
		open(level + 1)
	elif draft.analysis.valid:
		source = ""
		chamber.dissolve_ink(view.imprint)
		completed[level] = true
		accepted[level] = draft.edges.duplicate(true)
		replay = Replay.new(draft)
		view.build(draft, true)
		elapsed = 0.0 if chamber.still else -0.5
		queue_redraw()
	else:
		source = ""
		rejected = true
		faults.inspect(draft)
		replay = Replay.new(draft, 0, faults.stops)
		faults.record(draft, replay.tracks, replay.impacts)
		elapsed = 0.0
		queue_redraw()


func _edit(action: String) -> void:
	if completed.has(level):
		return
	if action == "reset":
		drafts.erase(level)
		open(level)
	else:
		var edited := draft.undo() if action == "undo" else draft.redo()
		if edited:
			_refresh()


func handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if source.is_empty() and not erasing:
					closed.emit()
				cancel()
				erasing = false
			KEY_F, KEY_HOME: view.home()
			KEY_LEFT: open(level - 1)
			KEY_RIGHT: open(level + 1)
			KEY_Z: _edit("redo" if event.shift_pressed else "undo")
			KEY_Y: _edit("redo")
			KEY_R: _edit("reset")
			KEY_ENTER, KEY_SPACE: _submit()
		queue_redraw()
	elif event is InputEventScreenTouch:
		if event.canceled:
			cancel()
		elif event.pressed:
			touches[event.index] = to_local(event.position)
			if touches.size() == 1:
				_press(touches[event.index], event.index, false, event.double_tap)
			else:
				gesture = Gesture.PINCH
				source = ""
				queue_redraw()
		else:
			touches.erase(event.index)
			if gesture == Gesture.PINCH:
				if touches.is_empty():
					cancel()
			else:
				_release(to_local(event.position), event.index)
	elif event is InputEventScreenDrag and touches.has(event.index):
		if gesture == Gesture.PINCH and touches.size() == 2:
			var pair := touches.keys()
			var old: Vector2 = touches[event.index]
			var other: Vector2 = touches[pair[1] if event.index == pair[0] else pair[0]]
			var next := to_local(event.position)
			view.navigate((old + other) * 0.5, (next + other) * 0.5,
				maxf(8, next.distance_to(other)) / maxf(8, old.distance_to(other)))
			queue_redraw()
		else:
			_move(to_local(event.position), event.index)
		touches[event.index] = to_local(event.position)
	elif event is InputEventMouseButton:
		var pos := to_local(event.position)
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if event.pressed:
				view.navigate(pos, pos, pow(1.14, event.factor * (1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)))
				queue_redraw()
		elif event.pressed:
			_press(pos, MOUSE, event.shift_pressed or event.button_index != MOUSE_BUTTON_LEFT, event.double_click)
		else:
			_release(pos, MOUSE)
	elif event is InputEventMouseMotion:
		_move(to_local(event.position), MOUSE)
	elif event is InputEventMagnifyGesture:
		view.navigate(to_local(event.position), to_local(event.position), event.factor)
		queue_redraw()
	elif event is InputEventPanGesture:
		view.navigate(Vector2.ZERO, -event.delta * 18.0)
		queue_redraw()


func _controls(at: Vector2) -> bool:
	var bar := at - palette.position
	if Paper.BOOK.has_point(at):
		book_requested.emit()
	elif Paper.CHECK.has_point(at - check_offset):
		_submit()
	elif completed.has(level):
		if replay == null and Paper.RETRY.has_point(at - check_offset):
			completed.erase(level)
			_refresh()
		else:
			return false
	elif Paper.RESET.has_point(at):
		_edit("reset")
	elif Paper.UNDO.has_point(at) or Paper.REDO.has_point(at):
		_edit("undo" if Paper.UNDO.has_point(at) else "redo")
	elif Paper.ERASE.has_point(bar):
		erasing = not erasing
		source = ""
	else:
		var picked := palette.pick(bar, "" if erasing else brush)
		if picked.is_empty():
			return false
		brush = picked
		erasing = false
	return true


func _press(at: Vector2, id: int, pan: bool, double: bool) -> void:
	if finger != IDLE:
		return
	queue_redraw()
	if not pan and _controls(at):
		return
	var hit := view.pick(at)
	if double and not pan and hit.is_empty() and source.is_empty() and Model.FIELD.has_point(at):
		view.home()
		return
	anchor = at
	cursor = at
	finger = id
	if pan:
		gesture = Gesture.PAN
	elif erasing and not completed.has(level) and Model.FIELD.has_point(at) and view.erase_at(at) >= 0:
		gesture = Gesture.ERASE
	elif not completed.has(level) and not erasing and not hit.is_empty():
		gesture = Gesture.DRAW
		second_tap = not source.is_empty()
		if not second_tap:
			source = hit
	else:
		gesture = Gesture.ORBIT


func _move(at: Vector2, id: int) -> void:
	if finger != IDLE and id != finger:
		return
	if gesture == Gesture.ORBIT:
		view.turn(at - cursor)
	elif gesture == Gesture.PAN:
		view.navigate(cursor, at)
	cursor = at
	queue_redraw()


func _release(at: Vector2, id: int) -> void:
	if finger != id:
		return
	cursor = at
	var tap := anchor.distance_to(at) < TAP
	match gesture:
		Gesture.DRAW:
			if second_tap or not tap:
				var target := view.pick(at)
				if not source.is_empty() and not target.is_empty() and target != source:
					if draft.add(source, target, brush):
						chamber.disturb(chamber.to_local(to_global(view.at(target))))
						_refresh()
					else:
						anchor = view.at(source)
						blocked = target
						flash = 0.28
				source = ""
		Gesture.ERASE:
			if tap and draft.remove(view.erase_at(at)):
				_refresh()
		Gesture.ORBIT:
			if tap:
				source = ""
	finger = IDLE
	gesture = Gesture.NONE
	queue_redraw()


func _draw() -> void:
	view.highlights.queue_redraw()
	var solved := completed.has(level)
	palette.visible = not solved
	if not solved:
		Paper.edit_header(self, draft.can_undo() or draft.can_redo(), draft.can_undo(), draft.can_redo())
		palette.present(brush, erasing)
	draw_set_transform(check_offset)
	Paper.check_button(self, true, 0, solved and replay == null)
	if solved and replay == null:
		Paper.retry_button(self)
	draw_set_transform(Vector2.ZERO)
	Paper.level_number(labels, Chapters.titles.size(), level + 1)
	Paper.navigation(labels, true)


func _draw_handles() -> void:
	if completed.has(level):
		return
	var canvas := view.highlights
	var target := view.pick(cursor)
	var active := not source.is_empty() and gesture in [Gesture.NONE, Gesture.DRAW]
	if active and Model.FIELD.has_point(cursor):
		var snap := not target.is_empty() and target != source
		var end := view.at(target) if snap else cursor
		var collision := snap and draft.propose(source, target, brush).block == Structure.Block.CROSSING
		var tint := Paper.overlap_ink(-1.0 if chamber.still else chamber.seconds) if collision else Color.WHITE
		canvas.set_meta(Paper.Sketch.FRAME_KEY, view.frame)
		canvas.draw_set_transform(view.at(source), 0, Vector2.ONE * view.zoom)
		Notation.gesture_stroke(canvas, Vector2.ZERO, (end - view.at(source)) / view.zoom,
			brush, tint, draft.board, Notation.STROKE_WIDTH, 0, 0, true, collision)
		canvas.draw_set_transform(Vector2.ZERO)
	if flash > 0.0:
		canvas.draw_line(anchor, view.at(blocked), Color(Paper.INVALID_INK, flash / 0.28), 6, true)
	if rejected and replay == null and not draft.analysis.connected and faults.stops.is_empty():
		Paper.separate_pieces(canvas, view.at, draft.analysis.components, 0.0, draft.analysis.incomplete)
	var story_time := INF if replay == null else replay.story_at(elapsed)
	for id in draft.nodes:
		var selected: bool = id == source or (id == target and not erasing and gesture in [Gesture.NONE, Gesture.DRAW])
		if selected:
			canvas.draw_circle(view.at(id), 22 * view.zoom, Paper.INK, false, 2.5, true)
		if faults.marks_junction(draft, id, story_time):
			Paper.point_warning(canvas, view.at(id), draft.remaining(id), view.zoom)
