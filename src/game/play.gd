extends Node2D

const BookFlight := preload("res://src/game/book_flight.gd")
const Palette := preload("res://src/game/palette.gd")
const LiveInk := preload("res://src/game/live_ink.gd")
const Session := preload("res://src/game/play_session.gd")
const Workbench := preload("res://src/spatial/workbench.gd")
const Chapters := preload("res://src/game/chapters.gd")
const Boards := preload("res://src/game/boards.gd")
const Diagram := preload("res://src/game/diagram.gd")
const Chamber := preload("res://src/game/cloud_chamber.gd")
const Paper := preload("res://src/game/paper.gd")
const LevelEditor := preload("res://src/game/level_editor.gd")
const LevelPicker := preload("res://src/game/level_picker.gd")
const PuzzleBook := preload("res://src/game/puzzle_book.gd")
const Replay := preload("res://src/game/solution_replay.gd")
const Notation := preload("res://src/game/notation.gd")
const P := preload("res://src/game/particles.gd")
const FigureNote := preload("res://src/game/figure_note.gd")
const Poem := preload("res://src/game/poem_interlude.gd")

const MOUSE := -1
const IDLE := -2
const SNAP := 27.0
const TAP := 12.0
const COMPARE_TIME := 1.05
const CROSSING_FLASH := 0.28
const INK_POLISH := 0.13
const INK_FRAME_TIME := 0.18
const PAGE_FADE := 0.46
const PAGE_DISSOLVE := BookFlight.DURATION
const SOLVE_PAUSE := 0.5

enum Interlude { DISSOLVE, READ, LEAVE }

var _book_flight := BookFlight.new()
var _book_return: Session
var _palette := Palette.new()
var _live := LiveInk.new()
var session := Session.new()
var level: int:
	get: return session.level
var draft: Diagram:
	get: return session.draft
var solved: bool:
	get: return session.solved
var replay: Replay:
	get: return session.replay
var figure: FigureNote:
	get: return session.figure
var brush: String:
	get: return session.brush
	set(value): session.brush = value
var crossing_time: float:
	get: return session.crossing_time
var crossing_path: PackedVector2Array:
	get: return session.crossing_path

var workbench: Workbench
var boards := Chapters.all()
var completed: Array = []
var chapter_starts := Chapters.starts(boards)
var solutions := {}
var book_solutions := {}
var debug_tools := false
var show_hints := false
var show_notes := true
var typeout := true
var _ink_frame := 0
var _ink_elapsed := 0.0
var _pulse_time := 0.0
var _pulse := 0.0
var chamber: Chamber
var _last_emitter := ""
var _options := _launch_options()
var poem: Poem
var _poem_levels := {}
var _next_level := -1
var _interlude := Interlude.DISSOLVE
var _interlude_elapsed := 0.0
var _poem_ready := false
# Center between the visible header and the tallest option strip, independent of the active tab.
var _board_center_y := 0.0
var diagram_offset: Vector2:
	get:
		var bottom := _palette.panel_top + _palette.position.y
		var shift := roundf((Paper.LEVEL_BASELINE + bottom) * 0.5 - _board_center_y)
		return Vector2.DOWN * shift * _edit_weight()
var check_offset: Vector2:
	get:
		return (_palette.position + Paper.EDIT_CHECK_OFFSET) * _edit_weight()
@onready var _replay_group: CanvasGroup = $ReplayDiagram
@onready var _replay_ink: Node2D = $ReplayDiagram/Ink
@onready var _replay_sketch: Node2D = $ReplayDiagram/Sketch
var _replay_board: Diagram
var editor: LevelEditor
var level_picker: LevelPicker
var puzzle_book: PuzzleBook
var _book_transition: Tween
var _book_ink := 0.0
var campaign: Session
var playtesting := false

var finger := IDLE
var source := ""
var pointer := Vector2.ZERO
var hover := ""
var _hover_button := -1
var press_at := Vector2.ZERO
var aiming := false
var tag_picker := false
var selected_stroke := -1
var edit_at := Vector2.ZERO


func _enter_tree() -> void:
	# Select the static path before the chamber allocates render targets.
	chamber = $CloudChamber
	chamber.still = "motion=0" in _options or "--no-motion" in _options or _reduced_motion()


func _ready() -> void:
	add_child(_live)
	add_child(_palette)
	add_child(_book_flight)
	debug_tools = debug_tools or "--debug" in _options or "debug=1" in _options
	show_hints = show_hints or "--hints" in _options or "hints=1" in _options
	show_notes = not show_hints and "captions=0" not in _options and "--no-captions" not in _options
	typeout = not chamber.still and "typeout=0" not in _options and "--no-typeout" not in _options
	chamber.lettering.canvas = self
	chamber.diagram_track_requested.connect(_emit_diagram_track)
	chamber.button_vapor_origin = _button_vapor_origin
	_replay_ink.draw.connect(_draw_replay_board)
	_replay_sketch.draw.connect(_draw_replay_sketch)
	get_viewport().size_changed.connect(_layout)
	_layout()
	completed.resize(boards.size())
	completed.fill(false)
	poem = Poem.new()
	poem.hide()
	poem.stanza_shown.connect(chamber.lettering.stanza)
	poem.visibility_changed.connect(func(): chamber.reading_poem = poem.is_visible_in_tree())
	add_child(poem)
	_open(_startup_level(_options))
	if "--spatial" in _options or "spatial=1" in _options:
		_toggle_spatial()


