extends RefCounted
## One board in progress. The editor runs its own session without touching the campaign.

const Diagram := preload("res://src/game/diagram.gd")
const Replay := preload("res://src/game/solution_replay.gd")
const FigureNote := preload("res://src/game/figure_note.gd")
const Boards := preload("res://src/game/boards.gd")
const CheckFeedback := preload("res://src/game/check_feedback.gd")

var level := 0
var draft: Diagram
var solved := false
var figure: FigureNote
var brush := ""
var erasing := false
var tag_shortcut := false
var boson_phase := 0.0
var replay: Replay
var replay_elapsed := 0.0
var comparison := {}
var flash := 0.0
var crossing_time := 0.0
var crossing_path := PackedVector2Array()
var crossing_gluon := false
var rejected := false
var feedback := ""
var pieces: Array = []
var unfinished: Array[String] = []
var conflict := {}
var faults := CheckFeedback.new()

var reviewing: bool:
	get: return solved and replay == null


func start(index: int, board: Dictionary, notes: bool, solution: Diagram) -> void:
	level = index
	draft = solution if solution != null else Diagram.new(board)
	brush = board.brush
	solved = solution != null
	if solved and notes:
		figure = FigureNote.new(board.id)


func clear_crossing() -> void:
	crossing_time = 0.0
	crossing_path.clear()
	crossing_gluon = false


func clear_feedback() -> void:
	faults.edited(draft)
	flash = 0.0
	clear_crossing()
	rejected = false
	feedback = ""
	pieces.clear()
	unfinished.clear()
	conflict = {}


func checkable() -> bool:
	return not draft.nodes.is_empty()


func _mismatch_note() -> String:
	if not draft.board.has("species"):
		var roles: Array = draft.analysis.mismatches.map(func(id: String) -> String: return draft.nodes[id].role)
		if roles.all(func(role: String) -> bool: return role == Boards.PORT):
			return "At a loose tip, keep the same kind of line."
		if roles.all(func(role: String) -> bool: return role == Boards.JUNCTION):
			return "A junction needs one wave and two matching solid lines."
	return "Check the line type and direction at the marked points."


func submit(notes: bool) -> bool:
	clear_feedback()
	flash = 1.0
	replay_elapsed = 0.0
	if not draft.analysis.valid:
		rejected = true
		if draft.analysis.connected and draft.analysis.mismatches.is_empty() and draft.analysis.incomplete.is_empty():
			conflict = draft.conflict_region()
		faults.inspect(draft, conflict)
		replay = Replay.new(draft, boson_phase, faults.stops)
		faults.record(draft, replay.tracks, replay.impacts)
		unfinished.assign(draft.analysis.incomplete)
		if not draft.analysis.connected:
			pieces = draft.analysis.components.duplicate()
			feedback = "Join the separate pieces into one connected diagram." if draft.board.has("hadrons") \
				else "%d separate pieces. Make one connected diagram." % pieces.size()
		elif not draft.analysis.mismatches.is_empty():
			feedback = _mismatch_note()
		elif not unfinished.is_empty():
			feedback = "Finish the open connections at the marked points."
		else:
			for i in draft.analysis.get("bundles", []).size():
				var state: Dictionary = draft.analysis.bundles[i]
				if state.fault:
					feedback = Diagram.ChapterRules.Hadrons.message(draft.board.hadrons[i], state)
					return false
			if conflict.get("color_only", false):
				feedback = "The marked points need different colors on the same line."
			elif not conflict.is_empty():
				feedback = "The marked points disagree on what can travel between them."
			else:
				feedback = "The pieces connect, but the lines don’t form a valid interaction."
		return false
	solved = true
	figure = FigureNote.new(draft.board.id) if notes else null
	replay = Replay.new(draft, boson_phase)
	comparison = draft.companion()
	return true


func finish_replay() -> void:
	replay = null
	comparison.clear()


func retry() -> void:
	if not reviewing:
		return
	draft = draft.copy()
	solved = false
	figure = null
	clear_feedback()