func _spatial() -> bool:
	return workbench != null and workbench.visible


func _prepare_workbench() -> void:
	if workbench == null:
		workbench = Workbench.new()
		workbench.chamber = chamber
		workbench.hide()
		workbench.set_process(false)
		workbench.closed.connect(_toggle_spatial)
		workbench.book_requested.connect(_open_puzzle_book)
		add_child(workbench)


func _toggle_spatial() -> void:
	_cancel()
	chamber.clear_diagram()
	_prepare_workbench()
	workbench.cancel()
	workbench.visible = not workbench.visible
	workbench.set_process(workbench.visible)
	queue_redraw()


func _edit_weight() -> float:
	if not solved:
		return 1.0
	if replay == null or chamber.still:
		return 0.0
	return 1.0 - replay.entrance(replay.story_at(_playback_elapsed()))


func _layout() -> void:
	var extent := get_viewport_rect().size
	position = (extent - Paper.SIZE) * 0.5
	chamber.position = extent * 0.5 - position
	chamber.resize(extent)
	queue_redraw()
	if workbench != null:
		workbench.queue_redraw()


func _launch_options() -> PackedStringArray:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.get_interface("window").location.search).trim_prefix("?").split("&")
	return OS.get_cmdline_user_args()


func _reduced_motion() -> bool:
	if not OS.has_feature("web"):
		return false
	return JavaScriptBridge.get_interface("window").matchMedia("(prefers-reduced-motion: reduce)").matches


func _startup_level(options: PackedStringArray) -> int:
	if debug_tools:
		for option: String in options:
			var key := option.trim_prefix("--")
			if key.begins_with("level=") and key.substr(6).is_valid_int():
				var number := int(key.substr(6))
				if number >= 1 and number <= boards.size():
					return number - 1
	return 0


func _open(index: int) -> void:
	_next_level = -1
	poem.hide()
	self_modulate.a = 1.0
	_book_flight.hide()
	if _book_return != null and _book_return.level == index:
		_show_session(_book_return)
		_book_return = null
		return
	if not solutions.has(index):
		_book_return = null
	_start(boards[index], solutions.get(index), index)


func _advance() -> void:
	_cancel()
	_next_level = _next_required()
	_interlude = Interlude.DISSOLVE
	_interlude_elapsed = 0.0
	_poem_ready = false
	if not chamber.still:
		_book_flight.launch(draft, session.boson_phase)
		chamber.dissolve_ink(_draw_departing_page)
	else:
		_step_interlude(0.0)


func _step_interlude(dt: float) -> void:
	_interlude_elapsed += dt
	match _interlude:
		Interlude.DISSOLVE:
			_book_flight.seek(_interlude_elapsed, chamber)
			if chamber.still or _interlude_elapsed >= PAGE_DISSOLVE:
				if _book_return != null:
					_open(_next_level)
					if not _can_advance():
						return
					# The interrupted puzzle was already solved but its poem is still due.
					_next_level = _next_required()
				_interlude = Interlude.READ
				_interlude_elapsed = 0.0
				self_modulate.a = 1.0
				poem.modulate.a = 1.0
				poem.present(not chamber.still)
				_poem_ready = _poem_levels.has(level) or not poem.has_next
			else:
				self_modulate.a = 1.0 - smoothstep(0.0, PAGE_FADE, _interlude_elapsed)
		Interlude.READ:
			if not _poem_ready and _interlude_elapsed >= poem.next_delay:
				_poem_levels[level] = true
				poem.reveal(not chamber.still)
				_poem_ready = true
			else:
				return
		Interlude.LEAVE:
			if chamber.still or _interlude_elapsed >= poem.fade_out_seconds:
				_open(_next_level)
			else:
				poem.modulate.a = 1.0 - smoothstep(0.0, poem.fade_out_seconds, _interlude_elapsed)
	queue_redraw()


func _start(board: Dictionary, solution: Diagram = null, index := -1) -> void:
	var next := Session.new()
	next.start(level if index < 0 else index, board, show_notes, solution)
	_show_session(next)


func _show_session(next: Session) -> void:
	chamber.clear_diagram()
	session = next
	_board_center_y = Paper.diagram_center_y(draft.board)
	_palette.configure(draft.board)
	_last_emitter = ""
	_cancel()


func _emit_diagram_track() -> void:
	if _spatial() or replay != null or _next_level >= 0 or (is_instance_valid(editor) and editor.visible):
		return
	# Only use identities the player can already see. Unconnected terminals are blank.
	var candidates: Array[String] = []
	for id: String in draft.nodes:
		if draft.nodes[id].role == Boards.TERMINAL and not draft.analysis.links[id].is_empty():
			candidates.append(id)
	if candidates.is_empty():
		return
	if candidates.size() > 1:
		candidates.erase(_last_emitter)
	var id := candidates[chamber.rng.randi_range(0, candidates.size() - 1)]
	_last_emitter = id
	chamber.emit_particle(draft.terminal_kind(id, solved), draft.nodes[id].at + diagram_offset)


func _button_vapor_origin() -> Vector2:
	if (not is_instance_valid(draft) or (is_instance_valid(editor) and editor.visible)
			or (puzzle_book != null and puzzle_book.visible) or (level_picker != null and level_picker.visible)):
		return Vector2.INF
	if _spatial():
		return Paper.CHECK.get_center() + workbench.check_offset
	if _next_level < 0:
		return Paper.CHECK.get_center() + check_offset
	if _interlude == Interlude.READ and _poem_ready:
		return Paper.CHECK.get_center()
	return Vector2.INF


func _process(dt: float) -> void:
	if puzzle_book != null and puzzle_book.visible:
		return
	if _spatial():
		_animate_ink(dt)
		workbench.view.wiggle(_ink_frame)
		_pulse_points(dt, workbench.draft, workbench.palette, workbench.view)
		return
	if _next_level >= 0:
		_step_interlude(dt)
		return
	if is_instance_valid(editor) and editor.visible:
		return
	_animate_ink(dt)
	if not solved and replay == null:
		_pulse_points(dt, draft, _palette)
	if not chamber.still and replay == null and ((Notation.scrolls(brush) and not source.is_empty())
			or draft.edges.any(func(edge: Array) -> bool: return Notation.scrolls(edge[2]))):
		session.boson_phase = fposmod(session.boson_phase + dt * Notation.BOSON_SCROLL_RATE, 1.0)
		if _live.visible:
			_live.animate(session.boson_phase)
		if not _live.visible or not source.is_empty():
			queue_redraw()
	if session.flash > 0.0:
		session.flash = maxf(0.0, session.flash - dt * (1.7 if solved else 1.25))
		queue_redraw()
	if crossing_time > 0.0:
		session.crossing_time = maxf(0.0, crossing_time - dt)
		queue_redraw()
	if replay != null:
		var previous := _playback_elapsed()
		session.replay_elapsed += dt
		if _playback_elapsed() > previous:
			chamber.trace_replay(replay, previous, _playback_elapsed(), diagram_offset)
		if session.replay_elapsed >= _play_time():
			_finish_replay()
		queue_redraw()


func _pulse_points(dt: float, drawing: Diagram, palette: Palette, view: Workbench.Model = null) -> void:
	if chamber.still:
		palette.animate(-1, 0, 0)
		return
	if (level_picker != null and level_picker.visible) or (view != null and view.settled):
		return
	var previous := _pulse_time
	_pulse_time += dt
	_pulse = pow(0.5 - 0.5 * cos(TAU * _pulse_time), 3)
	palette.animate(_pulse_time, _pulse, _ink_frame)
	if view != null:
		view.pulse(_pulse, _pulse_time)
	else:
		queue_redraw()
	if floori(previous - 0.44) < floori(_pulse_time - 0.44):
		for id in drawing.nodes:
			if drawing.remaining(id) == 0:
				continue
			if view == null:
				chamber.puff(drawing.nodes[id].at + diagram_offset)
			elif Workbench.Model.FIELD.has_point(view.at(id)):
				chamber.puff(view.at(id), view.zoom)


func _animate_ink(dt: float) -> void:
	_ink_elapsed = 0.0 if chamber.still else fposmod(_ink_elapsed + dt, 2.0 * INK_FRAME_TIME)
	var frame := int(_ink_elapsed >= INK_FRAME_TIME)
	if frame == _ink_frame:
		return
	_ink_frame = frame
	if not solved:
		queue_redraw()


func _draw_replay_board() -> void:
	Paper.diagram(_replay_ink, _replay_board, "", "", Vector2.ZERO, "", "", false, true, -1, session.boson_phase)


func _draw_replay_sketch() -> void:
	Paper.diagram(_replay_sketch, _replay_board, "", "", Vector2.ZERO, "", "", false, false, -1, session.boson_phase, _ink_frame)


func _present_ink(board: Diagram, polish: float, opacity: float) -> void:
	_replay_group.position = diagram_offset
	if _replay_board != board:
		_replay_board = board
		_replay_ink.queue_redraw()
		_replay_sketch.queue_redraw()
	_replay_group.self_modulate.a = opacity
	_replay_ink.modulate.a = polish
	_replay_sketch.modulate.a = 1.0 - polish
	_replay_sketch.visible = polish < 1.0


func _draw() -> void:
	var playing := not _spatial() and is_instance_valid(draft) and not (is_instance_valid(editor) and editor.visible)
	var reading := puzzle_book != null and puzzle_book.visible
	_live.visible = playing and not reading and replay == null and _next_level < 0 \
		and not Paper.ink_plan(draft, solved).crossing
	_palette.visible = playing and not reading and not solved and _next_level < 0
	_replay_group.visible = playing and (_book_ink > 0.0 if reading else replay != null)
	if not playing:
		return
	var text := chamber.lettering
	text.begin_draw()
	if _next_level >= 0 and _interlude != Interlude.DISSOLVE:
		if _interlude == Interlude.READ and _poem_ready:
			Paper.next_arrow(self)
		return
	if reading:
		if _book_ink > 0.0:
			var polish := float(solved)
			if replay != null:
				polish = _polish()
			_present_ink(draft, polish, _book_ink)
		return
	var labels := text if show_hints else null
	var drawing := not source.is_empty()
	var shown_brush: String = brush if selected_stroke < 0 else draft.strokes[selected_stroke][2]
	if replay == null:
		_replay_board = null
		draw_set_transform(diagram_offset)
		set_meta(Paper.Sketch.FRAME_KEY, _ink_frame)
		if _live.visible:
			_live.position = diagram_offset
			_live.present(draft, solved, _ink_frame, session.boson_phase, session.faults.dim_edges)
		else:
			# Authored crossings require interleaved drawing order.
			var plan := Paper.ink_plan(draft, solved, session.faults.dim_edges)
			Paper.draw_edges(self, draft, solved, not solved, session.boson_phase, false, plan)
		Paper.overlay(self, draft, brush, source, pointer.clamp(Paper.FIELD.position, Paper.FIELD.end),
			_target() if drawing else "", hover, drawing and _free_target() and not _drop_on_ink(),
			solved, selected_stroke, session.boson_phase, not solved, _pulse, -1.0 if chamber.still else _pulse_time,
			session.faults if session.rejected or not session.faults.dim_junctions.is_empty() else null)
		if drawing and _drop_on_ink():
			Paper.blocked_drop(self, pointer)
	else:
		# Composite the opaque diagram first. Fade it once behind the moving highlights.
		var playback := _playback_elapsed()
		var comparing := not session.comparison.is_empty() and playback >= replay.play_time
		var board: Diagram = session.comparison.draft if comparing else draft
		var story_time := replay.story_at(playback)
		_present_ink(board, _polish(), 0.24 if comparing else replay.opacity(story_time))
		if comparing:
			Paper.companion(self, board, session.comparison.edge, playback - replay.play_time, session.boson_phase)
		else:
			replay.draw(self, story_time, diagram_offset)
		if not solved:
			draw_set_transform(diagram_offset)
			Paper.rejection(self, draft, session.faults, story_time)
	if crossing_time > 0.0:
		var alpha := smoothstep(0.0, CROSSING_FLASH * 0.75, crossing_time)
		var tint := Color(Paper.INVALID_INK, alpha)
		if session.crossing_gluon:
			Notation.draw_gluon(self, crossing_path, P.CURL, tint)
		else:
			draw_polyline(crossing_path, tint, Notation.STROKE_WIDTH, true)
	if not solved and replay == null:
		if not session.pieces.is_empty() and session.faults.stops.is_empty():
			Paper.separate_pieces(self, func(id): return draft.nodes[id].at, session.pieces, session.flash, session.unfinished)
		if not session.conflict.is_empty():
			Paper.conflict_region(self, draft, session.conflict)
		Paper.rejection(self, draft, session.faults)
	if selected_stroke >= 0:
		Paper.stroke_actions(self, edit_at, draft.can_reverse(selected_stroke), labels)
	if tag_picker:
		var current := draft.tag_stroke()
		Paper.tag_picker(self, draft.nodes[draft.board.tag[0]].at, _tag_colors(), draft.board,
			"" if current < 0 else draft.strokes[current][2])
	draw_set_transform(Vector2.ZERO)
	_draw_note(text)
	_draw_controls(text, shown_brush)


func _draw_note(text: Chamber.Lettering) -> void:
	if show_hints:
		if not solved:
			Paper.goal(text, draft.board.get("optional", false), not draft.strokes.is_empty())
		Paper.status(text, _status(), _palette.panel_end + 18)
	elif session.rejected and replay == null and draft.board.has("hadrons"):
		Paper.status(text, session.feedback, _palette.panel_end + 18)
	elif _caption_visible():
		if replay == null:
			figure.draw(text, Paper.NOTE, Paper.INK, Paper.ACCENT)
			figure.annotate(text.canvas, draft)
		else:
			var progress := inverse_lerp(_caption_start(), _play_time(), session.replay_elapsed)
			figure.draw(text, Paper.NOTE, Paper.INK, Paper.ACCENT, progress)


func _caption_start() -> float:
	return _solve_pause() + replay.playback_at(Replay.LEAD)


func _caption_visible() -> bool:
	return figure != null and figure.tile >= 0 and (replay == null or (typeout and session.replay_elapsed >= _caption_start()))


func _draw_controls(text: Chamber.Lettering, shown_brush: String) -> void:
	var canvas := text.canvas
	if not solved:
		_draw_edit_controls(canvas, shown_brush)
	canvas.draw_set_transform(check_offset)
	Paper.check_button(canvas, session.checkable(), session.flash, _can_advance())
	canvas.draw_set_transform(Vector2.ZERO)
	if _can_edit_solution():
		Paper.retry_button(canvas)
	var chapter: int = draft.board.chapter
	var number := level + 1 if playtesting else level - chapter_starts[chapter] + 1
	Paper.level_number(text, chapter, number)
	Paper.navigation(text, not playtesting and _next_level < 0, level + 1 if debug_tools and not playtesting else 0, boards.size())
	if playtesting:
		Paper.editor_return(text)


func _draw_edit_controls(canvas: Node2D, shown_brush: String) -> void:
	if canvas == self:
		_palette.present(shown_brush, session.erasing)
	else:
		# The chamber takes a one-shot impression on its own canvas.
		var active := "" if session.erasing else shown_brush
		canvas.draw_set_transform(_palette.position)
		_palette.paint(canvas, active)
		canvas.draw_set_transform(Vector2.ZERO)
	Paper.edit_header(canvas, draft.can_undo() or draft.can_redo(),
		draft.can_undo(), draft.can_redo())


func _draw_acceptance_ink(canvas: Node2D, offset: Vector2, sketch_frame: int) -> void:
	canvas.draw_set_transform(offset)
	Paper.diagram(canvas, draft, "", "", Vector2.ZERO, "", "", false, false, -1, session.boson_phase, sketch_frame)
	_draw_edit_controls(canvas, brush)


func _draw_departing_page(canvas: Node2D) -> void:
	var text := Chamber.Lettering.new()
	text.canvas = canvas
	text.enabled = false
	Paper.diagram(canvas, draft, "", "", Vector2.ZERO, "", "", false, true, -1, session.boson_phase)
	_draw_note(text)
	_draw_controls(text, brush)


func _status() -> String:
	if solved:
		return "Solved"
	if session.erasing:
		return "Tap a drawn line to erase it"
	if tag_picker:
		return "Choose a terminal color" if draft.tag_stroke() < 0 else "Change this terminal’s color"
	if selected_stroke >= 0:
		var tag_tools := _tag_colors().size() if draft.board.has("tag") else 0
		if draft.board.tools.size() - tag_tools < 2:
			return "Reverse or remove the selected line" if draft.can_reverse(selected_stroke) else "Remove the selected line"
		return "Choose a brush to replace the selected line"
	if not source.is_empty():
		if _drop_on_ink():
			return "Crossing lines don’t join. Place the junction in empty space."
		if _free_target():
			return "New junction here"
		if _target().is_empty():
			match draft.nodes[source].role:
				Boards.PORT: return "Loose tip · Continue the same kind of line"
				Boards.JUNCTION: return "Junction · Lines can meet here"
		if brush == P.W or (draft.board.get("directed", false) and P.matter(brush)):
			return "The arrow points from start to end"
		return "Choose an end or empty space" if draft.can_place() else "Choose where the stroke ends"
	if not session.feedback.is_empty():
		return session.feedback
	var tag: Array = draft.board.get("tag", [])
	if not tag.is_empty() and draft.can_attach(tag[0]):
		return "Tap the + next to the terminal to choose its color"
	if draft.can_place():
		return "Start at an open point. End in empty space to place a junction."
	if level <= 2:
		return "Drag between open points, or tap the start and end"
	return ""


func _input(event: InputEvent) -> void:
	if _next_level >= 0:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_SPACE, KEY_ENTER]:
				_submit()
			elif event.keycode == KEY_M:
				$Music.stream_paused = not $Music.stream_paused
			else:
				return
			get_viewport().set_input_as_handled()
		elif ((event is InputEventScreenTouch and event.pressed)
				or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)):
			if Paper.CHECK.has_point(to_local(event.position)):
				_submit()
				get_viewport().set_input_as_handled()
		return
	if puzzle_book != null and puzzle_book.visible:
		if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
			puzzle_book.hide()
			get_viewport().set_input_as_handled()
		return
	if level_picker != null and level_picker.visible:
		if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
			level_picker.hide()
			get_viewport().set_input_as_handled()
		return
	if not playtesting and not (is_instance_valid(editor) and editor.visible):
		if event is InputEventKey and event.keycode == KEY_3 and event.pressed and not event.echo:
			_toggle_spatial()
			return
		if _spatial():
			if event is InputEventKey and event.keycode == KEY_M and event.pressed and not event.echo:
				$Music.stream_paused = not $Music.stream_paused
			else:
				workbench.handle(event)
			return
	if event is InputEventKey and event.keycode == KEY_F2 and event.pressed and not event.echo:
		if is_instance_valid(editor) and editor.visible:
			_close_editor()
		else:
			_open_editor()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(editor) and editor.visible:
		return
	if event is InputEventScreenTouch:
		var at := to_local(event.position)
		if event.canceled and event.index == finger:
			_cancel()
		elif event.pressed:
			chamber.disturb(chamber.to_local(event.position))
			if at.x >= 0.0:
				_press(at, event.index)
		else:
			_release(at, event.index)
	elif event is InputEventScreenDrag:
		# Swiping through empty air should work even when no stroke is active.
		if not event.relative.is_zero_approx():
			chamber.disturb(chamber.to_local(event.position), event.relative)
		if event.index == finger:
			_move(to_local(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at := to_local(event.position)
		if event.pressed:
			chamber.disturb(chamber.to_local(event.position))
			if at.x >= 0.0:
				_press(at, MOUSE)
		else:
			_release(at, MOUSE)
	elif event is InputEventMouseMotion and finger in [IDLE, MOUSE]:
		if not event.relative.is_zero_approx():
			chamber.disturb(chamber.to_local(event.position), event.relative, event.button_mask == 0)
		_move(to_local(event.position))
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_L:
				if not playtesting and not (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
					_open_level_picker()
					get_viewport().set_input_as_handled()
			KEY_M: $Music.stream_paused = not $Music.stream_paused
			KEY_Z: _undo(event.shift_pressed)
			KEY_Y: _undo(true)
			KEY_R: _reset()
			KEY_SPACE, KEY_ENTER: _submit()
			KEY_ESCAPE:
				session.erasing = false
				_cancel()


func _open_level_picker() -> void:
	_cancel()
	if level_picker == null:
		level_picker = LevelPicker.new()
		level_picker.level_selected.connect(func(index: int):
			if index != level:
				_open(index))
		add_child(level_picker)
	level_picker.open_levels(boards, level)


func _choose_from_book(index: int) -> void:
	var spatial := index >= boards.size()
	if spatial != _spatial():
		_toggle_spatial()
	if spatial:
		workbench.open(index - boards.size())
	elif index != level or solved:
		# Browsing several completed pages must not replace the interrupted drawing.
		if _book_return == null and index != level and solutions.has(index):
			_book_return = session
		_open(index)


func _open_puzzle_book() -> void:
	_cancel()
	_prepare_workbench()
	if puzzle_book == null:
		puzzle_book = PuzzleBook.new()
		puzzle_book.level_selected.connect(_choose_from_book)
		puzzle_book.visibility_changed.connect(func():
			Input.emulate_mouse_from_touch = puzzle_book.visible
			if _spatial():
				workbench.set_process(not puzzle_book.visible)
				workbench.modulate.a = 0.0 if puzzle_book.visible and chamber.still else 1.0
			if not puzzle_book.visible and _book_transition != null:
				_book_transition.kill()
				_book_ink = 0.0
			queue_redraw())
		add_child(puzzle_book)
	puzzle_book.modulate.a = 1.0 if chamber.still else 0.0
	# Keep the experimental pages out of campaign progression and editor numbering.
	var pages := boards.duplicate()
	var drawings := book_solutions.duplicate()
	var starts := chapter_starts.duplicate()
	workbench.append_pages(pages, drawings)
	starts.append(pages.size())
	var current := boards.size() + workbench.level if _spatial() else level
	puzzle_book.open_levels(pages, starts, drawings, current,
		func(i: int) -> bool: return i >= boards.size() or _unlocked(i))
	if _spatial():
		workbench.cancel()
	if chamber.still:
		return
	if _spatial():
		chamber.dissolve_ink(workbench.view.imprint)
		_book_ink = 1.0
	else:
		chamber.dissolve_diagram(draft, diagram_offset, solved)
		_book_ink = replay.opacity(replay.story_at(_playback_elapsed())) if replay != null else 1.0
	_book_transition = create_tween().set_parallel()
	_book_transition.tween_method(_fade_book_ink, _book_ink, 0.0, PAGE_FADE).set_trans(Tween.TRANS_SINE)
	_book_transition.tween_property(puzzle_book, "modulate:a", 1.0, PAGE_FADE * 0.62).set_delay(PAGE_FADE * 0.38)


func _fade_book_ink(alpha: float) -> void:
	_book_ink = alpha
	if _spatial():
		workbench.modulate.a = alpha
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel()
		if _spatial():
			workbench.cancel()


func _press(screen_at: Vector2, id: int) -> void:
	if finger != IDLE:
		return
	var hints := {}
	if not solved and not aiming and not session.erasing and selected_stroke < 0 and not tag_picker:
		# Only the swap icons already visible at the time of the tap are interactive.
		var elapsed := INF if replay == null else replay.story_at(_playback_elapsed())
		hints = Paper.swaps(draft, session.faults, elapsed)
	if not solved and replay != null:
		_finish_replay()
		if Paper.CHECK.has_point(screen_at - check_offset):
			return
	if playtesting and Paper.EDITOR.has_point(screen_at):
		_open_editor()
		return
	if not playtesting and Paper.BOOK.has_point(screen_at):
		_open_puzzle_book()
		return
	if debug_tools and not playtesting and Paper.DEBUG_SKIP.has_point(screen_at):
		if level + 1 < boards.size():
			_open(level + 1)
		return
	if not solved:
		if Paper.RESET.has_point(screen_at):
			_reset()
			return
		if Paper.UNDO.has_point(screen_at) or Paper.REDO.has_point(screen_at):
			_undo(Paper.REDO.has_point(screen_at))
			return
	if Paper.CHECK.has_point(screen_at - check_offset):
		_submit()
		return
	if _can_edit_solution() and Paper.RETRY.has_point(screen_at):
		_edit_solution()
		return
	if solved:
		return
	var bar := screen_at - _palette.position
	if Paper.ERASE.has_point(bar):
		_cancel()
		session.erasing = not session.erasing
		session.tag_shortcut = false
		return
	var at := screen_at - diagram_offset
	for swap: Vector2 in hints:
		if swap.distance_to(at) < 20.0:
			var i: int = hints[swap].stroke
			if draft.can_reverse(i) and draft.replace(i, draft.strokes[i][2], true):
				session.clear_feedback()
			_cancel()
			return
	var tag: Array = draft.board.get("tag", [])
	var start := draft.nearest(at, SNAP)
	var taps_tag: bool = not tag.is_empty() and (start == tag[0]
		or at.distance_to(draft.nodes[tag[0]].at + Paper.TAG_BADGE) < 15.0)
	if tag_picker:
		var colors := _tag_colors()
		for i in colors.size():
			if Paper.tag_rect(draft.nodes[tag[0]].at, i, colors.size()).has_point(at):
				_assign_tag(colors[i])
				return
		tag_picker = false
		queue_redraw()
		if taps_tag:
			return
	if selected_stroke >= 0 and _stroke_action(at):
		return
	var active: String = brush if selected_stroke < 0 else draft.strokes[selected_stroke][2]
	var picked := _palette.pick(bar, "" if session.erasing else active)
	if not picked.is_empty():
		brush = picked
		session.erasing = false
		session.tag_shortcut = not tag.is_empty() and brush in P.COLORED_QUARKS
		if session.tag_shortcut:
			_cancel()
		elif selected_stroke >= 0 and draft.replace(selected_stroke, brush):
			session.clear_feedback()
		queue_redraw()
		return
	if session.erasing:
		if Paper.FIELD.has_point(at) and draft.remove(draft.editable_stroke_at(at, 22.0, session.boson_phase)):
			session.clear_feedback()
		_cancel()
		return
	if taps_tag:
		_open_tag()
		return
	if not Paper.FIELD.has_point(at):
		_cancel()
		return
	if not session.tag_shortcut and (aiming or draft.can_attach(start)):
		selected_stroke = -1
		finger = id
		press_at = at
		if not aiming:
			source = start
		_move(screen_at)
	elif start.is_empty():
		var hit := draft.editable_stroke_at(at, 20.0, session.boson_phase)
		if hit >= 0 and hit == draft.tag_stroke():
			_open_tag()
		else:
			selected_stroke = hit if selected_stroke != hit else -1
			edit_at = at
			queue_redraw()
	else:
		_cancel()


func _stroke_action(at: Vector2) -> bool:
	var reversible := draft.can_reverse(selected_stroke)
	if Paper.stroke_action_rect(edit_at, 0, reversible).has_point(at):
		if draft.remove(selected_stroke):
			session.clear_feedback()
		_cancel()
		return true
	if reversible and Paper.stroke_action_rect(edit_at, 1, true).has_point(at):
		if draft.replace(selected_stroke, draft.strokes[selected_stroke][2], true):
			session.clear_feedback()
		queue_redraw()
		return true
	return false


func _open_tag() -> void:
	_cancel()
	if session.tag_shortcut:
		_assign_tag(brush)
	else:
		tag_picker = true
	queue_redraw()


func _tag_colors() -> Array:
	return draft.board.tools.filter(func(kind: String) -> bool: return kind in P.COLORED_QUARKS)


func _assign_tag(kind: String) -> void:
	var placing := draft.tag_stroke() < 0
	if draft.set_tag(kind):
		if placing:
			chamber.place_line(draft, diagram_offset)
		session.clear_feedback()
	if session.tag_shortcut:
		brush = draft.board.brush
	session.tag_shortcut = false
	_cancel()


func _unlocked(index: int) -> bool:
	if debug_tools:
		return true
	var start := chapter_starts[boards[index].chapter]
	var previous := index - 1
	while previous >= start and boards[previous].get("optional", false):
		previous -= 1
	return previous < start or completed[index] or completed[previous]


func _next_required() -> int:
	if _book_return != null:
		return _book_return.level
	var next := level + 1
	while next < boards.size() and boards[next].get("optional", false):
		next += 1
	return next


func _move(at: Vector2) -> void:
	pointer = at - diagram_offset
	var nearest := "" if solved else draft.nearest(pointer, SNAP)
	var next := nearest if draft.can_attach(nearest) else ""
	var button := Paper.hover_button(at)
	if not source.is_empty() or next != hover or button != _hover_button:
		hover = next
		_hover_button = button
		queue_redraw()


func _target() -> String:
	var near := draft.nearest(pointer, SNAP)
	return near if near != source else ""


func _free_target() -> bool:
	return (draft.can_place() and Paper.FIELD.grow(-18).has_point(pointer)
		and draft.nearest(pointer, SNAP).is_empty())


func _drop_on_ink() -> bool:
	return _free_target() and draft.over_ink(pointer)


func _release(screen_at: Vector2, id: int) -> void:
	if finger != id:
		return
	_move(screen_at)
	var at := pointer
	if not aiming and press_at.distance_to(at) < TAP:
		aiming = true
		finger = IDLE
		return
	if Paper.FIELD.has_point(at):
		var target := _target()
		var move := draft.propose(source, target, brush, at)
		if move.overlaps():
			session.clear_feedback()
			session.feedback = ("Place the junction in empty space. Crossing lines don’t join."
				if move.block == Diagram.Block.ON_INK else "Lines can only meet at a shared point.")
			var edge := Diagram.Stroke.gesture(draft.nodes[source].at, move.target, brush, move.bend)
			session.crossing_path = Notation.trace_path(edge[0], edge[1], brush, draft.board, Diagram.Path.bend(edge), session.boson_phase)
			session.crossing_gluon = P.gluon(brush)
			session.crossing_time = CROSSING_FLASH
		elif (not target.is_empty() or _free_target()) and draft.commit(move, Diagram.Stroke.backwards(brush)):
			chamber.place_line(draft, diagram_offset)
			session.clear_feedback()
	_cancel()


func _cancel() -> void:
	finger = IDLE
	source = ""
	hover = ""
	aiming = false
	tag_picker = false
	selected_stroke = -1
	queue_redraw()


func _reset() -> void:
	if not playtesting:
		solutions.erase(level)
	_start(draft.board)


func _undo(redo := false) -> void:
	if solved:
		return
	_finish_replay()
	_cancel()
	var changed := draft.redo() if redo else draft.undo()
	if changed:
		session.clear_feedback()


func _submit() -> void:
	if _next_level >= 0:
		if _interlude == Interlude.READ and _poem_ready:
			_interlude = Interlude.LEAVE
			_interlude_elapsed = 0.0
			_step_interlude(0.0)
		return
	if finger != IDLE or not session.checkable():
		return
	if replay != null:
		_finish_replay()
		return
	if solved:
		if _can_advance():
			_advance()
		return
	_cancel()
	_replay_board = null
	var offset := diagram_offset
	if not session.submit(show_notes):
		return
	chamber.dissolve_ink(_draw_acceptance_ink.bind(offset, _ink_frame))
	if not playtesting:
		completed[level] = true
		solutions[level] = draft
		book_solutions[level] = draft


func _can_advance() -> bool:
	return session.reviewing and not playtesting and _next_required() < boards.size()


func _can_edit_solution() -> bool:
	return session.reviewing


func _edit_solution() -> void:
	chamber.clear_diagram()
	session.retry()
	_cancel()


func _solve_pause() -> float:
	return 0.0 if chamber.still or not solved else SOLVE_PAUSE


func _playback_elapsed() -> float:
	return maxf(0.0, session.replay_elapsed - _solve_pause())


func _polish() -> float:
	return 1.0 if chamber.still else smoothstep(0.0, INK_POLISH, session.replay_elapsed)


func _play_time() -> float:
	return _solve_pause() + replay.play_time + (COMPARE_TIME if not session.comparison.is_empty() else 0.0)


func _finish_replay() -> void:
	if replay == null:
		return
	if solved:
		chamber.restore_diagram(draft)
	session.finish_replay()
	queue_redraw()


func _open_editor() -> void:
	chamber.clear_diagram()
	if not is_instance_valid(editor):
		editor = LevelEditor.new()
		add_child(editor)
		editor.configure(boards)
		editor.closed.connect(_close_editor)
		editor.test_requested.connect(_playtest)
	session.clear_crossing()
	if campaign == null:
		campaign = session
		editor.open_campaign_level(boards[level].id, level)
	_cancel()
	editor.show()
	Input.emulate_mouse_from_touch = true


func _playtest(index: int, board: Dictionary) -> void:
	editor.hide()
	Input.emulate_mouse_from_touch = false
	playtesting = true
	_start(board, null, index)


func _close_editor() -> void:
	editor.hide()
	Input.emulate_mouse_from_touch = false
	playtesting = false
	_show_session(campaign)
	campaign = null
