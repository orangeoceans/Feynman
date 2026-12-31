extends SceneTree

const B := preload("res://src/game/boards.gd")
const Diagram := preload("res://src/game/diagram.gd")
const Slots := Diagram.Slots
const Palette := preload("res://src/game/palette.gd")
const Rules := preload("res://src/game/rules.gd")
const Paper := preload("res://src/game/paper.gd")
const Notation := preload("res://src/game/notation.gd")
const Chamber := preload("res://src/game/cloud_chamber.gd")
const Game := preload("res://src/scenes/main.tscn")
const Chapters := preload("res://src/game/chapters.gd")
const P := preload("res://src/game/particles.gd")
const Moves := preload("res://tests/chapter_moves.gd")
const Pack := preload("res://src/game/level_pack.gd")
const Replay := preload("res://src/game/solution_replay.gd")
const FigureNote := preload("res://src/game/figure_note.gd")

const OldAntimatter := preload("res://tests/retired_antimatter.gd")
const OldStrongColor := preload("res://tests/retired_strong_color.gd")
const OldWeak := preload("res://tests/retired_weak.gd")
const OldWeakPractice := preload("res://tests/retired_weak_practice.gd")
const OldFlavor := preload("res://tests/retired_flavor.gd")
const OldOpening := preload("res://tests/retired_opening.gd")
const OpeningAudit := preload("res://tests/opening_audit.gd")
const StrokePath := preload("res://src/game/stroke_path.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.time_scale = 4.0
	_figure_notes()
	_cloud_chamber()
	_diagram_tracks()
	_point_pulses()
	_connection_slots()
	_slot_drift()
	_continuation_rules()
	_opening_audit()
	_rounded_strokes()
	_weak_boson_notation()
	_charged_weak_loop()
	_terminal_markers()
	_antimatter_layouts()
	_quark_ink()
	_muon_notation()
	_quark_bundle_continuations()
	_direction_marks()
	_rules_and_undo()
	_later_rules()
	_strong_color_sketches()
	_flavor_sketches()
	_mixed_interactions()
	_hadrons()
	_higgs()
	_practice_levels()
	_review_changes()
	_interaction_review()
	_revision_controls()
	_solution_replay()
	_failed_replay()
	_opening_replay()
	_weave_replay()
	_replay_campaign()
	_progression_contrasts()
	_poem_progress()
	_campaign_session()
	_debug_controls()
	_level_picker()
	_palette()
	_puzzle_book()
	_book_resume()
	_neutrino_controls()
	_draft_recovery()
	_level_editor()
	await _playthrough()
	print("%d/%d checks passed" % [checks - failures, checks])
	quit(int(failures > 0))


func _cloud_chamber() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	var chamber: Chamber = game.chamber
	_expect(chamber.fog.get_global_rect().is_equal_approx(root.get_visible_rect()),
		"mist covers the viewport including space around the board")
	_expect(chamber.fog.mouse_filter == Control.MOUSE_FILTER_IGNORE, "mist cannot intercept input")
	if not chamber.still:
		_expect(chamber.density.size() == 2 and chamber.velocity.size() == 2,
			"both evolving fields alternate between two render targets")
		_expect(chamber.density[0].size == chamber.density[1].size
			and chamber.velocity[0].size == chamber.velocity[1].size
			and chamber.velocity[0].size.x < chamber.density[0].size.x,
			"each pair matches and velocity has a coarser grid than density")
		var point := Vector2(200, 200)
		for touch in [false, true]:
			_click(point, touch)
			_expect(chamber.pending_tap, "a click or tap stirs the air without a swipe")
			var motion = InputEventScreenDrag.new() if touch else InputEventMouseMotion.new()
			motion.relative = Vector2(8, -3)
			motion.position = game.to_global(point) + motion.relative
			root.push_input(motion, true)
			_expect(chamber.pending_impulse.x > 0 and chamber.pending_impulse.y < 0,
				"mouse and touch push the air in the swipe direction even off a stroke")
			var before := chamber.front
			chamber._process(1.0 / chamber.simulation_hz)
			_expect(chamber.front != before and not chamber.pending_tap and chamber.pending_impulse.is_zero_approx(),
				"a simulation step swaps buffers and consumes pointer input once")
		_expect(game.draft.strokes.is_empty(), "disturbing empty space adds no strokes")
		for speed in [12.0, 200.0]:
			var hover := InputEventMouseMotion.new()
			hover.position = game.to_global(point)
			hover.relative = Vector2(speed, 0)
			root.push_input(hover, true)
			var light := chamber.pending_impulse
			chamber._process(1.0 / chamber.simulation_hz)
			hover.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(hover, true)
			var drag := chamber.pending_impulse
			chamber._process(1.0 / chamber.simulation_hz)
			var swipe := InputEventScreenDrag.new()
			swipe.position = hover.position
			swipe.relative = hover.relative
			root.push_input(swipe, true)
			_expect(drag.x > 0 and light.is_equal_approx(drag * 0.25) and chamber.pending_impulse.is_equal_approx(drag),
				"hover stirs a quarter as strongly as mouse and finger drags, including at the speed cap")
			chamber._process(1.0 / chamber.simulation_hz)
	game.free()

	var static_chamber := Chamber.new()
	static_chamber.still = true
	root.add_child(static_chamber)
	static_chamber.disturb(Vector2.ONE)
	static_chamber.emit_particle(B.CIRCLE, Vector2.ZERO)
	_expect(not static_chamber.is_processing() and not static_chamber.pending_tap
		and static_chamber.density.is_empty() and static_chamber.velocity.is_empty() and static_chamber._drops == null
		and not static_chamber.lettering.enabled and static_chamber._text_layers.is_empty()
		and static_chamber._diagram_mask == null and static_chamber._diagram_layers.is_empty(),
		"reduced motion keeps the vapor still without allocating the simulation")
	static_chamber.free()


func _point_pulses() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	var chamber: Chamber = game.chamber
	_expect(game.draft.remaining("l") == 0 and game.draft.remaining("lp") == 1,
		"the attached terminal is quiet and the loose end needs one connection")
	var four := B.make([P.CURL], P.CURL)
	B.node(four, "j", 560, 350, B.JUNCTION)
	four.nodes.j.capacity = 4
	_expect(Diagram.new(four).remaining("j") == 4, "a bare four-way point shows four dots")
	game._open(9)
	var draft: Diagram = game.draft
	_expect(draft.remaining("a") == 2 and draft.remaining("b") == 3,
		"junctions show the number of missing strokes")
	draft.add("a", "b", B.SOLID)
	draft.add("d", "a", B.SOLID)
	_expect(draft.remaining("a") == 0 and draft.remaining("b") == 2
		and draft.undo() and draft.remaining("a") == 1, "connecting and undoing update the dot counts")
	game._open(3)
	if not chamber.still:
		game._process(0.5)
		var count := chamber._puffs.count
		_expect(game._pulse > 0.99 and count > 0, "an open point emits vapor near the pulse peak")
		chamber._process(0.05)
		_expect(chamber._puffs.visible_instance_count == count, "the vapor enters the density field")
		game._process(0.5)
		chamber._process(0.05)
		_expect(is_zero_approx(game._pulse) and chamber._puffs.visible_instance_count == 0,
			"the points rest and the previous vapor is not deposited twice")
		game._process(0.5)
		_expect(chamber._puffs.count == count, "the next deposit arrives one second later")
		chamber._process(0.05)
		game.draft.add("j", "b", B.SOLID)
		game._process(0.5)
		game._process(0.5)
		_expect(chamber._puffs.count == 0, "fully connected points stop emitting before Check")
	game.free()


func _connection_slots() -> void:
	var boards := {}
	for board in Chapters.all():
		boards[board.id] = board
	_expect(Diagram.new(boards["higgs-first"]).slots("j") == [Slots.HIGGS],
		"the first Higgs vertex previews the striped line")
	var draft := Diagram.new(boards["o-diamond"])
	var pair := [Slots.LEPTON, Slots.LEPTON]
	_expect(draft.slots("a") == pair and draft.slots("b") == pair + [Slots.PHOTON],
		"the opening accounts for each missing leg")
	_expect(draft.add("a", "b", B.WAVE) and draft.slots("a") == [Slots.BLOCKED]
		and draft.slots("b") == pair, "a second photon produces a cross only at the impossible end")
	_expect(draft.undo() and draft.slots("a") == pair and draft.redo()
		and draft.slots("a") == [Slots.BLOCKED], "undo and redo restore the correct symbols")

	var rails: Dictionary = boards["a-three-rails"]
	_expect(Diagram.new(rails).slots("a") == [Slots.PHOTON], "a continuous electron can radiate")
	rails.fixed[1] = ["tr", "a", B.CIRCLE]
	_expect(Diagram.new(rails).slots("a") == [Slots.BLOCKED], "two incoming electrons leave no legal leg")
	var first: Dictionary = boards["w-first-w"]
	draft = Diagram.new(first)
	_expect(draft.slots("a") == [Slots.WEAK] and draft.slots("w") == [Slots.DEFAULT],
		"the weak junction shows a star while its unconnected terminal stays unmarked")
	first.tools = [B.WAVE]
	_expect(Diagram.new(first).slots("a") == [Slots.BLOCKED], "missing tools cannot complete a junction")
	_expect(Diagram.new(boards["w-four-ends"]).slots("a") == [Slots.LEPTON, Slots.NEUTRINO],
		"a required charged lepton and neutrino keep distinct symbols")
	_expect(Diagram.new(boards["w-z-gauge-loop"]).slots("a", 0) == [Slots.EITHER_LEPTON, Slots.WEAK],
		"either lepton type can accompany the weak boson")
	_expect(Slots.combine(1, [["up:r>"], ["down:b<"]]).at(0) == [Slots.EITHER_QUARK],
		"either quark type gives a half-filled colored circle")
	draft = Diagram.new(boards["s-quark-loops"])
	var options := [draft.slots("al", 0), draft.slots("al", 1)]
	_expect([Slots.QUARK, Slots.QUARK] in options and [Slots.GLUON, Slots.GLUON] in options
		and draft.slots("al", 2) == options[0], "alternative interactions cycle as complete sets")
	_expect(Diagram.new(boards["c-switchyard"]).slots("hub") == Slots.plain(4, Slots.GLUON),
		"four-way gluon junctions show four figure eights")
	draft = Diagram.new(boards["m-open-construction"])
	var preview := draft.preview_slots("up:r", 0)
	_expect(draft.add("left", "", "up:r", Vector2(443, 211)) and preview == draft.slots("@0", 0),
		"the new junction matches its preview")
	for i in 4:
		_expect(Paper.SlotInk.color_at(i * 0.5).is_equal_approx(P.COLORS[P.HUES[i % 3]]),
			"quark and gluon symbols reach the next color every half second")
		var time := i * 0.25
		_expect(Paper.SlotInk.color_at(time, true).is_equal_approx(Paper.SlotInk.color_at(time + 0.75)),
			"the second lobe stays half a cycle ahead through each fade")


func _slot_drift() -> void:
	const Ink := Paper.SlotInk
	_expect(Ink.centers(1, -1, "j")[0] == Vector2.ZERO and Ink.centers(1, 2, "")[0] == Vector2.ZERO,
		"reduced motion and unmarked terminals keep their centered dot")
	for count in range(1, 5):
		var start := Ink.centers(count, 0, "a")
		_expect(start != Ink.centers(count, 2, "a") and start != Ink.centers(count, 0, "b"),
			"each junction has its own drift, including single symbols")
		var extent: float = Ink.SIZES[count - 1] * 1.13
		var clear := true
		var previous := start
		var nearest := INF
		var farthest := 0.0
		for tick in range(1, 241):
			var positions := Ink.centers(count, tick / 30.0, "a")
			for i in count:
				clear = clear and positions[i].length() + extent < 0.81
				clear = clear and positions[i].distance_to(previous[i]) < 0.05
				for j in i:
					clear = clear and positions[i].distance_to(positions[j]) > 2 * extent
			if count > 1:
				var gap := positions[0].distance_to(positions[1])
				nearest = minf(nearest, gap)
				farthest = maxf(farthest, gap)
			previous = positions
		if count > 1:
			_expect(farthest - nearest > 0.13, "the spacing between symbols changes as they drift")
		_expect(clear, "%d symbols drift smoothly without touching the rim or one another" % count)


func _diagram_tracks() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	var chamber: Chamber = game.chamber
	_expect(is_equal_approx(chamber.track_interval, 2.7) and is_equal_approx(chamber.diagram_interval, 1.95),
		"ambient and diagram streaks run at two-thirds of their former rates")
	if chamber.still:
		game.free()
		return
	chamber.rng.seed = 42
	chamber.next_track = INF
	game._open(5)
	chamber._next_diagram = 0.0
	chamber._process(0.05)
	_expect(chamber._drops.visible_instance_count == 0, "blank terminals do not give away a solution")
	game.draft.add("tl", "a", B.SOLID)
	chamber._next_diagram = 0.0
	chamber._process(0.05)
	_expect(game._last_emitter == "tl" and chamber._drops.visible_instance_count > 0,
		"a newly identified terminal emits even with ambient tracks disabled")

	game._open(0)
	game.draft.add("lp", "rp", B.SOLID)
	game._submit()
	var replay: Replay = game.replay
	var track := replay.tracks[0]
	var halfway := replay.playback_at(lerpf(track.begin, track.end, 0.5))
	game._process(game._solve_pause() + halfway * 0.5)
	game._process(halfway * 0.5)
	chamber._process(0.05)
	var samples := ceili(track.distance / Chamber.Tracks.SPACING)
	_expect(chamber._drops.visible_instance_count == ceili(samples * 0.5),
		"successive replay frames deposit the distance covered before the next mist step")
	chamber._process(0.05)
	_expect(chamber._drops.visible_instance_count == 0, "the wake is deposited only once")
	game.free()


func _figure_notes() -> void:
	for option in ["", "--no-typeout", "typeout=0", "--no-motion", "motion=0", "--no-captions", "hints=1"]:
		var game := Game.instantiate()
		game._options = PackedStringArray() if option.is_empty() else PackedStringArray([option])
		root.add_child(game)
		game._process(4.0)
		_expect(game.figure == null, "time alone cannot reveal the caption")
		game.draft.add("lp", "rp", B.SOLID)
		_expect(game.figure == null, "a valid draft still waits for Check")
		var start: Vector2 = game.diagram_offset
		game._submit()
		var notes: bool = option not in ["--no-captions", "hints=1"]
		_expect((game.figure != null) == notes and (not notes or game.typeout == option.is_empty()),
			"a successful check respects the caption and typing options %s" % option)
		game._process(game._solve_pause())
		var origin := Vector2.ZERO if game.chamber.still else start
		_expect(game.diagram_offset == origin and game._playback_elapsed() == 0.0,
			"the diagram holds during the vapor burst or settles immediately with reduced motion")
		game._process(game.replay.playback_at(Replay.LEAD * 0.5))
		_expect(game.diagram_offset.is_equal_approx(origin * 0.5), "the diagram rises during the fade")
		game._process(game._play_time())
		_expect(game.diagram_offset.is_zero_approx() and game.replay == null and (game.figure != null) == notes,
			"the caption and diagram settle together")
		_expect(game._can_edit_solution(), "Retry is independent of captions and hints " + option)
		game._open(1)
		_expect(game.figure == null, "the next puzzle starts without a caption")
		game._open(0)
		_expect(game.replay == null and (game.figure != null) == notes, "review opens the finished caption")
		game._reset()
		_expect(game.figure == null and game.diagram_offset == start, "reset restores the drawing layout")
		game.free()
	var boards := Chapters.all()
	var caption_tiles := {}
	var captions := Chapters.Content.read("captions")
	var laws := Chapters.Content.read("lagrangians")
	_expect(captions.size() == boards.size(), "one caption source per campaign board")
	for i in boards.size():
		var note := FigureNote.new(boards[i].id)
		var caption: Dictionary = captions.get(boards[i].id, {})
		_expect(not caption.is_empty() and laws.has(caption.lagrangian)
			and note.callouts == caption.get("callouts", [])
			and note.source == caption.text + "\n\\[" + laws[caption.lagrangian] + "\\]",
			"compiled caption matches the current JSON for " + boards[i].id)
		_expect(note.tile >= 0 and not caption_tiles.has(note.tile) and not note.source.contains("\\textbf{Figure")
			and note.source.contains("\\mathcal{L}"),
			"figure %d has editable TeX and the matching compiled Lagrangian" % (i + 1))
		caption_tiles[note.tile] = true
	_expect(FigureNote.new("o-photon-stub").callouts[0].anchor == "j",
		"the first QED vertex is labeled at the junction")
	_expect(FigureNote.new("w-first-w").callouts.size() == 2,
		"one board can introduce two particles")
	var draft := FigureNote.new("draft-without-a-caption")
	_expect(draft.tile < 0 and draft.callouts.is_empty(), "custom playtests need not have a shipped caption")
	_expect(FigureNote._pages.all(func(page): return page.get_width() <= 4096 and page.get_height() <= 4096),
		"the caption atlas fits in a portable WebGL texture")


func _expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)


func _failed_replay() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	game._open(3)
	var draft: Diagram = game.draft
	draft.add("j", "b", B.WAVE)
	var offset: Vector2 = game.diagram_offset
	var before := draft.strokes.duplicate(true)
	game._submit()
	var replay: Replay = game.replay
	_expect(replay != null and not game.solved and game.figure == null and not game.completed[3]
		and not game.book_solutions.has(3), "bad checks replay without accepting or revealing a solution")
	_expect(replay.tracks.size() == 2 and replay.tracks.all(func(t):
		return t.to == "j" and t.stopped and t.alpha_at(replay.duration) > 0.0)
		and game.session.faults.arrows.is_empty(), "two incoming particles stop at the type error without emitting")
	var photon: Replay.Track = replay.tracks.filter(func(t): return t.kind == B.WAVE).front()
	_expect(photon.bright_segment(1.0)[-1].is_equal_approx(draft.nodes.j.at)
		and photon.packet_range(1.0).x < photon.distance, "a stopped photon holds its front at the bad point")
	game._process(replay.play_time * 0.5)
	_expect(game.diagram_offset == offset, "failed checks stay aligned with the editing position")
	game._process(replay.play_time)
	_expect(game.replay == null and game.draft == draft and draft.strokes == before and draft.can_undo()
		and game.session.faults.stops.has("j"), "return to the same editable draft with its diagnosis")
	_expect(game.session.faults.marks_junction(draft, "j") and not game.session.faults.marks_junction(draft, "b"),
		"1.4 marks only the illegal interaction and leaves the photon terminal clear")
	game._undo()
	_expect(game.session.faults.stops.is_empty() and draft.can_redo(), "undo clears the changed warning")

	game._open(game.chapter_starts[1] + 2)
	draft = game.draft
	var moves: Array = Moves.solutions()["a-exchange"]
	_draw_moves(game, [["a", "tlp", B.SOLID]] + moves.slice(1), true)
	game._submit()
	replay = game.replay
	_expect(replay.tracks.any(func(t): return t.to == "tlp" and t.stopped)
		and replay.tracks.any(func(t): return t.to == "br" and t.lands)
		and replay.tracks.all(func(t): return not replay.impacts.has(t.from)),
		"a backwards join blocks the upper path while the other electron continues")
	var hints := Paper.swaps(draft, game.session.faults)
	_expect(hints.size() == 1 and hints.values()[0].stroke == 0 and game.session.faults.arrows.keys() == ["tlp"],
		"the first blocked join points to the editable badge without a second downstream warning")
	_expect(not game.session.faults.marks_junction(draft, "a"), "a swap hint replaces the junction cross")
	_expect(Paper.swaps(draft, game.session.faults, 0.0).is_empty(),
		"the arrow warning waits for impact")
	game._process(replay.play_time)
	_click(hints.keys()[0], true)
	_expect(draft.analysis.valid and not game.solved and game.session.faults.arrows.is_empty(),
		"tapping the swap repairs the direction and leaves Check to the player")
	game._submit()
	_expect(game.solved and game.replay.impacts.is_empty(), "corrected checks play the normal solution")

	game._open(5)
	_draw_moves(game, [["tl", "tr", B.SOLID], ["bl", "a", B.SOLID], ["b", "br", B.SOLID]], false)
	draft = game.draft
	game._submit()
	var faults: Paper.CheckFeedback = game.session.faults
	_expect(game.replay.impacts.keys() == ["a"] and game.replay.tracks.size() == 2,
		"1.6 never schedules an impact beyond the first blocked junction")
	_expect(not faults.marks_junction(draft, "a", 0.0) and faults.marks_junction(draft, "a", game.replay.impacts.a),
		"the first warning appears on contact")
	game._process(game._play_time())
	_expect(faults.marks_junction(draft, "a") and not faults.marks_junction(draft, "b"),
		"1.6 marks only the first open junction the particle encounters")
	_expect(faults.dim_edges.keys() == [0, 3] and faults.dim_junctions.keys() == ["b"],
		"the untouched photon, far junction and exit darken while both active branches stay bright")
	var checked := Paper.ink_plan(draft, false, faults.dim_edges)
	var original := Paper.ink_plan(draft, false)
	_expect(checked.lines[0].ink == Notation.EM_INK * Paper.UNREACHED and checked.badges[0][0].ink == Paper.UNREACHED
		and checked.lines[1].ink == Paper.INK and original.badges[0][0].ink == Paper.INK,
		"unreached waves and badges darken together without tinting the original drawing")
	game.session.clear_feedback()
	_expect(not faults.dim_edges.is_empty() and not faults.dim_junctions.is_empty(),
		"clearing a gesture without changing the drawing preserves the last path")
	game._undo()
	_expect(faults.dim_edges.is_empty() and faults.dim_junctions.is_empty() and faults.marks_junction(draft, "a"),
		"an unrelated edit restores all brightness and keeps the untouched junction warning")
	game._undo(true)
	_expect(faults.dim_edges.is_empty() and faults.dim_junctions.is_empty(), "redo does not revive stale shading")
	game._submit()
	game._submit()
	_expect(game.replay == null and faults.dim_junctions.has("b"), "skipping a repeat replay keeps its path")
	game._reset()
	_expect(game.session.faults.stops.is_empty() and game.session.faults.dim_edges.is_empty()
		and game.session.faults.dim_junctions.is_empty(), "reset removes all warnings and shading")
	game._start(B.bridge(B.CIRCLE, B.CIRCLE))
	game._submit()
	draft = game.draft
	faults = game.session.faults
	_expect(faults.marks_junction(draft, "upper") and faults.marks_junction(draft, "lower")
		and faults.dim_junctions.is_empty() and faults.dim_edges.keys() == [1, 3],
		"two independent incoming particles each reveal their first illegal junction")
	_draw_moves(game, [["upper", "lower", B.WAVE]], false)
	_expect(faults.stops.is_empty() and faults.dim_edges.is_empty(), "repairing both junctions clears both warnings")
	game._open(game.chapter_starts[7] + 1)
	game._submit()
	game._process(game._play_time())
	_expect(game.session.rejected and game.session.pieces.size() > 1 and game.session.feedback.is_empty(),
		"8.2 keeps disconnected diagram feedback wordless after replay")
	game.free()


func _solution_replay() -> void:
	var boards := {}
	for board in Chapters.all():
		boards[board.id] = board
	boards.merge(OldOpening.all())
	boards.merge(OldAntimatter.all())
	boards["w-dashed"] = OldWeak.dashed()
	var solutions := Moves.solutions()
	solutions.merge(Moves.retired())
	_expect(Replay.pace(B.WAVE) == 1.0 and Replay.pace(P.CURL) == 1.0
		and Replay.pace(B.CIRCLE) < Replay.pace(B.TRIANGLE)
		and Replay.pace(B.TRIANGLE) < Replay.pace(P.W) and Replay.pace(P.W) < 4.0,
		"the replay uses finite massless travel time and a compressed rest-mass scale")
	var crossing_times := {}
	for id in ["o-solid-continuation", "o-wave-continuation", "w-dashed"]:
		var draft := Diagram.new(boards[id])
		draft.add("lp", "rp", draft.board.brush)
		var track := Replay.new(draft).tracks[0]
		crossing_times[track.kind] = track.end - track.begin
	_expect(crossing_times[B.WAVE] < crossing_times[B.CIRCLE] * 0.75
		and crossing_times[B.WAVE] < crossing_times[P.NU_E] * 0.80,
		"photons cross the same screen distance noticeably sooner, even including tail clearance")
	for kind in [B.WAVE, P.W, P.Z, P.HIGGS, P.CURL, "rg"]:
		var track := Replay.Track.new()
		track.kind = kind
		var start := Vector2(200, 300)
		var finish := Vector2(410, 300)
		track.chord_distance = start.distance_to(finish)
		track.points = Notation.trace_path(start, finish, kind, {})
		track.measure()
		for mode in [Replay.TRAVEL, Replay.NETWORK, Replay.EXCHANGE]:
			track.mode = mode
			var entry := track.bright_segment(0.0)
			var exit := track.bright_segment(1.0)
			var tip_arrival := track.bright_segment(track.distance / (track.distance + track.packet_length()))
			_expect(entry[0] == start and entry[-1] == start and exit[0] == finish and exit[-1] == finish
				and tip_arrival[-1].is_equal_approx(finish) and not tip_arrival[0].is_equal_approx(finish),
				"%s mode %d traverses its full packet length" % [kind, mode])
	for id in ["a-pair", "o-bridge", "o-loop", "o-loop-rail", "s-color-transfer", "s-color-cascade", "c-split", "c-four-gluons"]:
		var draft := Diagram.new(boards[id])
		var brush: String = draft.board.brush
		for move: Array in solutions[id]:
			if move.size() == 3:
				brush = move[2]
			draft.add(move[0], move[1], brush)
		var replay := Replay.new(draft)
		_expect(draft.analysis.valid and replay.opacity(0.0) == 1.0
			and replay.opacity(Replay.LEAD) < 0.3, "%s replays against the faded solution" % id)
		_expect(replay.tracks.all(func(t: Replay.Track) -> bool:
			return (t.begin < t.end and t.end < replay.duration
				and t.at(0.0).is_equal_approx(draft.nodes[t.from].at)
				and t.at(1.0).is_equal_approx(draft.nodes[t.to].at))),
			"%s tracks run to the exact drawn endpoints" % id)
		match id:
			"a-pair":
				var incoming := replay.tracks.filter(func(t: Replay.Track) -> bool: return t.to == "a")
				var outgoing := replay.tracks.filter(func(t: Replay.Track) -> bool: return t.from == "b")
				var photon: Replay.Track = replay.tracks.filter(func(t: Replay.Track) -> bool:
					return t.kind == B.WAVE)[0]
				_expect(replay.tracks.size() == 5 and incoming.size() == 2 and outgoing.size() == 2,
					"annihilation joins the full legs across ports")
				_expect(incoming[0].antiparticle != incoming[1].antiparticle and
					outgoing[0].antiparticle != outgoing[1].antiparticle,
					"the pairs show opposite charges despite traveling in the same direction")
				_expect(incoming.all(func(t: Replay.Track) -> bool: return t.end == photon.begin) and
					outgoing.all(func(t: Replay.Track) -> bool: return t.begin == photon.end),
					"both legs meet, then the photon passes, then both legs emerge")
				_expect(is_equal_approx(replay.play_time * 0.67, replay.duration)
					and is_equal_approx(replay.story_at(replay.playback_at(photon.begin)), photon.begin),
					"replay speed is 67 percent on the shared clock, including handoffs")
				_expect((photon.end - photon.begin) / photon.distance <
					(incoming[0].end - incoming[0].begin) / incoming[0].distance,
					"the photon covers the drawn path faster per unit distance than the electron")
				_expect(outgoing.all(func(t: Replay.Track) -> bool:
					var after := t.end + 0.1
					return t.at(t.progress_at(after)) == draft.nodes[t.to].at and t.alpha_at(after) == 1.0),
					"both charges remain visibly centered on the final dots after arriving")
				_expect(incoming.all(func(t: Replay.Track) -> bool: return t.alpha_at(t.end + 0.01) == 0.0)
					and photon.alpha_at(photon.end + 0.01) == 0.0,
					"junctions hand off immediately rather than holding an arrival glyph")
				_expect(outgoing.all(func(t: Replay.Track) -> bool:
					var fade := t.alpha_at(t.end + Replay.LANDING * 0.85)
					return fade > 0.0 and fade < 1.0 and is_zero_approx(t.alpha_at(replay.duration))),
					"terminal glyphs fade only after landing, before the next puzzle")
				_expect(photon.points == Notation.trace_path(draft.nodes.a.at, draft.nodes.b.at, B.WAVE, draft.board)
					and photon.at(0.47).distance_to(draft.nodes.a.at.lerp(draft.nodes.b.at, 0.47)) > 3.0,
					"the photon follows the visible waveform rather than the chord")
				var middle := photon.points.size() / 2
				var half := 3 * Notation.WAVE_STEPS / 2
				var full_run := photon.distance + photon.packet_length()
				var lit := photon.bright_segment(photon.lengths[middle + half] / full_run)
				_expect(lit == photon.points.slice(middle - half, middle + half + 1),
					"the photon highlight is exactly three wavelengths of the drawn line")
				var entering := photon.bright_segment(0.0)
				var exiting := photon.bright_segment(1.0)
				var tip_arrival := photon.bright_segment(photon.distance / full_run)
				_expect(entering[0] == draft.nodes.a.at and entering[-1] == draft.nodes.a.at
					and exiting[0] == draft.nodes.b.at and exiting[-1] == draft.nodes.b.at,
					"the photon enters head first and only ends when its tail clears the vertex")
				_expect(tip_arrival[-1].is_equal_approx(draft.nodes.b.at)
					and tip_arrival[0].x < draft.nodes.b.at.x - 50.0 and full_run > photon.distance,
					"the tip reaches the vertex before the tail, and the extra travel counts toward the handoff")
				_expect(incoming.all(func(t: Replay.Track) -> bool:
					return t.at(t.progress_at(t.begin)).is_equal_approx(draft.nodes[t.from].at)),
					"electrons still start centered on the terminal dots")
			"o-bridge":
				var pulse: Replay.Track = replay.tracks.filter(func(t: Replay.Track) -> bool:
					return t.mode == Replay.EXCHANGE)[0]
				var out := replay.tracks.filter(func(t: Replay.Track) -> bool:
					return t.mode == Replay.TRAVEL and t.from in ["upper", "lower"])
				_expect(out.size() == 2 and out[0].begin == out[1].begin
					and pulse.begin < out[0].begin and out[0].begin < pulse.end,
					"both scattering legs keep moving while the virtual exchange pulses")
				_expect(pulse.bright_segment(0.3)[0].y < pulse.bright_segment(0.6)[0].y,
					"vertical exchanges illuminate their own line in the same way")
				var top: Replay.Track = replay.tracks.filter(func(t: Replay.Track) -> bool:
					return t.mode == Replay.TRAVEL and t.to == "upper")[0]
				var bottom: Replay.Track = out.filter(func(t: Replay.Track) -> bool:
					return t.from == "lower")[0]
				var launch := top.at(top.progress_at(pulse.begin))
				var catch_at := bottom.at(bottom.progress_at(pulse.end))
				_expect(pulse.contact and pulse.from == "upper" and pulse.to == "lower"
					and is_equal_approx(launch.x + Notation.ELECTRON_RADIUS,
						draft.nodes.upper.at.x - Notation.STROKE_WIDTH * 0.5)
					and is_equal_approx(catch_at.x - Notation.ELECTRON_RADIUS, draft.nodes.lower.at.x),
					"the upper electron launches on leading-edge contact and the lower catches on trailing-edge contact")
				_expect(pulse.bright_segment(0.0)[-1] == draft.nodes.upper.at
					and pulse.bright_segment(1.0)[-1] == draft.nodes.lower.at
					and pulse.bright_segment(1.0, 1.0)[0] == draft.nodes.lower.at
					and pulse.alpha_at(pulse.end) == 1.0,
					"the leading edge makes contact before the trailing edge clears")
				var display_start := replay.playback_at(pulse.begin)
				var display_end := replay.playback_at(pulse.end)
				_expect(display_end - display_start > 0.18
					and absf(replay.story_at(display_start) - pulse.begin) < 0.0001
					and absf(replay.story_at(display_end) - pulse.end) < 0.0001,
					"the shared clock makes the contact readable without desynchronizing the rails")
			"o-loop", "o-loop-rail":
				var legs := {}
				for track in replay.tracks:
					legs[[track.from, track.to]] = track
				var launch: Replay.Track = legs[["at" if id == "o-loop" else "upper", "a"]]
				var top: Replay.Track = legs[["a", "b"]]
				var left: Replay.Track = legs[["a", "d"]]
				var right: Replay.Track = legs[["b", "c"]]
				var bottom: Replay.Track = legs[["d", "c"]]
				_expect([top, left, right, bottom].all(func(t: Replay.Track) -> bool: return t.mode == Replay.TRAVEL)
					and launch.end == top.begin and launch.end == left.begin and launch.end > launch.begin,
					"%s launches both fermion paths when the input photon reaches the box" % id)
				_expect(top.end == right.begin and left.end == bottom.begin
					and legs[["dt", "d"]].end == left.end and legs[["b", "bt"]].begin == top.end,
					"%s times its two side photons to the right vertices" % id)
				_expect(right.end == bottom.end and right.end == legs[["c", "ct"]].begin,
					"%s reunites the pair before the final photon leaves" % id)
				if id == "o-loop-rail":
					_expect(legs[["upperl", "upper"]].end == launch.begin
						and legs[["upper", "upperr"]].begin == launch.begin,
						"the rail keeps moving as it emits the photon into the box")
			"s-color-transfer", "s-color-cascade", "c-split", "c-four-gluons":
				var gluons := replay.tracks.filter(func(t: Replay.Track) -> bool: return t.kind in P.COLOR_CURLS)
				_expect(not gluons.is_empty(), "%s contains colored gluon packets" % id)
				for t: Replay.Track in gluons:
					var edge: Array = draft.edges.filter(func(e: Array) -> bool:
						return e[0] in [t.from, t.to] and e[1] in [t.from, t.to])[0]
					var tag: String = edge[2] if edge[0] == t.from else edge[2][1] + edge[2][0]
					_expect(t.kind == tag and t.bright_segment(0.0)[-1] == draft.nodes[t.from].at
						and t.bright_segment(0.0, 0.0, true)[-1] == draft.nodes[t.to].at,
						"%s starts both colors together in the directions of the drawn arrows" % id)
					var axis := t.points[0].direction_to(t.points[-1])
					var forward := t.bright_segment(0.4)[-1] - t.bright_segment(0.2)[-1]
					var backward := t.bright_segment(0.4, 0.0, true)[-1] - t.bright_segment(0.2, 0.0, true)[-1]
					_expect(forward.dot(axis) > 0.0 and backward.dot(axis) < 0.0
						and t.bright_segment(1.0)[-1] == draft.nodes[t.to].at
						and t.bright_segment(1.0, 0.0, true)[-1] == draft.nodes[t.from].at,
						"%s advances and delivers both colors in opposite directions on one clock" % id)


func _opening_replay() -> void:
	var boards := Chapters.all()
	var answers := Moves.solutions()
	var staircase := Diagram.new(boards[6])
	for move: Array in answers["o-staircase"]:
		staircase.add(move[0], move[1], move[2] if move.size() == 3 else B.WAVE)
	var tracks := Replay.new(staircase).tracks
	for i in 5:
		var ids := ["l", "a", "b", "c", "d", "e"]
		_expect(tracks.any(func(track: Replay.Track) -> bool:
			return P.matter(track.kind) and track.from == ids[i] and track.to == ids[i + 1]),
			"the staircase electron follows %s → %s" % [ids[i], ids[i + 1]])

	var fixture := B.make([B.SOLID], B.SOLID)
	B.node(fixture, "a", 310, 350, B.JUNCTION)
	B.node(fixture, "b", 810, 350, B.JUNCTION)
	B.node(fixture, "tl", 560, 180, B.TERMINAL)
	fixture.fixed = [["a", "b", B.SOLID]]
	var pair := Diagram.new(fixture)
	var covered := pair.propose("b", "a", B.SOLID)
	_expect(covered.block == Diagram.Block.CROSSING and not pair.commit(covered, false),
		"drawing back over an occupied connection warns before release")
	var on_line: Vector2 = pair.nodes.a.at.lerp(pair.nodes.b.at, 0.5) + Vector2.UP * 6
	_expect(pair.propose("tl", "", B.SOLID, on_line).block == Diagram.Block.ON_INK,
		"approaching the middle of an existing line warns without a snap target")
	var arc := Diagram.new(boards[11])
	arc.add("a", "b", B.SOLID)
	tracks = Replay.new(arc).tracks
	var parallel := tracks.filter(func(track: Replay.Track) -> bool: return track.from == "a" and track.to == "b")
	_expect(parallel.size() == 2 and parallel.all(func(track: Replay.Track) -> bool:
		return track.mode == Replay.TRAVEL and track.begin == tracks[0].end and track.end == tracks[-1].begin),
		"the photon and curved electron arc share a launch and reunion")

	var alternative := Diagram.new(boards[5])
	for move: Array in [["tl", "a"], ["tr", "a"], ["bl", "b"], ["br", "b"]]:
		alternative.add(move[0], move[1], B.SOLID)
	_expect(alternative.analysis.valid and Replay.new(alternative).tracks.any(func(track: Replay.Track) -> bool:
		return track.kind == B.WAVE and track.mode == Replay.EXCHANGE and track.contact),
		"an alternate pairing gets a synchronized exchange along its horizontal photon")

	var nested := Diagram.new(boards[12])
	for move: Array in answers["o-nested"].slice(0, 4):
		nested.add(move[0], move[1], B.SOLID)
	for move: Array in [["ol", "l"], ["it", "ot"], ["ib", "ob"], ["r", "or"]]:
		nested.add(move[0], move[1], B.WAVE)
	tracks = Replay.new(nested).tracks
	var arrivals := tracks.filter(func(track: Replay.Track) -> bool: return track.from == "l" and track.to == "ol")
	var arms := tracks.filter(func(track: Replay.Track) -> bool: return track.from == "ol" and P.matter(track.kind))
	_expect(nested.analysis.valid and arrivals.size() == 1 and arms.size() == 2
		and arms.all(func(track: Replay.Track) -> bool: return track.begin == arrivals[0].end),
		"the nested ring starts at the actual arrival vertex with reversed gestures")


func _weave_replay() -> void:
	var boards := Chapters.all()
	var index := boards.map(func(board: Dictionary) -> String: return board.id).find("a-weave")
	var weave := Diagram.new(boards[index])
	for move: Array in Moves.solutions()["a-weave"]:
		weave.add(move[0], move[1], B.SOLID)
	_expect_compton_replay(weave, "p1", "p2")

	var legacy := boards[index].duplicate(true)
	legacy.erase("replay_policy")
	var migrated := Pack.decode(Pack.encode([legacy]), boards)
	_expect(migrated.levels[legacy.id].replay_policy == B.REPLAY_COMPTON,
		"old edits of Weave inherit the original replay policy")
	legacy.replay_policy = "unrecognized"
	_expect(Pack.decode(Pack.encode([legacy]), boards).has("error"), "reject invalid replay policies")

	# Try different attachment sites, crossed page order, and a photon built through a port.
	for swapped: bool in [false, true]:
		var board := weave.board.duplicate(true)
		board.id = "draft-abcde12345678901"
		board.chapter = 5
		board.nodes = {}
		B.node(board, "left", 165, 350, B.TERMINAL, B.CIRCLE)
		B.node(board, "right", 965, 350, B.TERMINAL, B.CIRCLE)
		for i in 6:
			B.node(board, str(i), 245 + 125 * i, 350, B.JUNCTION)
		B.node(board, "p1", 145, 149, B.TERMINAL, B.WAVE)
		B.node(board, "p2", 145 if swapped else 976, 521, B.TERMINAL, B.WAVE)
		if swapped:
			board.fixed = [["p1", "4", B.WAVE], ["p2", "1", B.WAVE],
				["0", "3", B.WAVE, 58.0], ["2", "5", B.WAVE, -58.0]]
		else:
			B.node(board, "tip", 927, 435, B.PORT)
			board.fixed = [["0", "p1", B.WAVE], ["p2", "tip", B.WAVE], ["tip", "5", B.WAVE],
				["1", "3", B.WAVE, 58.0], ["2", "4", B.WAVE, -58.0]]
		var draft := Diagram.new(board)
		var rail := ["left", "0", "1", "2", "3", "4", "5", "right"]
		for i in range(1, rail.size()):
			draft.add(rail[i - 1], rail[i], B.SOLID)
		_expect_compton_replay(draft, "p2" if swapped else "p1", "p1" if swapped else "p2")


func _expect_compton_replay(draft: Diagram, incoming: String, outgoing: String) -> void:
	_expect(draft.analysis.valid, "the Compton replay fixture is a playable drawing")
	var replay := Replay.new(draft)
	var photons := replay.tracks.filter(func(track: Replay.Track) -> bool:
		return track.kind == B.WAVE and (draft.nodes[track.from].role == B.TERMINAL
			or draft.nodes[track.to].role == B.TERMINAL))
	var inputs := photons.filter(func(track: Replay.Track) -> bool: return track.from == incoming)
	var outputs := photons.filter(func(track: Replay.Track) -> bool: return track.to == outgoing)
	_expect(photons.size() == 2 and inputs.size() == 1 and outputs.size() == 1,
		"Weave absorbs one external photon and emits the other")
	if inputs.size() == 1 and outputs.size() == 1:
		var absorbed: Replay.Track = inputs[0]
		var emitted: Replay.Track = outputs[0]
		_expect(absorbed.mode == Replay.TRAVEL and emitted.mode == Replay.TRAVEL
			and absorbed.end < emitted.begin and absorbed.at(0.0) == draft.nodes[incoming].at
			and emitted.at(1.0) == draft.nodes[outgoing].at,
			"absorption precedes emission and both tracks span their full strokes")


# The alternate direction can also be valid. Verify the suggested fix against
# the rules instead of comparing it to the authored solution.
func _check_reversals(draft: Diagram) -> void:
	for i in draft.strokes.size():
		if not draft.can_reverse(i):
			continue
		var trial: Diagram = draft.copy()
		if not trial.replace(i, trial.strokes[i][2], true) or trial.analysis.valid:
			continue
		var faults := Paper.CheckFeedback.new()
		faults.inspect(trial)
		var replay := Replay.new(trial, 0.0, faults.stops)
		faults.record(trial, replay.tracks, replay.impacts)
		var hints := Paper.swaps(trial, faults)
		if hints.size() == 1:
			var index: int = hints.values()[0].stroke
			trial.replace(index, trial.strokes[index][2], true)
		_expect(trial.analysis.valid, "%s reversed stroke %d has a working single-swap hint" % [draft.board.id, i])


func _replay_campaign() -> void:
	var answers := Moves.solutions()
	var boards := Chapters.all()
	for board in boards:
		var draft := Diagram.new(board)
		var brush: String = board.brush
		for move: Array in answers[board.id]:
			var blocked := draft.nodes.keys().filter(func(id: String) -> bool:
				var slots := draft.slots(id)
				return slots.size() != draft.remaining(id) or Slots.BLOCKED in slots)
			_expect(blocked.is_empty(), "%s step %d has no false blocks %s" % [board.id, draft.strokes.size(), blocked])
			if move.size() == 3:
				brush = move[2]
			if move[1] is Vector2:
				draft.add(move[0], "", brush, move[1])
			else:
				draft.add(move[0], board.tag[1] if move[1] == null else move[1], brush)
		_check_reversals(draft)
		for mark: Dictionary in FigureNote.new(board.id).callouts:
			var point := FigureNote.Callout.target(draft, mark)
			_expect(B.FIELD.has_point(point) and draft.centerlines.any(
				func(path: PackedVector2Array) -> bool: return StrokePath.distance_squared(point, path) < 1.0),
				"%s points to the solved diagram in %s" % [mark.name, board.id])
		var replay := Replay.new(draft)
		_expect(draft.analysis.valid and is_finite(replay.play_time)
			and replay.tracks.all(func(t: Replay.Track) -> bool:
				return (t.end > t.begin and t.alpha_at(lerpf(t.begin, t.end, 0.5)) > 0.0
					and t.at(0.0).is_equal_approx(draft.nodes[t.from].at)
					and t.at(1.0).is_equal_approx(draft.nodes[t.to].at))),
			"%s has a visible, finite replay for every track" % board.id)
		if board.chapter == 0:
			_expect(replay.tracks.all(func(t: Replay.Track) -> bool: return t.mode != Replay.NETWORK),
				"%s plays in sequence" % board.id)
		if board.id in ["o-five-vertex", "o-diamond", "o-three-rings", "o-nested"]:
			_expect(replay.tracks.any(func(t: Replay.Track) -> bool: return t.mode == Replay.EXCHANGE and t.contact),
				"%s syncs at least one photon exchange between the fermion paths" % board.id)
		for id: String in draft.nodes:
			if draft.nodes[id].role != B.JUNCTION:
				continue
			var incoming := replay.tracks.filter(func(t: Replay.Track) -> bool:
				return t.mode == Replay.TRAVEL and t.to == id)
			var outgoing := replay.tracks.filter(func(t: Replay.Track) -> bool:
				return t.mode == Replay.TRAVEL and t.from == id)
			if not incoming.is_empty() and not outgoing.is_empty():
				var arrival: float = incoming[0].end
				_expect(incoming.all(func(t: Replay.Track) -> bool: return t.end == arrival)
					and outgoing.all(func(t: Replay.Track) -> bool: return t.begin == arrival),
					"%s hands off at %s without an early departure" % [board.id, id])
		if board.id in ["c-split", "c-four-gluons"]:
			_expect(replay.tracks.all(func(t: Replay.Track) -> bool: return t.mode == Replay.TRAVEL),
				"%s sequences its gluon tree instead of launching both sides at once" % board.id)
		elif board.id == "m-color-ring":
			_expect(replay.tracks.all(func(t: Replay.Track) -> bool: return t.mode == Replay.TRAVEL)
				and replay.tracks.any(func(t: Replay.Track) -> bool: return t.from == "gl" and t.to == "a")
				and replay.tracks.any(func(t: Replay.Track) -> bool: return t.from == "c" and t.to == "gr"),
				"the two quark paths start at the incoming gluon and reunite at the outgoing gluon")
		elif board.id == "s-photon-exchange":
			_expect(replay.tracks.any(func(t: Replay.Track) -> bool:
				return (t.mode == Replay.EXCHANGE and t.contact
					and replay.playback_at(t.end) - replay.playback_at(t.begin) > 0.15)),
				"%s keeps its exchange attached and visible between the rails" % board.id)
		elif board.id == "w-radiation-choice":
			_expect(replay.tracks.any(func(t: Replay.Track) -> bool: return t.from == "c" and t.to == "pr")
				and replay.tracks.any(func(t: Replay.Track) -> bool: return t.from == "b" and t.to == "zr"),
				"both bosons travel outward from their radiation vertices on opposite sides")
	# A true closed gluon ring has no uniquely ordered handoff along its internal lines.
	var ring: Dictionary = OldOpening.all()["o-loop"]
	var strong := OldStrongColor.flexible_fork()
	for key in ["species", "forces", "directed", "tools", "brush"]:
		ring[key] = strong[key]
	for node: Dictionary in ring.nodes.values():
		if node.role == B.TERMINAL:
			node.kind = P.CURL
	for edge: Array in ring.fixed:
		edge[2] = P.CURL
	var draft := Diagram.new(ring)
	for move: Array in Moves.retired()["o-loop"]:
		draft.add(move[0], move[1], P.CURL)
	_expect(draft.analysis.valid and Replay.new(draft).tracks.filter(func(t: Replay.Track) -> bool:
		return t.mode == Replay.NETWORK).size() == 4, "a closed gluon ring still uses the network sketch")


func _opening_audit() -> void:
	var drawn := [1, 1, 1, 1, 1, 4, 4, 4, 6, 5, 6, 1, 8]
	var electron_pieces := [1, 0, 1, 1, 1, 2, 1, 1, 1, 1, 3, 1, 2]
	var boards := Chapters.all()
	for i in Chapters.starts(boards)[1]:
		var board := boards[i]
		_expect(board.free_junctions == 0, "the exhaustive audit covers every node on " + board.id)
		var report := OpeningAudit.inspect(board)
		_expect(report.valid > 0 and report.drawn.keys() == [drawn[i]]
			and report.fermion_pieces.keys() == [electron_pieces[i]],
			"%s has %d completions with %d required strokes and %d electron paths" % [
				board.id, report.valid, drawn[i], electron_pieces[i]])
		print("%s: %d valid, %d disconnected" % [board.id, report.valid, report.disconnected])

	var diamond := Diagram.new(boards[9])
	for e: Array in [["a", "b"], ["b", "c"], ["c", "d"], ["d", "a"]]:
		diamond.add(e[0], e[1], B.SOLID)
	_expect(not diamond.analysis.valid and diamond.analysis.incomplete == ["b", "d"],
		"a closed electron path cannot clear without an interaction at every marked junction")
	_expect(diamond.add("b", "d", B.WAVE) and diamond.analysis.valid,
		"the diamond clears once every required interaction is valid")


func _antimatter_layouts() -> void:
	var boards := Chapters.all()
	var offset: int = Chapters.starts(boards)[1]
	var terminals := [0, 2, 0, 0, 2, 3, 6, 2, 1]
	var answers := Moves.solutions()
	for i in terminals.size():
		var draft := Diagram.new(boards[offset + i])
		var unconnected := draft.nodes.keys().filter(func(id: String) -> bool:
			return draft.nodes[id].role == B.TERMINAL and draft.analysis.links[id].is_empty())
		var missing := 0
		for id: String in draft.nodes:
			missing += Rules.MAX_DEGREE[draft.nodes[id].role] - draft.analysis.links[id].size()
		_expect(draft.board.directed and unconnected.size() == terminals[i] and draft.board.free_junctions == 0,
			"%s keeps the sketched terminal count and authored connection sites" % draft.board.id)
		_expect(answers[draft.board.id].size() * 2 == missing,
			"%s requires every connection in the diagram" % draft.board.id)
	var exchange := Diagram.new(boards[offset + 2])
	_expect(not exchange.add("tlp", "trp", B.SOLID) and not exchange.add("brp", "blp", B.SOLID)
		and not exchange.analysis.valid, "either direct rail would cross a photon endpoint without attaching to it")
	var rails := Diagram.new(boards[offset + 3])
	_expect(not rails.add("a", "d", B.WAVE) and not rails.analysis.connected,
		"a direct outer-rail bridge would cross the middle rail")


func _rounded_strokes() -> void:
	var board: Dictionary = Chapters.all().filter(func(b): return b.id == "w-loop-links")[0]
	var drawing := Diagram.new(board)
	var blocked := drawing.propose("b", "c", B.SOLID)
	_expect(blocked.block == Diagram.Block.CROSSING and not drawing.commit(blocked, false),
		"the preview and drop both reject a line across the unused right junction")
	var next := drawing.propose("b", "j", B.SOLID)
	_expect(next.block == Diagram.Block.NONE and drawing.commit(next, false) and drawing.undo()
		and not drawing.commit(next, false), "edits invalidate previous placement proposals")
	var a := Vector2(200, 340)
	var b := Vector2(850, 340)
	var field := Paper.FIELD.grow(-14.0)
	var near := PackedVector2Array([a - Vector2(0, 10), b - Vector2(0, 10)])
	var cross := PackedVector2Array([Vector2(525, 180), Vector2(525, 500)])
	var distant := PackedVector2Array([a - Vector2(0, 110), b - Vector2(0, 110)])
	var rise := StrokePath.route(a, b, [near], field)
	var middle := StrokePath.at(a, b, rise, 0.5)
	_expect(not is_zero_approx(rise) and middle.y > a.y and field.has_point(middle),
		"a near-parallel line bends away from the existing line")
	_expect(is_zero_approx(StrokePath.route(a, b, [cross, distant], field)),
		"ordinary crossings and distant parallel lines stay straight")
	var nearby := PackedVector2Array([a - Vector2(0, 24), b - Vector2(0, 24)])
	var departing := PackedVector2Array([Vector2(100, 340), a])
	var tangent := PackedVector2Array([a, b - Vector2(0, 105)])
	_expect(is_zero_approx(StrokePath.route(a, a + Vector2(56, 0), [near], field)),
		"the start of a drag stays straight")
	_expect(is_zero_approx(StrokePath.route(a, b, [nearby, departing, tangent], field)),
		"adjacent tracks, a prior segment at the start, and shallow forks stay straight")
	var straight := StrokePath.centerline(a, b, 0.0)
	var overlap := StrokePath.centerline(a, a + Vector2(30, 0), 0.0)
	_expect(StrokePath.crosses(straight, overlap, [a]), "sharing an endpoint does not allow collinear overlap")
	_expect(StrokePath.crosses(straight, departing, []) and not StrokePath.crosses(straight, departing, [a]),
		"a straight continuation requires a shared node where its tips meet")
	var curved := StrokePath.centerline(Vector2(240, 285), Vector2(800, 285), -80.0)
	var upright := PackedVector2Array([Vector2(520, 330), Vector2(520, 455)])
	_expect(StrokePath.crosses(curved, upright, []) and not StrokePath.crosses(
		PackedVector2Array([curved[0], curved[-1]]), upright, []),
		"crossing detection follows the arc rather than its straight chord")

	var path := Notation.trace_path(a, b, B.WAVE, {}, rise)
	_expect(path[0] == a and path[-1] == b and path[path.size() / 2].is_equal_approx(middle),
		"the curved waveform follows the same arc and snaps to both endpoints")

	var boards := Chapters.all()
	var arc := Diagram.new(boards[11])
	a = arc.nodes.a.at
	b = arc.nodes.b.at
	rise = arc.preview_bend("a", b, "b", B.SOLID)
	_expect(arc.add("a", "b", B.SOLID) and arc.analysis.valid and not is_zero_approx(rise)
		and StrokePath.bend(arc.strokes[0]) == rise, "the preview and committed electron arc agree")
	middle = StrokePath.at(a, b, rise, 0.5)
	_expect(arc.editable_stroke_at(middle, 14.0) == 0 and arc.over_ink(middle)
		and arc.editable_stroke_at((a + b) * 0.5, 14.0) == -1, "the visible arc is selectable")
	var replay := Replay.new(arc)
	_expect(replay.tracks.any(func(track: Replay.Track) -> bool:
		return P.matter(track.kind) and track.points.has(middle)), "playback follows the drawn arc")
	_expect(arc.undo() and arc.strokes.is_empty() and not arc.analysis.valid, "undo removes the arc")
	_expect(arc.add("b", "a", B.SOLID) and arc.analysis.valid and is_equal_approx(
		StrokePath.bend(arc.strokes[0]), -rise), "reversing the gesture preserves the arc")

	var rings := Diagram.new(boards[10])
	var r: float = rings.nodes.rl.at.distance_to(rings.nodes.rr.at) * 0.5
	var center: Vector2 = rings.nodes.rl.at.lerp(rings.nodes.rr.at, 0.5)
	for i in [8, 9]:
		_expect(Array(rings.centerlines[i]).all(func(point: Vector2) -> bool:
			return is_equal_approx(point.distance_to(center), r)), "the fixed arcs form a round loop")


func _weak_boson_notation() -> void:
	var a := Vector2(200, 350)
	var b := Vector2(450, 350)
	var phase := 0.12
	var w := Notation.trace_path(a, b, P.W, {})
	var z := Notation.trace_path(a, b, P.Z, {})
	var shifted := Notation.trace_path(a, b, P.W, {}, 0.0, phase)
	_expect(w == z and Notation.trace_path(a, b, P.Z, {}, 0.0, 0.6) == z,
		"the weak bosons share a zigzag and the Z ignores the animation phase")
	_expect(shifted[0] == a and shifted[-1] == b and is_equal_approx(w[7].x - shifted[7].x, 25.0 * phase)
		and is_equal_approx(shifted[7].y, w[7].y),
		"the charged zigzag scrolls toward the head without moving its endpoints")
	for step in 20:
		var teeth := Notation.trace_path(a, b, P.W, {}, 0.0, float(step) / 20.0)
		_expect(Array(teeth).slice(2, -2).all(func(point: Vector2) -> bool:
			return is_equal_approx(absf(point.y - a.y), 8.0)),
			"interior corners keep their full height at phase step %d" % step)
	var tint := Color(Color.BLACK, 0.5)
	_expect(Notation.stroke_ink(P.W, {}, tint) == Color(Notation.WEAK_INK, 0.5)
		and Notation.stroke_ink(P.Z, {}, tint) == Notation.stroke_ink(P.W, {}, tint),
		"W and Z use the same lavender and respect the requested opacity")
	_expect(Notation.stroke_ink(B.WAVE, {}, tint) == Color(Notation.EM_INK, 0.5)
		and [P.NU_E, P.NU_M, P.DASH, P.UP, P.CHARM, P.TOP].all(func(kind: String) -> bool:
			return Notation.dotted(kind, {}))
		and [B.CIRCLE, B.TRIANGLE, P.DOWN, P.STRANGE, P.BOTTOM].all(func(kind: String) -> bool:
			return not Notation.dotted(kind, {})),
		"yellow photons and dotted upper-doublet strands encode separate properties")

	var boards := Chapters.all()
	var index := boards.map(func(board: Dictionary) -> String: return board.id).find("w-exchange")
	var game := Game.instantiate()
	root.add_child(game)
	game._open(index)
	_expect(game.draft.add("b", "a", P.W) and game.draft.analysis.valid
		and game.draft.can_reverse(0) and game.draft.replace(0, P.W, true) and not game.draft.analysis.valid
		and game.draft.replace(0, P.W, true) and game.draft.analysis.valid,
		"reversing the W flips whether this exchange balances charge")
	game._process(0.5)
	var sampled: float = game.session.boson_phase
	_expect(sampled > 0.0, "a placed W animates during play")
	game._submit()
	game._process(0.05)
	var track: Replay.Track = game.replay.tracks.filter(func(t: Replay.Track) -> bool: return t.kind == P.W)[0]
	var expected := Notation.trace_path(game.draft.nodes.b.at, game.draft.nodes.a.at,
		P.W, game.draft.board, 0.0, sampled)
	if track.from == "a":
		expected.reverse()
	_expect(game.session.boson_phase == sampled and track.points == expected,
		"the replay follows the zigzag at the exact phase shown on the board")
	game._open(boards.map(func(board: Dictionary) -> String: return board.id).find("s-quark-loops"))
	game._process(0.5)
	sampled = game.session.boson_phase
	_expect(sampled > 0.0, "a colored gluon scrolls during play")
	game.chamber.still = true
	game._process(0.5)
	_expect(game.session.boson_phase == sampled, "reduced motion keeps gluon stripes still")
	game._open(boards.map(func(board: Dictionary) -> String: return board.id).find("f-w-choice"))
	_choose_brush(game, P.W, false)
	_drag(_point(game, "j"), _point(game, "w"), false)
	_expect(game.draft.strokes == [["w", "j", P.W]] and game.draft.analysis.valid,
		"dragging a W toward the lower terminal follows its visible arrow and conserves charge")
	game.free()


func _charged_weak_loop() -> void:
	for ends in [["a", "b"], ["b", "a"]]:
		var arc := B.make([B.SOLID, P.W], B.SOLID)
		B.node(arc, "a", 300, 350, B.JUNCTION)
		B.node(arc, "b", 700, 350, B.JUNCTION)
		arc.bends = [["a", "b", B.SOLID, 68.0]]
		var curve := Diagram.new(arc)
		_expect(curve.add(ends[0], ends[1], B.SOLID), "draw a bent solid")
		var solid: Array = curve.strokes[0]
		var charged := Diagram.Stroke.gesture(ends[0], ends[1], P.W, solid[3])
		_expect(curve.replace(0, P.W) and curve.strokes[0] == charged and charged[3] == -solid[3]
			and curve.undo() and curve.strokes[0] == solid and curve.redo() and curve.strokes[0] == charged
			and curve.replace(0, B.SOLID) and curve.strokes[0] == solid, "retyping preserves bend and visible flow")
	var board := B.make([B.SOLID, P.DASH, P.W], P.DASH)
	board.merge({"species": [B.CIRCLE, P.NU_E], "forces": [P.W], "directed": true,
		"w_charge": true, "parallel_lines": true})
	B.node(board, "l", 145, 350, B.TERMINAL, P.W)
	B.node(board, "a", 370, 350, B.JUNCTION)
	B.node(board, "b", 750, 350, B.JUNCTION)
	B.node(board, "r", 975, 350, B.TERMINAL, P.W)
	board.fixed = [["l", "a", P.W]]
	board.bends = [["a", "b", P.DASH, 100.0], ["b", "a", B.SOLID, 2.0]]
	var draft := Diagram.new(board)
	_expect(draft.add("a", "b", P.DASH) and draft.add("b", "a", B.SOLID),
		"electron and neutrino strokes follow distinct authored arcs between the same junctions")
	_expect(draft.add("r", "b", P.W) and not draft.analysis.valid
		and draft.analysis.mismatches == ["b"], "an incorrect W charge direction fails at its junction")
	_expect(draft.replace(2, P.W, true) and draft.analysis.valid,
		"reversing the W restores charge conservation")

	var opposite_gesture := Diagram.new(board)
	_expect(opposite_gesture.add("b", "a", P.DASH) and opposite_gesture.add("b", "a", B.SOLID)
		and opposite_gesture.add("b", "r", P.W) and not opposite_gesture.analysis.valid
		and opposite_gesture.can_reverse(0), "neutrino flow must follow the drawn arrow")
	_expect(opposite_gesture.replace(0, P.DASH, true) and opposite_gesture.analysis.valid
		and opposite_gesture.undo() and not opposite_gesture.analysis.valid
		and opposite_gesture.redo() and opposite_gesture.analysis.valid,
		"reversing a neutrino repairs its flow and supports undo and redo")
	var tracks := Replay.new(opposite_gesture).tracks
	_expect(tracks.any(func(track: Replay.Track) -> bool:
		return track.kind == P.NU_E and track.from == "a" and track.to == "b" and not track.antiparticle),
		"the replay follows the corrected neutrino arrow")

	var continuation := B.continuation(P.DASH, P.NU_E)
	continuation.merge({"species": [P.NU_E], "forces": [], "directed": true})
	continuation.nodes.l.outgoing = true
	continuation.nodes.r.outgoing = true
	var incompatible := Diagram.new(continuation)
	_expect(incompatible.add("lp", "rp", P.DASH) and incompatible.analysis.connected
		and not incompatible.analysis.valid,
		"the same neutrino line cannot satisfy contradictory flow at its two terminals")

	var vertex := B.make([P.W, P.Z], P.Z)
	vertex.merge({"species": [], "forces": [P.W, P.Z], "directed": true, "w_charge": true})
	B.rail(vertex, "j", 350, P.W)
	B.node(vertex, "z", 560, 500, B.TERMINAL, P.Z)
	draft = Diagram.new(vertex)
	_expect(draft.add("j", "z", P.Z) and draft.analysis.valid, "the WWZ vertex accepts conserved W charge")
	vertex.fixed[1] = ["jr", "j", P.W]
	draft = Diagram.new(vertex)
	_expect(draft.add("j", "z", P.Z) and not draft.analysis.valid, "a neutral Z cannot absorb two like W charges")


func _terminal_markers() -> void:
	var board := Chapters.all()[3]
	var diagram := Diagram.new(board)
	_expect(diagram.terminal_kind("t") == B.CIRCLE and diagram.terminal_kind("p") == B.WAVE
		and diagram.terminal_kind("b").is_empty(), "fixed strokes identify their endpoints; loose terminals are neutral")
	_expect(diagram.add("j", "b", B.WAVE) and diagram.terminal_kind("b") == B.WAVE and not diagram.analysis.valid,
		"an incorrect stroke still changes the terminal to its own particle")
	_expect(diagram.replace(0, B.SOLID) and diagram.terminal_kind("b") == B.SOLID and diagram.analysis.valid,
		"replacing the stroke changes the marker and rechecks the intended type")
	_expect(diagram.remove(0) and diagram.terminal_kind("b").is_empty(),
		"removing the stroke restores the neutral marker")

	var game := Game.instantiate()
	root.add_child(game)
	game._open(5)
	_draw_moves(game, [["tl", "a", B.SOLID]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.session.pieces.size() > 1 and game.session.unfinished.has("a") and game.session.unfinished.has("bl")
		and game.session.unfinished.has("br") and "tl" not in game.session.unfinished,
		"Check highlights attached junctions with missing legs and unconnected terminals")
	game._process(2.0)
	_expect(game.session.flash == 0.0 and game.session.unfinished.has("bl"), "the terminal highlight persists after the flash")
	_draw_moves(game, [["bl", "a", B.SOLID]], true)
	_expect(game.session.unfinished.is_empty(), "the next stroke clears the incomplete highlights")
	game.free()


func _continuation_rules() -> void:
	var boards := Chapters.all()
	var expected := ["o-solid-continuation", "o-wave-continuation"]
	for i in expected.size():
		var board := boards[i]
		var diagram := Diagram.new(board)
		var kind := B.CIRCLE if i == 0 else B.WAVE
		var brush := B.SOLID if i == 0 else B.WAVE
		_expect(board.id == expected[i] and board.tools == [brush] and board.brush == brush,
			"the first two boards introduce solid then wave with one brush each")
		_expect(board.nodes.values().all(func(n: Dictionary): return n.at.y == 350.0)
			and board.nodes.l.at.x + board.nodes.r.at.x == Paper.SIZE.x
			and board.nodes.lp.at.x + board.nodes.rp.at.x == Paper.SIZE.x,
			"all four points are horizontally aligned and symmetric")
		_expect(board.nodes.l.kind == kind and board.nodes.r.kind == kind
			and board.fixed.all(func(e: Array): return e[2] == kind),
			"both terminals and fixed stubs match")
		_expect(not diagram.analysis.connected and diagram.can_attach("lp") and diagram.can_attach("rp")
			and not diagram.can_attach("l") and not diagram.can_attach("r"), "only the inner tips are open")
		_expect(diagram.add("rp", "lp", brush) and diagram.analysis.valid,
			"one drag from right to left also completes the board")


func _muon_notation() -> void:
	_expect([B.TRIANGLE, P.NU_M, P.NU_E].all(func(kind: String) -> bool: return P.shape(kind) == B.CIRCLE),
		"charged and neutral leptons share filled circle terminals")
	_expect([P.UP, P.CHARM, P.BOTTOM, "qr"].all(func(kind: String) -> bool: return P.shape(kind) == P.QUARK),
		"quarks use one terminal family across generations and color charges")
	_expect(Notation.strand_count(B.CIRCLE, {}) == 1 and Notation.strand_count(P.NU_E, {}) == 1
		and Notation.strand_count(P.CHARM, {"bundles": true}) == 2
		and Notation.strand_count(P.BOTTOM, {"bundles": true}) == 3,
		"the muon notation does not change the electron or flavor exercises")
	for kind: String in [B.TRIANGLE, P.NU_M]:
		var brush := P.DASH if P.neutrino(kind) else B.SOLID
		var board := B.continuation(brush, kind)
		board.merge({"species": [B.CIRCLE, B.TRIANGLE, P.NU_E, P.NU_M], "forces": [], "directed": false})
		var draft := Diagram.new(board)
		_expect(draft.add("lp", "rp", brush) and draft.analysis.valid and draft.stroke_kind(2) == kind,
			"a generic continuation takes the known muon-family type from its endpoints")
		_expect(Notation.strand_count(kind, {}) == 2,
			"the muon family uses two strands before the flavor chapter")
		var replay := Replay.new(draft)
		var track := replay.tracks[0]
		_expect(track.kind == kind and absf(track.at(0.5).y - draft.nodes.lp.at.y) > 2.0,
			"the replay follows a drawn muon strand through a generic continuation")
		var reversed := Diagram.new(board)
		reversed.add("rp", "lp", brush)
		var reverse_track := Replay.new(reversed).tracks[0]
		if kind == B.TRIANGLE:
			for solution in [draft, reversed]:
				var span := Paper._muon_span(solution, 2)
				_expect(Paper._muon_span(solution, 0).is_empty() and Paper._muon_span(solution, 1).is_empty()
					and span.has(draft.nodes.l.at) and span.has(draft.nodes.r.at),
					"the full muon continuation draws once with no caps at its ports")
		for rail in [track, reverse_track]:
			var straight := true
			for point in rail.points.slice(1, -1):
				if not is_equal_approx(point.y, rail.points[1].y):
					straight = false
			_expect(straight, "muon strands keep their spacing through ports in both draw directions")


func _quark_bundle_continuations() -> void:
	for kind: String in [P.CHARM, P.TOP, P.BOTTOM]:
		for bend: float in [0.0, 58.0]:
			var board := B.continuation(kind, kind)
			board.merge({"species": [kind], "forces": [], "directed": false, "bundles": true})
			board.bends = [["lp", "rp", kind, bend]]
			var draft := Diagram.new(board)
			_expect(draft.add("rp", "lp", kind) and draft.analysis.valid,
				"the quark continuation can be drawn in reverse")
			var spacing := 2.6 * (P.generation(kind) - 1)
			var l: Vector2 = draft.nodes.l.at
			var lp: Vector2 = draft.nodes.lp.at
			var rp: Vector2 = draft.nodes.rp.at
			var r: Vector2 = draft.nodes.r.at
			for side: float in [-spacing, spacing]:
				var left := Notation._strand_path(l, lp, 0.0, side, draft.bundle_joins(0))
				var right := Notation._strand_path(rp, r, 0.0, side, draft.bundle_joins(1))
				var middle := Notation._strand_path(rp, lp, -bend, -side, draft.bundle_joins(2))
				_expect(left[-1].is_equal_approx(middle[-1]) and right[0].is_equal_approx(middle[0])
					and is_equal_approx(left[-1].distance_to(lp), spacing)
					and is_equal_approx(right[0].distance_to(rp), spacing),
					"quark strands stay separated and meet through straight and curved continuations")


func _direction_marks() -> void:
	var board: Dictionary = OldFlavor.all()["f-pilot"]
	var pilot := Diagram.new(board)
	pilot.add("top", "toprp", P.STRANGE)
	var kinds: Array = range(pilot.edges.size()).map(func(i: int) -> String: return pilot.stroke_kind(i, true))
	var arrows := Notation.diagram_marks(pilot.nodes, pilot.edges, pilot.centerlines, kinds, board, Paper.INK)
	var fixed: int = pilot.analysis.links.topr[0]
	var added: int = pilot.edges.size() - 1
	_expect(arrows.clips[fixed].size() == 1 and arrows.clips[fixed] == arrows.clips[added],
		"the pilot's editable and fixed strange strands share one arrow between junction and terminal")
	var mark: Dictionary = arrows.marks.filter(func(item: Dictionary) -> bool: return item.outline == arrows.clips[added][0])[0]
	var middle: Vector2 = pilot.nodes.top.at.lerp(pilot.nodes.topr.at, 0.5)
	_expect(mark.center.is_equal_approx(middle) and mark.ink == Notation.EM_INK
		and Notation.stroke_ink(P.STRANGE, board, Paper.INK) == P.COLORS.r,
		"the yellow charge badge stays centered on the red strange-quark line")
	board = Chapters.all().filter(func(level: Dictionary) -> bool: return level.id == "w-z-first")[0]
	var radiation := Diagram.new(board)
	kinds = range(radiation.edges.size()).map(func(i: int) -> String: return radiation.stroke_kind(i))
	arrows = Notation.diagram_marks(radiation.nodes, radiation.edges, radiation.centerlines, kinds, board, Paper.INK)
	for id: String in ["tl", "bl"]:
		var index: int = radiation.analysis.links[id][0]
		_expect(arrows.clips.has(index) and arrows.clips[index].size() == 1,
			"the charged lepton at %s has an arrow in the free-direction Weak puzzle" % id)
	var path := PackedVector2Array([Vector2.ZERO, Vector2(100, 0)])
	var electron := Notation.direction_marks(path, B.CIRCLE, Paper.INK, {"chapter": 0}, 5.0)[0]
	var photon := Notation.direction_marks(path, B.WAVE, Paper.INK, {}, 5.0)[0]
	_expect(electron.plain and electron.ink == Notation.EM_INK,
		"the opening has solid yellow electron badges without arrows")
	_expect(photon.neutral and photon.ink == Color.WHITE and photon.outline.size() == 4,
		"the yellow photon has a white neutral diamond")
	var diagonal := Notation.direction_marks(PackedVector2Array([Vector2.ZERO, Vector2(80, 80)]),
		P.NU_E, Paper.INK, {"directed": true}, 5.0)[0]
	_expect(is_equal_approx(diagonal.angle, PI / 4)
		and diagonal.outline[0] == diagonal.center + Vector2.RIGHT * diagonal.radius,
		"the arrow follows the line while the diamond stays upright")

	board = B.continuation(B.SOLID, B.CIRCLE)
	board.directed = true
	B.node(board, "j", 560, 350, B.JUNCTION)
	B.node(board, "tip", 560, 510, B.TERMINAL, B.WAVE)
	board.fixed.append_array([["lp", "j", B.SOLID], ["j", "rp", B.SOLID], ["j", "tip", B.WAVE]])
	var draft := Diagram.new(board)
	arrows = Notation.diagram_marks(draft.nodes, draft.edges, draft.centerlines,
		[B.CIRCLE, B.CIRCLE, B.SOLID, B.SOLID, B.WAVE], board, Paper.INK)
	var charged: Array = arrows.marks.filter(func(item: Dictionary) -> bool: return item.ink == Notation.EM_INK)
	_expect(charged.size() == 2 and arrows.clips[0] == arrows.clips[2] and arrows.clips[1] == arrows.clips[3],
		"the interaction splits two runs while both completed ports disappear from arrow placement")
	board.fixed[2] = ["j", "lp", B.SOLID]
	draft = Diagram.new(board)
	arrows = Notation.diagram_marks(draft.nodes, draft.edges, draft.centerlines,
		[B.CIRCLE, B.CIRCLE, B.SOLID, B.SOLID, B.WAVE], board, Paper.INK)
	charged = arrows.marks.filter(func(item: Dictionary) -> bool: return item.ink == Notation.EM_INK)
	_expect(charged.size() == 3 and arrows.clips[0] != arrows.clips[2],
		"opposed strokes keep distinct arrows for correcting their direction")

	for kind: String in [P.W, "rg", P.NU_E, P.NU_M, P.Z, B.WAVE]:
		board = B.continuation(kind, kind)
		board.directed = kind in [P.W, "rg"]
		board.fixed = [["l", "lp", kind, 38.0], ["lp", "r", kind]]
		if kind == "rg":
			board.fixed[0] = ["lp", "l", "gr", -38.0]
		elif kind != P.W:
			board.fixed[0] = ["lp", "l", P.DASH if kind == P.NU_E else kind, -38.0]
		draft = Diagram.new(board)
		arrows = Notation.diagram_marks(draft.nodes, draft.edges, draft.centerlines,
			[board.fixed[0][2], kind], board, Paper.INK)
		if kind == P.W:
			_expect(arrows.marks.size() == 1 and arrows.clips[0] == arrows.clips[1]
				and is_equal_approx(absf(arrows.marks[0].angle), PI)
				and arrows.marks[0].ink == Notation.EM_INK,
				"a curved W run has one yellow reverse-pointing arrow badge")
		elif kind == "rg":
			_expect(arrows.gluons.size() == 1 and arrows.marks.is_empty(),
				"a gluon continuation has one span that draws its badges together")
			var run: Dictionary = arrows.gluons.values()[0]
			_expect(run.kind == "gr" and run.path[0] == draft.nodes.r.at and run.path[-1] == draft.nodes.l.at
				and draft.nodes.lp.at in run.path,
				"reversing the stored continuation preserves the stripe colors and the curve")
			var badges := Notation._gluon_marks(path, Notation._lengths(path), "rg", Paper.INK, 5.0)
			_expect(badges.size() == 2 and badges[0].ink == P.COLORS.r and badges[1].ink == P.COLORS.g
				and cos(badges[0].angle) > 0.9 and cos(badges[1].angle) < -0.9,
				"each gluon badge matches its own counterflowing color and direction")
			_expect(is_equal_approx(badges[0].radius, electron.radius)
				and is_equal_approx(badges[1].radius, electron.radius),
				"both gluon badges match the standard badge radius on a full stroke")
			var short := PackedVector2Array([Vector2.ZERO, Vector2(36, 0)])
			badges = Notation._gluon_marks(short, Notation._lengths(short), "rg", Paper.INK, 5.0)
			_expect(badges[0].center.distance_to(badges[1].center) > badges[0].radius + badges[1].radius
				and badges[1].center.x > badges[1].radius and badges[0].center.x + badges[0].radius < short[1].x,
				"short gluon strokes fit both badges without overlap")
		elif P.neutrino(kind):
			_expect(arrows.marks.size() == 1 and not arrows.marks[0].neutral and not arrows.marks[0].plain
				and arrows.marks[0].ink == Paper.INK and arrows.clips[0] == arrows.clips[1],
				"a neutrino continuation has one white arrow badge")
			board.directed = true
			arrows = Notation.diagram_marks(draft.nodes, draft.edges, draft.centerlines,
				[board.fixed[0][2], kind], board, Paper.INK)
			_expect(arrows.marks.size() == 2 and arrows.clips[0] != arrows.clips[1],
				"opposing neutrino strokes keep their arrows until the player corrects them")
		else:
			_expect(arrows.marks.size() == 1 and arrows.marks[0].neutral and arrows.marks[0].ink == Color.WHITE
				and arrows.clips[0] == arrows.clips[1],
				"%s uses one white ring across reversed continuations without directed play" % kind)


func _quark_ink() -> void:
	var ink := Paper.INK
	var strong := {"species": [P.QUARK]}
	var mixed := {"species": [B.CIRCLE, P.QUARK]}
	var color := {"color": true, "species": P.COLORED_QUARKS}
	_expect(Notation.stroke_ink(P.QUARK, mixed, ink) == P.COLORS.r
		and Notation.stroke_ink(P.CHARM, {"bundles": true}, ink) == P.COLORS.r,
		"untagged quark lines and flavor bundles are red")
	_expect(Notation.stroke_ink(B.SOLID, strong, ink) == P.COLORS.r
		and Notation.stroke_ink(B.SOLID, mixed, ink) == ink,
		"a generic solid is only red when the palette makes its family unambiguous")
	_expect(Notation.stroke_ink(B.CIRCLE, mixed, ink) == ink
		and Notation.stroke_ink(P.NU_M, mixed, ink) == ink and Notation.stroke_ink(P.CURL, mixed, ink) == ink,
		"leptons and uncolored gluons keep their neutral ink")
	_expect(Notation.stroke_ink(P.QUARK, color, Paper.MUTED) == Paper.MUTED
		and Notation.stroke_ink(B.SOLID, color, ink) == ink,
		"an unassigned quark on a color puzzle does not look like a red charge")
	for hue: String in P.HUES:
		_expect(Notation.stroke_ink("q" + hue, color, ink) == P.COLORS[hue],
			"the %s color-charge tag overrides the family tint" % hue)


func _same_level_record(expected: Dictionary, actual: Dictionary) -> bool:
	var restored := actual.duplicate(true)
	# Godot 4.3 rounds JSON numbers at a precision far below a board pixel.
	for key: String in ["fixed", "bends"]:
		var source: Array = expected.get(key, [])
		var parsed: Array = restored.get(key, [])
		if source.size() != parsed.size():
			return false
		for i in source.size():
			if source[i].size() == 4 and parsed[i].size() == 4 and absf(parsed[i][3] - source[i][3]) < 1e-9:
				parsed[i][3] = source[i][3]
	return restored == expected


func _draft_recovery() -> void:
	const Store := preload("res://src/game/draft_store.gd")
	var boards := Chapters.all()
	var path := ProjectSettings.globalize_path("user://review-%s.json" % Time.get_ticks_usec())
	var local := boards[0].duplicate(true)
	local.id = "draft-1234567890abcdef"
	var first := boards[0].duplicate(true)
	first.nodes.lp.at.x += 5
	var lineup := [first.id, local.id, boards[13].id]
	var store := Store.new(boards, path)
	_expect(store.apply(Pack.encode([local, first], "", lineup)).is_empty() and store.save().is_empty(),
		"explicit lineup replaces defaults")
	var patch := Pack.encode([OldOpening.all()["o-loop"]])
	var malformed: Dictionary = JSON.parse_string(patch)
	malformed.order = null
	_expect(not store.apply(JSON.stringify(malformed)).is_empty() and store.order == lineup,
		"an invalid order cannot turn a legacy patch into a replacement")
	for attempt in 2:
		_expect(store.apply(patch).is_empty() and store.save().is_empty(), "merge legacy patch")
		store = Store.new(boards, path)
		_expect(store.order.size() == 4 and store.order.slice(0, 2) == lineup.slice(0, 2)
			and store.order.back() == lineup.back() and store.level(first.id) == first
			and store.level(store.order[2]).chapter == 0, "preserve edits, deletions and chapter boundary after reload")
	_expect(store.apply(Pack.encode([local], "", [local.id])).is_empty() and store.save().is_empty()
		and Store.new(boards, path).order == [local.id], "explicit order still replaces a patched lineup")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	store = Store.new(boards, path)
	_expect(not store.warning.is_empty() and store.order.size() == 4, "unreadable primary opens the previous backup")
	_expect(store.apply(Pack.encode([local], "", [local.id])).is_empty() and store.save().is_empty()
		and FileAccess.get_file_as_string(path) == "{" and Store.new(boards, path).order == [local.id],
		"new edits persist separately and take precedence over the older backup")
	_expect(store.save().is_empty(), "backup the working recovery")
	file = FileAccess.open(path + ".recovered", FileAccess.WRITE)
	file.store_string("{")
	file.close()
	var editor := preload("res://src/game/level_editor.gd").new()
	root.add_child(editor)
	editor.save_path = path
	editor.configure(boards)
	editor.open_level(0)
	_expect(editor.order == [local.id] and editor.warning.visible and not editor.warning.text.is_empty(),
		"prefer the newest recovery backup and retain a visible warning after opening a puzzle")
	editor.save_path = path + "/missing/fail.json"
	editor._insert_level(1)
	_expect(not editor.save_error.is_empty() and editor.message.text == editor.save_error,
		"a failed write reaches the editor without a success message")
	editor.free()
	for suffix in ["", ".bak", ".recovered", ".recovered.bak"]:
		DirAccess.remove_absolute(path + suffix)


func _level_editor() -> void:
	var boards := Chapters.all()
	var encoded := Pack.encode(boards)
	var decoded := Pack.decode(encoded, boards)
	_expect(decoded.has("levels"), "all campaign levels encode and decode: " + decoded.get("error", ""))
	if not decoded.has("levels"):
		return
	for board: Dictionary in boards:
		_expect(_same_level_record(board, decoded.levels[board.id]), "round trip preserves " + board.id)
	var older: Dictionary = OldOpening.all()["o-loop"]
	var later: Dictionary = boards.back().duplicate(true)
	var migrated := Pack.decode(Pack.encode([older, later], "", ["o-loop", later.id]), boards)
	var archived: String = "draft-" + older.id.sha256_text().left(16)
	_expect(migrated.has("levels") and migrated.order.has("o-nested")
		and migrated.order.has(archived) and migrated.levels[archived].fixed == older.fixed
		and migrated.levels[later.id] == later, "preserve earlier opening and later-chapter drafts")
	var retired: Dictionary = OldAntimatter.all()["a-pair"]
	var combined := Pack.decode(Pack.encode([retired, older]), boards)
	var restored: String = "draft-" + retired.id.sha256_text().left(16)
	_expect(combined.has("levels") and combined.order.has("a-triangle")
		and combined.order.find(archived) < combined.order.find(restored)
		and combined.levels[restored].fixed == retired.fixed, "preserve both retired chapters as editable drafts")
	var bad := boards[0].duplicate(true)
	bad.fixed.append(["missing", "j", "wave"])
	_expect(Pack.decode(Pack.encode([bad]), boards).has("error"), "reject missing stroke endpoint")
	bad = boards[0].duplicate(true)
	bad.chapter = 5
	_expect(Pack.decode(Pack.encode([bad]), boards).has("error"), "cannot move a level to another chapter")
	_expect(Pack.decode(Pack.encode([boards[0], boards[0]]), boards).has("error"), "reject repeated level IDs")

	var game := Game.instantiate()
	root.add_child(game)
	var photon: int = game.boards.find_custom(func(b): return b.id == "o-photon-stub")
	var photon_tip: Vector2 = boards[photon].nodes.p.at
	var drag_delta := Vector2(40, -14)
	var moved_tip := photon_tip + drag_delta
	game._open(photon)
	_expect(game.draft.add("j", "p", "wave"), "prepare an active campaign draft")
	var player_draft = game.draft
	_click(Paper.EDITOR.get_center(), false)
	_expect(game.editor == null, "the former pencil area is inactive during campaign play")
	var editor_key := InputEventKey.new()
	editor_key.keycode = KEY_F2
	editor_key.pressed = true
	root.push_input(editor_key, true)
	var editor = game.editor
	editor.save_path = "user://test-editor-drafts.json"
	editor.open_level(photon)
	_expect(editor.picker.item_count == boards.size(), "every level is available without unlocking")
	var colored_charm: int = editor.particle_kinds.find("charm:g")
	_expect(colored_charm >= 0 and editor.kinds.item_count == editor.particle_kinds.size()
		and editor.kinds.get_item_text(colored_charm) == "charm:g".capitalize(),
		"the particle dropdown includes the mixed flavor and color kinds")
	var grab := photon_tip - Vector2(5, 0)
	editor._press(grab)
	editor._move(grab + drag_delta)
	editor._release()
	_expect(editor.board.nodes.p.at == moved_tip and game.boards[photon].nodes.p.at == photon_tip,
		"drag preserves the grab offset and only moves the editor's draft")
	var saved := Pack.decode(FileAccess.get_file_as_string(editor.save_path), boards)
	_expect(saved.has("levels") and saved.levels[boards[photon].id].nodes.p.at == moved_tip,
		"edited position is persisted in a separate pack")
	editor.open_level(boards.size() - 1)
	editor.open_level(photon)
	_expect(editor.board.nodes.p.at == moved_tip, "navigate away and back without discarding edits")
	editor._play()
	_expect(game.playtesting and game.draft.nodes.p.at == moved_tip,
		"playtest opens the edited board")
	_expect(game.draft.add("j", "p", "wave"), "playtest uses real game moves")
	game._submit()
	_expect(game.solved and game.replay != null and not game.completed[photon] and not game._can_advance(),
		"solving a playtest neither marks progress nor advances the campaign")
	_click(Paper.EDITOR.get_center(), true)
	_expect(editor.board.nodes.p.at == moved_tip, "return to the same editor draft after playtest")
	editor._undo()
	_expect(editor.board.nodes.p.at == photon_tip, "undo restores the original node position")
	editor.mode = editor.ADD
	editor._press(Vector2(300, 340))
	_expect(editor.board.nodes.has("n1") and editor.mode == editor.SELECT and editor.selected == "n1",
		"place a junction and immediately select it")
	editor._set_mode(editor.CONNECT)
	editor._press(Vector2(560, 241))
	editor._move(Vector2(310, 336))
	_expect(editor.canvas.snap == "n1" and editor.board.fixed == boards[photon].fixed,
		"connection previews a snapped point before committing")
	editor._finish(Vector2(310, 336))
	_expect(editor.board.fixed[-1] == ["j", "n1", "wave"], "drag adds the default-brush stroke from tail to head")
	editor._press(Vector2(560, 241))
	editor._move(Vector2(600, 350))
	editor._finish(Vector2(600, 350))
	_expect(editor.board.fixed.size() == boards[photon].fixed.size() + 1 and editor.canvas.preview_from.is_empty(),
		"releasing in empty space clears the preview without adding a stroke")
	editor._press(Vector2(560, 241))
	editor._finish(Vector2(560, 241))
	editor._press(photon_tip)
	editor._finish(photon_tip)
	_expect(editor.board.fixed[-1] == ["j", "p", "wave"], "tapping a start then end still works")
	editor._undo()
	editor._select("", boards[photon].fixed.size())
	editor._reverse_edge()
	_expect(editor.board.fixed[-1].slice(0, 2) == ["n1", "j"], "reverse a fixed stroke")
	editor._select("n1", -1)
	editor._erase()
	_expect(not editor.board.nodes.has("n1") and editor.board.fixed == boards[photon].fixed,
		"deleting a node also deletes incident strokes")
	editor.open_level(1)
	var reference: String = editor.board.id
	editor._insert_level(0)
	var before: String = editor.board.id
	_expect(editor.order.slice(1, 3) == [before, reference] and editor.board.nodes.is_empty()
		and editor.board.tools == boards[1].tools, "insert a blank level before and inherit the palette")
	editor.open_level(2)
	editor._insert_level(1)
	var after: String = editor.board.id
	_expect(after != before and editor.order.slice(1, 4) == [before, reference, after],
		"insert after with a different stable ID")
	editor._play()
	_expect(game.playtesting and game.draft.board.id == after and not game.draft.analysis.valid,
		"new blank levels can be playtested without marking them solved")
	game._open_editor()
	editor.open_level(2)
	editor._delete_level()
	_expect(reference not in editor.order and editor.board.id == after, "deletion selects the following level")
	var saved_order := Pack.decode(FileAccess.get_file_as_string(editor.save_path), boards)
	_expect(saved_order.has("order") and saved_order.order == editor.order and saved_order.levels.has(before)
		and not saved_order.levels.has(reference), "persist both insertions and deletion")
	editor._undo()
	_expect(editor.order.slice(1, 4) == [before, reference, after] and editor.board.id == reference,
		"undo restores a deleted level at its exact position")
	editor.json.text = Pack.encode(saved_order.levels.values(), "", saved_order.order)
	editor._apply_json()
	_expect(editor.order == saved_order.order, "import full draft lineup with additions and deletions")
	editor.json.text = Pack.encode([boards[1]])
	editor._apply_json()
	_expect(editor.order == saved_order.order and not editor.edits.has(reference),
		"legacy single-level import cannot accidentally undo a deletion")
	editor.json.text = Pack.encode([saved_order.levels[after]], "", [after])
	editor._apply_json()
	editor._delete_level()
	_expect(editor.order == [after] and editor.level_menu.is_item_disabled(2), "keep at least one level in a draft lineup")
	_expect(Pack.decode(Pack.encode([], "", [after]), boards).has("error"), "reject missing custom level records")
	_expect(Pack.decode(Pack.encode([], "", [reference, reference]), boards).has("error"), "reject repeated IDs in order")
	_expect(Pack.decode(Pack.encode([], "", [boards.back().id, reference]), boards).has("error"),
		"reject out-of-order chapters")
	var custom := boards[0].duplicate(true)
	custom.id = after
	game._playtest(0, custom)
	game.draft.add("lp", "rp", B.SOLID)
	game._submit()
	game._finish_replay()
	_click(Paper.RETRY.get_center(), false)
	_expect(not game.solved and game.draft.analysis.valid, "Retry edits a custom puzzle without caption art")
	game._open_editor()
	var loop: Dictionary = boards.filter(func(b): return b.id == "w-loop-links")[0]
	game._playtest(0, loop)
	_drag(_point(game, "b"), _point(game, "d"), false)
	_drag(_point(game, "a"), _point(game, "c"), false)
	_expect(game.crossing_time > 0, "playtest rejects a crossing")
	game._open_editor()
	game._close_editor()
	_expect(game.crossing_time == 0 and game.crossing_path.is_empty(), "playtest flash stays in the playtest")
	_expect(not game.playtesting and game.boards.size() == boards.size() and game.draft == player_draft
		and game.draft.strokes.size() == 1,
		"close editor resumes the exact campaign draft")
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(editor.save_path + suffix))
	game.free()


func _rules_and_undo() -> void:
	var boards := {}
	for board: Dictionary in Chapters.all():
		if board.chapter != 0:
			break
		boards[board.id] = board
		var fresh := Diagram.new(board)
		_expect(not fresh.analysis.valid, "%s starts unsolved" % board.id)
		_expect(fresh.strokes.is_empty(), "%s starts with no editable strokes" % board.id)
		_expect(fresh.nodes.values().all(func(n: Dictionary) -> bool: return n.kind != B.TRIANGLE)
			and fresh.edges.all(func(e: Array) -> bool: return e[2] != B.TRIANGLE),
			"%s contains no muon" % board.id)
		_expect(fresh.board.guide.is_empty() == (board.id not in ["o-solid-continuation", "o-photon-stub"]),
			"the first drag and the first junction have visual guides")
		_expect(fresh.analysis.mismatches.is_empty(), "empty slots aren't mismatches on %s" % board.id)

	boards.merge(OldOpening.all())
	var bridge := Diagram.new(boards["o-bridge"])
	_expect(not bridge.add("upper", "lower", B.SOLID), "unavailable tool cannot place a stroke")
	_expect(not bridge.add("upper", "upperl", B.WAVE), "closed terminal cannot accept another line")
	_expect(bridge.add("lower", "upper", B.WAVE) and bridge.analysis.valid,
		"a bridge works in either drawing direction")
	var moved := bridge.nodes.duplicate(true)
	for id in moved:
		moved[id].at = moved[id].at.rotated(0.71) * 1.8 + Vector2(11, 29)
	var reversed := bridge.edges.duplicate(true)
	for edge in reversed:
		var old: String = edge[0]
		edge[0] = edge[1]
		edge[1] = old
	reversed.reverse()
	_expect(Rules.inspect(moved, reversed).valid, "geometry and direction do not affect validity")
	moved.upperl.kind = B.TRIANGLE
	_expect(not Rules.inspect(moved, reversed).valid, "terminal kind is enforced")
	for id: String in bridge.nodes:
		moved["other_" + id] = bridge.nodes[id]
	var two_components := bridge.edges.duplicate()
	for edge in bridge.edges:
		two_components.append(["other_" + edge[0], "other_" + edge[1], edge[2]])
	moved.upperl.kind = B.CIRCLE
	var disconnected := Rules.inspect(moved, two_components)
	_expect(not disconnected.valid,
		"locally correct subgraphs must still be connected")
	_expect(disconnected.mismatches.is_empty(), "global disconnection doesn't blame a local junction")
	_expect(bridge.undo() and not bridge.analysis.valid, "undo removes editable wave")
	_expect(not bridge.undo() and bridge.edges == boards["o-bridge"].fixed, "undo preserves fixed strokes")

	var sideways := Diagram.new(boards["o-second-dot"])
	_expect(sideways.edges.has(["lt", "left", B.CIRCLE]) and sideways.edges.has(["lb", "left", B.CIRCLE])
		and sideways.can_attach("left"), "the left pair already meets at an open junction")
	_expect(sideways.add("rtp", "", B.SOLID, Vector2(700, 355)), "the player can place the other junction")
	_expect(not sideways.add("rbp", "", B.SOLID), "only one new junction is available")
	_expect(sideways.add("rbp", "@0", B.SOLID) and not sideways.analysis.connected,
		"completed pairs still need a bridge")
	_expect(sideways.add("@0", "left", B.WAVE) and sideways.analysis.valid, "bridge the two circle pairs")
	sideways.undo()
	sideways.undo()
	sideways.undo()
	_expect(not sideways.nodes.has("@0") and sideways.nodes.has("left"), "undo removes only the player's junction")
	_expect(not sideways.undo() and sideways.edges == boards["o-second-dot"].fixed, "undo leaves the fixed pair intact")
	_expect(sideways.redo() and sideways.nodes.has("@0") and sideways.redo() and sideways.redo()
		and sideways.analysis.valid, "redo restores a placed junction and its subsequent edges")
	_expect(sideways.undo() and sideways.remove(0) and not sideways.can_redo(),
		"a successful edit after undo discards the redo branch")

	var mixed := B.bridge(B.CIRCLE, B.CIRCLE)
	mixed.nodes.upperr.kind = B.TRIANGLE
	mixed.fixed[1][2] = B.TRIANGLE
	var mixed_draft := Diagram.new(mixed)
	_expect(mixed_draft.add("upper", "lower", B.WAVE) and not mixed_draft.analysis.valid,
		"a junction cannot convert one solid family into another")
	_expect(mixed_draft.analysis.mismatches == ["upper"], "mark only the mixed-family junction")

	var loop := Diagram.new(boards["o-loop"])
	_expect(loop.add("a", "c", B.SOLID) and not loop.add("b", "d", B.SOLID)
		and loop.strokes.size() == 1, "a crossed loop stroke cannot attach")
	loop.undo()
	for edge in [["a", "b"], ["b", "c"], ["c", "d"], ["d", "a"]]:
		_expect(loop.add(edge[0], edge[1], B.SOLID), "the perimeter stroke attaches")
	_expect(loop.analysis.valid, "the noncrossing loop is valid")
	_expect(loop.analysis.mismatches.is_empty(), "unlabeled internal solids don't need a family")
	var bogus := loop.edges + [["a", "missing", B.WAVE]]
	_expect(not Rules.inspect(loop.nodes, bogus).valid, "missing endpoints cannot pass validation")

	var spare := Diagram.new(boards["o-loop-rail"])
	_expect(spare.add("a", "b", B.WAVE) and spare.analysis.mismatches == ["b"],
		"mark the junction with extra waves, but leave still-completable junctions alone")
	_expect(spare.undo() and spare.analysis.mismatches.is_empty(), "undo clears the mismatch")

	var bad_port := Diagram.new(boards["o-second-dot"])
	_expect(bad_port.add("rbp", "", B.WAVE, Vector2(420, 295)), "allow an invalid draft stroke")
	_expect(not bad_port.analysis.valid, "a wavy stroke cannot continue a solid port")
	bad_port.undo()
	bad_port.add("rbp", "", B.SOLID, Vector2(420, 295))
	_expect(not bad_port.add("@0", "rbp", B.SOLID), "reject a reversed duplicate stroke")


func _playthrough() -> void:
	var game := Game.instantiate()
	# Music is exercised in _campaign_session. Keep the input playthrough silent.
	game.get_node("Music").autoplay = false
	root.add_child(game)
	await process_frame

	var solutions := Moves.solutions()
	var opening_count: int = game.chapter_starts[1]
	for i in opening_count:
		if game.boards[i].get("optional", false):
			_expect(game.level > i and game._unlocked(i), "the opening skips rehearsal without locking it")
			_select_level(game, i, true)
		_expect(game.level == i, "playthrough reaches board %d in order" % (i + 1))
		var moves: Array = solutions[game.draft.board.id]
		var touch := i % 2 == 1
		if i == 0:
			_click(Paper.CHECK.get_center(), touch)
			_expect(not game.solved and game.replay != null and game.replay.impacts.has("lp"),
				"Check replays the fixed ink even before the first stroke")
			_drag(_point(game, "lp"), Vector2(320, 329), touch)
			_expect(game.draft.strokes.is_empty(), "missing a snap target leaves the fixed board intact")
		if game.draft.board.id == "o-corner":
			_expect(game.brush == B.WAVE, "the board initially selects the photon")
			_drag(_point(game, "j"), _point(game, "b"), touch)
			_expect(game.session.flash == 0.0 and "j" in game.draft.analysis.mismatches,
				"wrong join settles in the draft without pulsing before Check")
			_click(Paper.CHECK.get_center(), touch)
			_expect(game.session.flash > 0 and not game.solved and game.draft.strokes.size() == 1,
				"Check triggers rejection feedback without erasing the stroke")
			_click(Paper.RESET.get_center(), touch)
			_expect(game.session.flash == 0.0 and game.draft.terminal_kind("b").is_empty(),
				"Reset dismisses feedback and restores the neutral terminal")
		if game.draft.board.id == "o-diamond":
			_draw_moves(game, moves.slice(0, -1), touch)
			_click(Paper.CHECK.get_center(), touch)
			var open_ends: Array = ["b", "d"]
			_expect(not game.solved and game.session.unfinished == open_ends,
				"checking an open loop points to the two incomplete rings")
			await create_timer(1.0).timeout
			_expect(game.session.flash == 0.0 and game.session.unfinished == open_ends,
				"unfinished rings stay highlighted after the rejection pulse fades")
			_click(Paper.RESET.get_center(), touch)
			_expect(game.session.unfinished.is_empty() and game.draft.strokes.is_empty(),
				"Reset clears the persistent hint and all strokes")
		_draw_moves(game, moves, touch, Vector2(9, 7))
		_expect(game.draft.strokes.size() == moves.size(), "all strokes snap on board %d" % (i + 1))
		if i == 0:
			_click(Paper.RESET.get_center(), touch)
			_expect(game.draft.strokes.is_empty(), "toolbar Reset restores the starting board")
			_drag(_point(game, "lp"), _point(game, "rp"), touch)
			var saved: Array = game.draft.strokes.duplicate(true)
			_drag(_point(game, "l"), Vector2(320, 320), touch)
			_expect(game.draft.strokes == saved, "a failed gesture preserves prior work")
		_click(Paper.CHECK.get_center(), touch)
		_expect(game.solved and game.completed[i], "board %d accepts the submitted diagram" % (i + 1))
		if i == 0:
			game._process(game._caption_start())
			_click(Paper.RETRY.get_center(), touch)
			_expect(game.solved and game.replay != null, "retry is inactive while a replay is running")
			_click(Paper.CHECK.get_center(), touch)
			_expect(game.level == 0 and game.replay == null and game._can_advance(),
				"tapping during playback ends the replay on the current board")
		elif i == 1:
			await create_timer(game._play_time() + 0.08).timeout
			_expect(game.level == i and game._can_advance(), "the actual replay timer leaves the board ready for review")
		else:
			game._process(game._play_time() + 0.08)
		_click(Paper.CHECK.get_center(), touch)
		_continue_interlude(game, touch)

	_later_playthrough(game, solutions)
	_select_level(game, game.boards.find_custom(func(b): return b.id == "w-radiation-network"), true)
	_expect(game.draft.board.id == "w-radiation-network", "the Weak radiation board has its own level number")
	_select_level(game, opening_count - 1, false)
	_expect(game.draft.board.id == "o-nested", "the last opening board has its own level number")
	_select_level(game, 0, true)
	_expect(game.level == 0 and game.solved and game.draft.analysis.valid and game.draft.strokes.size() == 1,
		"completed boards retain the solution when reopened through the puzzle book")
	var accepted: Diagram = game.draft
	_click(Paper.RETRY.get_center(), true)
	_expect(not game.solved and game.figure == null and game.draft.strokes == accepted.strokes
		and game.draft.analysis.valid and game.completed[0], "retry makes the completed drawing editable")
	_click(Paper.UNDO.get_center(), false)
	_expect(game.draft.strokes.is_empty() and accepted.strokes.size() == 1 and game.book_solutions[0] == accepted,
		"editing the retry leaves the last accepted solution in the book")
	_click(Paper.REDO.get_center(), false)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.solved and game.replay != null, "the restored drawing can be checked again")
	_click(Paper.CHECK.get_center(), true)
	_click(Paper.RESET.get_center(), true)
	_expect(game.solved, "the hidden trash button has no hit target while the caption is visible")
	var reset_key := InputEventKey.new()
	reset_key.keycode = KEY_R
	reset_key.pressed = true
	root.push_input(reset_key, true)
	_expect(not game.solved and game.draft.strokes.is_empty() and game._unlocked(1),
		"Reset removes the solution while preserving the next board's unlock")
	_select_level(game, 1, true)
	_select_level(game, 0, true)
	_expect(not game.solved and game.draft.strokes.is_empty(), "a cleared drawing stays reset after revisiting")
	_button(_point(game, "lp"), true, true)
	var cancel := InputEventScreenTouch.new()
	cancel.index = 2
	cancel.canceled = true
	root.push_input(cancel, true)
	_button(_point(game, "rp"), false, true)
	_expect(game.source.is_empty() and game.draft.strokes.is_empty(), "canceled touch cannot settle a stroke")
	game.queue_free()


func _later_rules() -> void:
	var boards := Chapters.all()
	_expect(boards.size() == 103, "the campaign has 103 boards")
	var by_id := {}
	for board in boards:
		by_id[board.id] = board
	_expect(by_id.size() == boards.size(), "campaign IDs are unique")
	var order: Array = by_id.keys()
	_expect(order.slice(52, 56) == ["s-quark-loops", "s-color-tree", "s-photon-ring", "c-split"]
		and order.slice(60, 64) == ["c-weave", "c-switchyard", "c-coupled-rings", "f-lepton-pair"],
		"both challenge pairs finish their chapters")
	_expect(order.slice(22, 37) == ["w-first-w", "w-exchange", "w-outgoing-neutrino", "w-four-ends",
		"w-diagonal-neutrino", "w-two-paths", "w-photon-neutrinos", "w-double-exchange", "w-charged-after-w",
		"w-radiation-network", "w-gauge-rails", "w-annihilation", "w-diamond", "w-loop-links", "w-nested"]
		and boards.slice(22, 37).all(func(board: Dictionary) -> bool:
			return P.Z not in board.tools and P.Z not in board.forces and not board.get("optional", false)),
		"all fifteen charged-current sketches precede the Z in sketch order")
	_expect(order.slice(37, 45) == ["w-z-first", "w-z-gauge-rails", "w-z-neutrino-rails", "w-photon-vertex",
		"w-z-gauge-loop", "w-z-neutrino-loop", "w-radiation-choice", "w-z-finale"],
		"the sketches run in order and the retained Z puzzle sits just before the finale")
	var retired := OldWeak.neighbors()
	var migrated := Pack.decode(Pack.encode([retired]), boards)
	var draft_id := "draft-" + "w-p2".sha256_text().left(16)
	_expect(migrated.has("order") and migrated.order.has(draft_id) and migrated.levels[draft_id].fixed == retired.fixed,
		"an earlier Z puzzle edited by the player imports as a custom draft")
	retired = OldWeak.dashed()
	migrated = Pack.decode(Pack.encode([retired]), boards)
	draft_id = "draft-" + retired.id.sha256_text().left(16)
	_expect(migrated.has("order") and migrated.order.has(draft_id) and migrated.levels[draft_id].fixed == retired.fixed,
		"a replaced pre-Z puzzle edited by the player imports as a custom draft")
	var vertex: Dictionary = by_id["w-photon-vertex"]
	_expect(vertex.tools == [B.WAVE, P.W, P.Z] and vertex.fixed == [["j", "p", B.WAVE]],
		"the photon vertex starts with one fixed photon and the three brushes in the sketch")
	for left in [false, true]:
		for right in [false, true]:
			var attempt := Diagram.new(vertex)
			_expect(attempt.add("l", "j", P.W, Vector2.ZERO, left) and attempt.add("j", "r", P.W, Vector2.ZERO, right)
				and attempt.analysis.valid == (left == right), "only opposite W legs balance the photon vertex")
	for left: String in vertex.tools:
		for right: String in vertex.tools:
			var attempt := Diagram.new(vertex)
			_expect(attempt.add("l", "j", left) and attempt.add("j", "r", right)
				and attempt.analysis.valid == (left == P.W and right == P.W),
				"only two W legs complete the fixed photon vertex")
	for spec: Array in [["w-z-first", "a", "r"], ["w-z-gauge-rails", "tr", "br"],
			["w-z-neutrino-rails", "top", "bottom"]]:
		var exchange: Dictionary = by_id[spec[0]]
		for kind: String in exchange.tools:
			for ends: Array in [[spec[1], spec[2]], [spec[2], spec[1]]]:
				var attempt := Diagram.new(exchange)
				_expect(attempt.add(ends[0], ends[1], kind) and attempt.analysis.valid == (kind == P.Z),
					"only the Z completes %s in either direction" % spec[0])
	var fixtures := Moves.solutions()
	_expect(fixtures.size() == boards.size() and by_id.keys().all(func(id: String): return fixtures.has(id)),
		"every shipped ID has an input fixture")
	for i in range(Chapters.starts(boards)[1], boards.size()):
		_expect(not Diagram.new(boards[i]).analysis.valid, "later board %d starts unsolved" % (i + 1))

	by_id.merge(OldAntimatter.all())
	var repair := Diagram.new(by_id["a-repair"])
	_expect(repair.add("b", "brp", B.SOLID) and not repair.analysis.valid,
		"the same endpoints fail with reversed fermion flow")

	var flip := Diagram.new(by_id["a-flip"])
	_expect(not flip.can_place() and flip.nodes.p.kind == B.WAVE,
		"the external photon is a printed terminal, not an empty junction cue")
	flip.add("tlp", "a", B.SOLID)
	_expect(flip.add("blp", "a", B.SOLID) and flip.analysis.mismatches.has("a"),
		"wrong flow settles, so it can receive the ordinary Check feedback")
	flip.undo()
	_expect(flip.add("blp", "b", B.SOLID) and not flip.analysis.connected,
		"the two finished rails are still separate pieces")
	_expect(flip.add("a", "b", B.WAVE) and not flip.analysis.connected and flip.analysis.components.size() == 2,
		"the old rail exchange still leaves the visible photon out")
	_expect(flip.add("c", "pp", B.WAVE) and flip.analysis.valid, "straight routing with photon emission is accepted")
	flip = Diagram.new(by_id["a-flip"])
	_expect(flip.add("tlp", "b", B.SOLID) and not flip.add("blp", "a", B.SOLID),
		"a crossed routing is blocked when placing its second stroke")

	var shift := Diagram.new(by_id["a-crossed"])
	_expect(shift.board.fixed.has(["a", "b", B.CIRCLE]) and not shift.analysis.connected,
		"the crossed board starts with its bridge in place and leaves the upper photon separate")
	_expect(shift.add("a", "trp", B.WAVE) and shift.analysis.valid,
		"one photon completes the crossed diagram without moving any endpoint")
	_expect(shift.undo() and not shift.analysis.connected and shift.edges == shift.board.fixed,
		"undo restores the fixed starting diagram")

	var production := Diagram.new(by_id["a-electron-pair"])
	_expect(production.nodes.tr.kind == B.CIRCLE and production.nodes.br.kind == B.CIRCLE,
		"the pair-production endpoints are electron and positron")
	_expect(production.board.fixed.has(["tl", "a", B.WAVE])
		and production.add("blp", "b", B.WAVE) and not production.analysis.valid,
		"the lower photon no longer solves pair production on its own")
	_expect(production.add("brp", "b", B.SOLID) and production.analysis.valid,
		"completing the reversed-flow matter leg solves pair production")
	_expect(by_id["w-nested"].fixed.size() == 1 and by_id["w-nested"].fixed[0][2] == P.W,
		"the last pre-Z puzzle leaves only an outer W arc printed on the board")

	var pilot_board: Dictionary = OldFlavor.all()["f-pilot"]
	var pilot := Diagram.new(pilot_board)
	_expect(pilot.add("top", "toprp", P.BOTTOM) and not pilot.analysis.valid,
		"the pilot checks outgoing flavor as well as charge category")
	var mixed_generation := pilot_board.duplicate(true)
	mixed_generation.nodes.topr.kind = P.BOTTOM
	for edge: Array in mixed_generation.fixed:
		if edge[1] == "topr":
			edge[2] = P.BOTTOM
	pilot = Diagram.new(mixed_generation)
	_expect(pilot.add("top", "toprp", P.BOTTOM) and pilot.analysis.valid,
		"the pilot's authored target does not impose a universal same-generation W rule")

	mixed_generation.w_charge = true
	mixed_generation.species.append(P.NU_E)
	mixed_generation.nodes.bottomr.kind = P.NU_E
	for edge: Array in mixed_generation.fixed:
		if edge[1] == "bottomr":
			edge[2] = P.NU_E
	pilot = Diagram.new(mixed_generation)
	_expect(pilot.add("top", "toprp", P.BOTTOM) and pilot.analysis.valid,
		"one W can exchange charge between cross-generation quark and lepton transitions")
	for i in mixed_generation.fixed.size():
		var edge: Array = mixed_generation.fixed[i]
		if edge[2] == P.W:
			mixed_generation.fixed[i] = [edge[1], edge[0], P.W]
	pilot = Diagram.new(mixed_generation)
	_expect(pilot.add("top", "toprp", P.BOTTOM) and not pilot.analysis.valid,
		"cross-generation transitions still require the correct W direction")


func _strong_color_sketches() -> void:
	var campaign := Chapters.all()
	var fixtures := Moves.solutions()
	var game := Game.instantiate()
	root.add_child(game)
	for board: Dictionary in campaign:
		if board.chapter not in [3, 4]:
			continue
		var moves: Array = fixtures[board.id]
		var missing_legs := 0
		game._start(board)
		for id: String in board.nodes:
			var node: Dictionary = board.nodes[id]
			missing_legs += node.get("capacity", Rules.MAX_DEGREE[node.role]) - game.draft.analysis.links[id].size()
		_expect(board.free_junctions == 0 and 2 * moves.size() == missing_legs,
			"%s solution fills every required leg" % board.id)
		for touch: bool in [false, true]:
			game._start(board)
			_draw_moves(game, moves, touch)
			_expect(game.draft.strokes.size() == moves.size() and game.draft.analysis.valid,
				"%s accepts the sketch through %s input" % [board.id, "touch" if touch else "mouse"])
			if not touch:
				_strong_color_curves(game.draft)
			if game.draft.analysis.valid:
				game.draft.remove(moves.size() - 1)
				_expect(not game.draft.analysis.valid, "%s still needs its last connection" % board.id)
	game.free()

	var boards := {}
	for board: Dictionary in campaign:
		boards[board.id] = board
	var transfer := Diagram.new(boards["s-color-transfer"])
	_expect(transfer.add("b", "a", "rb") and not transfer.analysis.valid,
		"the right color pair with reversed flow fails at the quark junctions")
	var four := Diagram.new(boards["c-four-gluons"])
	_expect(four.add("a", "tl", "rb") and four.add("a", "br", "gb") and four.analysis.mismatches == ["a"],
		"a full four-gluon junction rejects unbalanced colors even when all terminals match")
	_expect(four.remove(1) and four.add("br", "a", "rb") and four.analysis.valid,
		"unlabeled ends accept a different conjugate pair from the sketch")
	var arcs := Diagram.new(boards["c-double-arc"])
	_expect(arcs.analysis.links.a.size() == 2 and arcs.centerlines[0][5].y < arcs.centerlines[1][5].y,
		"the two fixed gluon propagators follow distinct arcs")
	var paired := Pack.decode(Pack.encode([OldStrongColor.flexible_fork(), OldStrongColor.color_tag()]), campaign)
	_expect(paired.get("levels", {}).size() == 2 and paired.get("order", []).has("c-diamond"),
		"retired Strong and Color edits survive as custom drafts beside the sketch campaign")


func _strong_color_curves(draft) -> void:
	var circles := {}
	match draft.board.id:
		"s-quark-loops":
			circles = {"a": [Vector2(300, 223), 96.0], "b": [Vector2(820, 223), 96.0],
				"c": [Vector2(560, 440), 94.0]}
			_expect(draft.board.fixed == [["l", "al", "br"], ["low", "cb", "gb"], ["br", "r", "gr"]],
				"all three external gluons start as straight strokes into their loop junctions")
			var bend := StrokePath.authored(draft.board, "al", "at", "qb")
			_expect(not is_zero_approx(bend) and is_equal_approx(bend, -StrokePath.authored(
				draft.board, "at", "al", "qg")), "loop curvature follows the junction pair across colors and directions")
		"s-photon-ring":
			circles = {"": [Vector2(560, 350), 192.0]}
		"c-double-arc":
			circles = {"": [Vector2(560, 350), 180.0]}
		"c-diamond":
			circles = {"": [Vector2(560, 350), 96.0]}
		"c-coupled-rings":
			circles = {"l": [Vector2(346, 428), 130.0], "r": [Vector2(774, 272), 130.0]}
		_:
			return
	var curved_edges := 0
	for i in draft.edges.size():
		var edge: Array = draft.edges[i]
		if is_zero_approx(StrokePath.bend(edge)):
			continue
		if draft.board.id == "c-coupled-rings" and edge[0].left(1) != edge[1].left(1):
			continue
		curved_edges += 1
		var circle: Array = circles.get(edge[0].left(1), circles.get(""))
		var center: Vector2 = circle[0]
		var path: PackedVector2Array = draft.centerlines[i]
		_expect(path.size() > 2 and Array(path).all(func(point: Vector2) -> bool:
			return absf(point.distance_to(center) - circle[1]) < 0.01),
			"%s %s–%s stays on the shared circle" % [draft.board.id, edge[0], edge[1]])
	_expect(curved_edges == {"s-quark-loops": 11, "s-photon-ring": 6, "c-double-arc": 2,
		"c-diamond": 4, "c-coupled-rings": 8}[draft.board.id], "%s draws all loop arcs" % draft.board.id)


func _flavor_sketches() -> void:
	var campaign := Chapters.all()
	var moves_by_id := Moves.solutions()
	var game := Game.instantiate()
	root.add_child(game)
	for board: Dictionary in campaign:
		if board.chapter != 5:
			continue
		var moves: Array = moves_by_id[board.id]
		for touch: bool in [false, true]:
			game._start(board)
			_draw_moves(game, moves, touch)
			_expect(game.draft.strokes.size() == moves.size() and game.draft.analysis.valid,
				"%s clears through %s input" % [board.id, "touch" if touch else "mouse"])
			if board.id == "f-penguin":
				_check_penguin(game.draft, "emit")
				game._start(board)
				_draw_moves(game, [["left", "right", "top:r"], ["emit", "left", P.W], ["right", "emit"]], touch)
				_check_penguin(game.draft, "right")
	game.free()

	var old: Dictionary = OldFlavor.all()["f-pilot"]
	var migrated := Pack.decode(Pack.encode([old]), campaign)
	var draft_id := "draft-" + "f-pilot".sha256_text().left(16)
	_expect(migrated.has("levels") and migrated.levels.has(draft_id) and migrated.levels[draft_id].fixed == old.fixed,
		"old flavor edits survive as custom drafts")
	var packed := Pack.decode(Pack.encode(campaign), campaign)
	_expect(packed.has("levels") and packed.levels["f-maze"].tools.has(P.TAU)
		and packed.levels["f-maze"].tools.has(P.NU_T), "the maze and both tau brushes round-trip")
	_expect(Notation.strand_count(P.TAU, {}) == 3 and Notation.strand_count(P.NU_T, {}) == 3,
		"tau and tau neutrino both use three strands")


func _check_penguin(draft: Diagram, top_end: String) -> void:
	_expect(draft.analysis.valid, "the photon can attach to either charged particle in the penguin loop")
	var mark: Dictionary = FigureNote.new(draft.board.id).callouts.filter(
		func(m): return m.get("kind") == "top:r").front()
	var target := FigureNote.Callout.target(draft, mark)
	_expect(target.is_equal_approx(draft.nodes.left.at.lerp(draft.nodes[top_end].at, mark.fraction)),
		"the top label follows the player's choice of emission site")
	var tracks := Replay.new(draft).tracks
	var photon: Replay.Track = tracks.filter(func(t): return t.kind == B.WAVE).front()
	_expect(photon.from == "emit" and photon.to == "photon" and tracks.all(func(t: Replay.Track):
		return (t.mode == Replay.TRAVEL and (t.to != "emit" or t.end == photon.begin)
			and (t.from != "emit" or t.begin == photon.begin))),
		"the photon departs when the radiating quark or W reaches its vertex")


func _mixed_interactions() -> void:
	var campaign := Chapters.all()
	var moves_by_id := Moves.solutions()
	var game := Game.instantiate()
	root.add_child(game)
	for board: Dictionary in campaign:
		if board.chapter not in [6, 7, 8]:
			continue
		var moves: Array = moves_by_id[board.id]
		for touch: bool in [false, true]:
			game._start(board)
			_draw_moves(game, moves, touch)
			_expect(game.draft.strokes.size() == moves.size() and game.draft.analysis.valid,
				"%s clears through %s input" % [board.id, "touch" if touch else "mouse"])
			if board.id == "m-all-currents":
				_expect(game.draft.edges.all(func(edge: Array) -> bool:
					return is_zero_approx(StrokePath.bend(edge))),
					"All Currents can be solved using only straight connections")
			if game.draft.analysis.valid:
				game.draft.remove(moves.size() - 1)
				_expect(not game.draft.analysis.valid, "%s still needs its final connection" % board.id)
	game.free()

	var rules := {"species": ["up:r", "up:g", "down:r", "down:g"], "forces": [P.W, P.Z],
		"color": true, "directed": true, "w_charge": true}
	var signatures := P.signatures(rules)
	_expect(["up:r<", "down:r>", "w>"] in signatures and ["up:r<", "down:g>", "w>"] not in signatures,
		"the W changes quark type while preserving its color")
	_expect(["up:r<", "up:g>", "rg"] in signatures and ["up:r<", "down:g>", "rg"] not in signatures,
		"the gluon changes color while preserving exact quark flavor")
	_expect(["up:r<", "up:r>", P.Z] in signatures and ["up:r<", "up:g>", P.Z] not in signatures
		and ["up:r<", "down:r>", P.Z] not in signatures, "the Z preserves quark flavor and color")
	_expect(Notation.dotted("charm:g", {}) and Notation.strand_count("charm:g", {"bundles": true}) == 2
		and Notation.stroke_ink("charm:g", rules, Paper.INK) == P.COLORS.g,
		"quark flavor and color are legible together")
	var last: Dictionary = campaign.filter(func(b): return b.id == "m-all-currents").front()
	var round_trip := Pack.decode(Pack.encode([last]), campaign)
	_expect(round_trip.has("levels") and round_trip.levels[last.id] == last,
		"flavored colors and the seventh chapter round-trip through the editor")
	var box_board: Dictionary = campaign.filter(func(b): return b.id == "m-neutral-box").front()
	var box := Diagram.new(box_board)
	for move: Array in moves_by_id[box_board.id]:
		box.add(move[0], move[1], move[2] if move[2] != B.WAVE else P.Z)
	_expect(box.analysis.valid, "a second Z is a legal alternative on the charged side of the neutral box")


func _wrong_hadron(board: Dictionary, edits: Dictionary, fault: int) -> void:
	var draft := Diagram.new(board)
	var moves: Array = Moves.solutions()[board.id]
	for i in moves.size():
		var move: Array = edits.get(i, moves[i])
		if move[1] is Vector2:
			draft.add(move[0], "", move[2], move[1])
		else:
			draft.add(move[0], move[1], move[2])
	var state := draft.analysis
	_expect(state.connected and state.mismatches.is_empty() and state.incomplete.is_empty()
		and not state.domains.is_empty() and not state.valid
		and state.bundles.any(func(group): return group.fault == fault),
		"%s rejects locally consistent strokes for bound-state fault %s" % [board.id, fault])


func _hadrons() -> void:
	const Store := preload("res://src/game/draft_store.gd")
	var boards := Chapters.all()
	var chapter := boards.filter(func(b): return b.chapter == 7)
	_expect(chapter.size() == 10 and chapter.all(func(b): return b.has("hadrons")),
		"ten meson and baryon puzzles follow Mixed Interactions")
	const Fault := Diagram.ChapterRules.Hadrons.Fault
	_wrong_hadron(chapter[0], {0: ["d", "D", "down:r"]}, Fault.FLOW)
	_wrong_hadron(chapter[0], {0: ["D", "d", "down:g"]}, Fault.COLOR)
	_wrong_hadron(chapter[1], {0: ["d", "a", "up:b"], 1: ["a", "D", "up:g"]}, Fault.CHARGE)
	_wrong_hadron(chapter[2], {2: ["v", "V", "up:r"]}, Fault.COLOR)
	_wrong_hadron(chapter[2], {2: ["v", "V", "down:b"]}, Fault.CHARGE)
	_wrong_hadron(chapter[3], {4: ["u", "U", "down:g"]}, Fault.CHARGE)
	_wrong_hadron(chapter[6], {3: ["ad", "g", "up:r"], 4: ["g", "d", "up:g"]}, Fault.CHARGE)
	_wrong_hadron(chapter[7], {3: ["d", "l", "up:g"], 4: ["l", "r", "up:r"], 5: ["r", "D", "up:r"]}, Fault.CHARGE)
	_wrong_hadron(chapter[8], {4: ["u", "f", "down:r"], 5: ["f", "V", "down:b"]}, Fault.CHARGE)
	_wrong_hadron(chapter[9], {5: ["u", "f", "down:g"], 6: ["f", "g", "down:b"],
		7: ["g", "j", "down:r"], 8: ["j", "U", "down:b"]}, Fault.CHARGE)

	var meson: Dictionary = chapter[0].duplicate(true)
	meson.hadrons[0].charge = 0.5
	_expect(Pack.decode(Pack.encode([meson]), boards).has("error"), "fractional targets are invalid")
	meson.hadrons[0].charge = 1
	meson.hadrons[0].legs[1] = "D"
	_expect(Pack.decode(Pack.encode([meson]), boards).has("error"), "a leg cannot belong to two hadrons")
	meson.hadrons = [["u", "d"], ["U", "D"]]
	var migrated := Pack.decode(Pack.encode([meson]), boards)
	_expect(migrated.has("levels") and migrated.levels[meson.id].hadrons[0].incoming,
		"drafts with the old bracket format still load")
	var store := Store.new(boards, "")
	store.insert(boards.size() - 1, 1, boards.back())
	_expect(not store.level(store.order.back()).has("hadrons"), "a blank insert drops references to old valence legs")

	var beta: Dictionary = chapter[3].duplicate(true)
	for position in [Vector2(400, 388), Vector2(637, 395)]:
		var decay := Diagram.new(beta)
		decay.add("l", "", "down:r", position)
		decay.add("@0", "D", "up:r")
		decay.add("b", "@0", P.W)
		decay.add("q", "b", P.NU_E)
		decay.add("u", "U", "up:g")
		_expect(decay.analysis.valid and decay.analysis.links.u.size() == 1,
			"beta decay allows freely placed vertices and genuine spectators")
		_expect(Rules.components(decay.analysis.links, decay.edges).size() == 3,
			"unrelated disconnected rails remain invalid")

	# These alternatives move whole vertices. Acceptance must stay independent of the reference routes.
	var pion := Diagram.new(chapter[4])
	pion.add("a", "u", "up:b")
	pion.add("d", "a", "down:b")
	pion.add("b", "a", P.W)
	pion.add("b", "c", B.TRIANGLE)
	pion.add("p", "b", P.NU_M)
	pion.add("c", "ph", B.WAVE)
	_expect(pion.analysis.valid, "the muon can radiate instead of the W")
	_expect(Replay.new(pion).tracks.any(func(t): return t.kind == B.WAVE and t.to == "light"),
		"the emitted photon leaves the diagram even when its path bends back")
	var kaon := Diagram.new(chapter[5])
	for edge in [["DB", "t", "down:g"], ["b", "t", "rg"], ["a", "b", "up:r"], ["b", "u", "up:g"],
			["c", "a", P.W], ["au", "c", "up:r"]]:
		kaon.add(edge[0], edge[1], edge[2])
	_expect(kaon.analysis.valid, "kaon decay can precede the gluon exchange")
	var proton := Diagram.new(chapter[7])
	for edge in [["a", "b", "up:r"], ["b", "c", "up:r"], ["c", "f", "up:r"], ["d", "l", "down:g"],
			["l", "r", "down:g"], ["r", "D", "down:r"], ["a", "l", B.WAVE], ["f", "r", "rg"],
			["x", "b", B.WAVE], ["c", "y", B.WAVE]]:
		proton.add(edge[0], edge[1], edge[2])
	_expect(proton.analysis.valid, "the proton color exchange can follow both external photons")


func _higgs() -> void:
	var rules := {"species": [B.CIRCLE, B.TRIANGLE, P.NU_E, "top:r", "top:g"],
		"forces": [P.HIGGS, P.W, P.Z, B.WAVE, P.CURL], "directed": true, "w_charge": true}
	var vertices := P.signatures(rules)
	var h := P.HIGGS
	for pair in [["circle<", "circle>"], ["top:r<", "top:r>"], ["w<", "w>"], [P.Z, P.Z], [h, h]]:
		_expect(pair + [h] in vertices, "allowed Higgs coupling %s" % [pair])
	for pair in [["circle<", "triangle>"], ["top:r<", "top:g>"], ["nu_e<", "nu_e>"],
			["w>", "w>"], ["w<", P.Z], [B.WAVE, B.WAVE], [P.CURL, P.CURL]]:
		_expect(pair + [h] not in vertices, "no direct Higgs coupling %s" % [pair])
	for pair in [["w<", "w>"], [P.Z, P.Z], [h, h]]:
		_expect(pair + [h, h] in vertices, "four-leg Higgs vertex %s" % [pair])
	# These puzzles end with a charged loop. Any available charged species can circulate.
	var solutions := Moves.solutions()
	for board: Dictionary in Chapters.all():
		if board.id not in ["higgs-light", "higgs-cascade"]:
			continue
		var moves: Array = solutions[board.id]
		for kind in board.tools.filter(P.electrically_charged):
			for reverse in [false, true]:
				var draft := Diagram.new(board)
				for move: Array in moves.slice(0, -3):
					draft.add(move[0], move[1], move[2])
				for edge: Array in moves.slice(-3):
					draft.add(edge[int(reverse)], edge[int(not reverse)], kind)
				_expect(draft.analysis.valid, "%s accepts either orientation of a %s loop" % [board.id, kind])


func _practice_levels() -> void:
	var boards := {}
	for board: Dictionary in Chapters.all():
		boards[board.id] = board
	boards.merge(OldOpening.all())
	boards.merge(OldAntimatter.all())
	boards.merge(OldWeakPractice.all())
	boards["w-p2"] = OldWeak.neighbors()
	var alternates := Moves.practice_alternatives()
	for id: String in alternates:
		for moves: Array in alternates[id]:
			var draft := Diagram.new(boards[id])
			var brush: String = draft.board.brush
			for move: Array in moves:
				if move.size() == 3:
					brush = move[2]
				_expect(draft.add(move[0], "" if move[1] is Vector2 else move[1], brush,
					move[1] if move[1] is Vector2 else Vector2.ZERO), "alternate gesture on " + id)
			_expect(draft.analysis.valid and Replay.new(draft).duration > 0.0, id + " accepts the alternate solution")
	var middle := Diagram.new(boards["o-p2"])
	_expect(middle.add("t0", "m0", B.WAVE) and not middle.analysis.connected, "one wave leaves the third rail out")
	var fork := Diagram.new(OldStrongColor.flexible_fork())
	fork.add("l1p", "", P.CURL, Vector2(555, 350))
	for id in ["l2p", "r1p", "r2p"]:
		fork.add("@0", id, P.CURL)
	_expect(not fork.add("@0", "r3p", P.CURL) and not fork.analysis.valid, "the open gluon tree rejects a five-way pileup")
	var choices := Diagram.new(boards["w-p2"])
	choices.add("t0", "m0", B.WAVE)
	choices.add("m1", "b0", P.Z)
	_expect(choices.analysis.connected and not choices.analysis.valid, "a photon cannot link the neutrino rail")
	var tag := Diagram.new(OldStrongColor.color_tag())
	_expect(tag.add("q", "g", "rg") and tag.add("anti", "b", "qg") and not tag.analysis.valid,
		"the missing antiquark is not green like the branch exit")
	var flavor := Diagram.new(OldFlavor.all()["f-p2"])
	_expect(flavor.add("t", "trp", P.STRANGE) and not flavor.analysis.valid,
		"the missing down quark is not a second-generation strange quark")
	var pack := Pack.decode(Pack.encode(Chapters.all()), Chapters.all())
	_expect(pack.has("levels") and pack.levels.size() == Chapters.all().size()
		and pack.levels["w-exchange"].tools.has(P.W), "all shipped boards round-trip through the editor")

	var game = Game.instantiate()
	root.add_child(game)
	var first: int = game.chapter_starts[2]
	game._open(first)
	game.boards[first + 1].optional = true
	game.completed[first] = true
	_expect(game._next_required() == first + 2 and game._unlocked(first + 1) and game._unlocked(first + 2),
		"an editor-authored optional board is available and can be skipped")
	game.free()


func _review_changes() -> void:
	var boards := {}
	for board: Dictionary in Chapters.all():
		boards[board.id] = board
	boards.merge(OldFlavor.all())
	var comparison_board := OldWeak.neighbors()
	var top_board: Dictionary = boards["f-bottom"].duplicate(true)
	top_board.species.append(P.TOP)
	var top_leg: Array = top_board.fixed[0]
	top_leg[2] = P.TOP
	top_board.nodes.topl.kind = P.TOP
	var top_pack := Pack.decode(Pack.encode([top_board]), [boards["f-bottom"]])
	_expect(top_pack.has("levels"), "a top-quark draft round-trips through the level editor")
	if top_pack.has("levels"):
		var top := Diagram.new(top_pack.levels["f-bottom"])
		_expect(Notation.strand_count(P.TOP, top.board) == 3 and top.add("top", "toprp", P.BOTTOM)
			and top.add("top", "bottom", P.W) and top.analysis.valid,
			"an authored top quark has three strands and can turn into bottom at a W vertex")
	for bridge: String in [B.WAVE, P.Z, P.W]:
		var finale := Diagram.new(boards["f-bottom"])
		_expect(finale.add("top", "toprp", P.BOTTOM) and not finale.analysis.valid,
			"completing the bottom-quark leg alone no longer clears the finale")
		_expect(finale.add("top", "bottom", bridge) and finale.analysis.valid == (bridge == P.W),
			"the finale needs W in addition to the bottom-quark leg")
	var wrong_flavor := Diagram.new(boards["f-bottom"])
	_expect(wrong_flavor.add("top", "toprp", P.STRANGE)
		and wrong_flavor.add("top", "bottom", P.W) and not wrong_flavor.analysis.valid,
		"the correct connector does not excuse the wrong outgoing flavor")

	var tag := Diagram.new(OldStrongColor.color_tag())
	_expect(tag.add("anti", "b", "qr") and not tag.analysis.valid and tag.add("q", "g", "rg")
		and tag.analysis.valid, "backward color inference requires a tag and an emission")
	_expect(tag.stroke_kind(1) == B.SOLID and tag.stroke_kind(1, true) == "qr",
		"the replay reveals the inferred red parent without printing the answer on the starting diagram")
	for other_side: bool in [false, true]:
		for kind: String in [B.WAVE, P.Z]:
			var neighbors := Diagram.new(comparison_board)
			neighbors.add("t0", "m1" if other_side else "m0", P.Z)
			neighbors.add("m0" if other_side else "m1", "b0", kind)
			var shown := neighbors.companion()
			_expect(neighbors.analysis.valid and shown.has("draft") and shown.draft.analysis.valid
				and shown.draft.edges[shown.edge][2] == (P.Z if kind == B.WAVE else B.WAVE)
				and neighbors.strokes[1][2] == kind and shown.draft.strokes[0] == neighbors.strokes[0],
				"the companion swaps only the charged-side bridge, without changing the submitted diagram")
	var flex := Diagram.new(OldStrongColor.flexible_fork())
	flex.add("l1p", "", P.CURL, Vector2(425, 348))
	flex.add("@0", "l2p", P.CURL)
	_expect(not flex.analysis.flexible_ready.has("@0"), "the two-leg flexible ring remains unfinished")
	flex.add("@0", "r1p", P.CURL)
	_expect(flex.remaining("@0") == 0 and flex.can_attach("@0") and not flex.analysis.valid,
		"a three-leg flexible ring is locally complete before the whole diagram is finished")
	flex.add("@0", "r2p", P.CURL)
	_expect(not flex.can_attach("@0"), "the marked fourth slot closes after a fourth leg")

	var game = Game.instantiate()
	root.add_child(game)
	var ids: Array = game.boards.map(func(b: Dictionary): return b.id)
	var index: int = ids.find("w-photon-vertex")
	game._open(index)
	game._start(comparison_board)
	game.draft.add("t0", "m0", P.Z)
	game.draft.add("m1", "b0", B.WAVE)
	game._submit()
	_expect(game._play_time() > game.replay.play_time and not game.session.comparison.is_empty(),
		"a successful comparison board has time to show its alternate")
	game._process(game._solve_pause() + game.replay.play_time + 0.15)
	_expect(game.level == index and not game._can_advance(), "the replay stays on the board during its companion")
	game._submit()
	_expect(game.level == index and game.session.comparison.is_empty() and game._can_advance(),
		"Check skips the companion and stays on the solved board")
	game._submit()
	_continue_interlude(game, false)
	_expect(game.level == index + 1, "the arrow opens the poem after the companion finishes")
	game.free()


func _interaction_review() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	_click(_point(game, "lp"), true)
	_expect(game.aiming and game.source == "lp" and game.draft.strokes.is_empty(),
		"a tap selects a source without drawing")
	_click(_point(game, "rp"), true)
	_expect(not game.aiming and game.draft.analysis.valid, "a second tap draws to an existing tip")

	game._start(OldOpening.all()["o-second-dot"])
	var empty := Vector2(720, 355)
	_click(_point(game, "rtp"), true)
	_click(empty, true)
	_expect(game.draft.nodes.has("@0") and game.draft.nodes["@0"].at == empty,
		"touch can deliberately place a ring with two taps")

	var blank: Dictionary = OldOpening.all()["o-p3"]
	blank.free_junctions = 4
	blank.nodes.erase("a")
	B.node(blank, "tlp", 268, 225, B.PORT)
	blank.fixed[0][1] = "tlp"
	game._start(blank)
	_draw_moves(game, [["tlp", "trp", B.WAVE]], true)
	var on_ink := Vector2(560, 225)
	game._press(_point(game, "blp") + game.diagram_offset, 2)
	game._move(on_ink + game.diagram_offset)
	_expect(game._drop_on_ink(), "the preview distinguishes a drop on a stroke from a junction")
	game._release(on_ink + game.diagram_offset, 2)
	_expect(game.draft.strokes.size() == 1 and not game.session.feedback.is_empty() and not game.draft.nodes.has("@1"),
		"a drop on an existing line cannot create a false junction")
	_draw_moves(game, [["blp", "brp", B.WAVE]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.figure == null and game.session.feedback.is_empty() and game.draft.analysis.mismatches.is_empty()
		and game.session.pieces.size() == 2 and game.draft.strokes.size() == 2,
		"straight photon rows keep their two visual groups without a text hint")
	game._start(blank)
	_draw_moves(game, [["tlp", "brp", B.WAVE]], false)
	_click(_point(game, "blp"), false)
	_click(_point(game, "trp"), false)
	_expect(game.crossing_time > 0.0 and not game.crossing_path.is_empty() and game.draft.strokes.size() == 1,
		"attempting a crossing with two clicks flashes the rejected stroke without adding it")
	game._process(0.4)
	_expect(game.crossing_time == 0.0 and game.draft.strokes.size() == 1,
		"the flash fades and the previously drawn stroke remains")
	_click(Paper.RESET.get_center(), false)
	_expect(game.session.feedback.is_empty() and game.session.pieces.is_empty(), "editing clears the prior diagnosis")

	game._start(blank)
	_draw_moves(game, [["tlp", Vector2(406, 238), B.SOLID], ["blp", Vector2(406, 462)],
		["trp", Vector2(714, 238)], ["brp", Vector2(714, 462)],
		["@0", "@1", B.WAVE], ["@1", "@3", B.SOLID], ["@3", "@2", B.WAVE], ["@2", "@0", B.SOLID]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.draft.analysis.connected and game.draft.analysis.mismatches == ["blp", "trp", "brp", "tlp"]
		and game.session.feedback.begins_with("At a loose tip"),
		"a wrong continuation marks its tip rather than the legal junction next to it")

	game._start(OldAntimatter.all()["a-p3"])
	_draw_moves(game, [["tlp", "trp", B.SOLID], ["brp", "blp"]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.session.pieces.size() == 2 and game.draft.analysis.mismatches.is_empty(),
		"two locally valid directed rails receive the same connectivity feedback")
	game._start(OldStrongColor.flexible_fork())
	_draw_moves(game, [["l1p", "l2p", P.CURL], ["r1p", Vector2(709, 346)],
		["r2p", "@1"], ["r3p", "@1"]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.session.pieces.size() == 2 and game.draft.analysis.flexible_ready.has("@1"),
		"the completed flexible fork and separate curl receive connectivity feedback")

	game._start(OldStrongColor.color_tag())
	var at := _point(game, game.draft.board.tag[0])
	var colors: Array = game._tag_colors()
	_click(at, true)
	_expect(game.tag_picker and game.draft.strokes.is_empty(), "tapping the blank opens its color swatches")
	_click(Paper.tag_rect(at, colors.find("qr"), colors.size()).get_center(), true)
	_expect(not game.tag_picker and game.draft.strokes.size() == 1 and game.draft.strokes[0][2] == "qr",
		"a local swatch actually tags the tapped terminal")
	_expect(not game.draft.analysis.valid, "choosing the tag does not solve the separate emission")
	_draw_moves(game, [["q", "g", "rg"]], true)
	_expect(game.draft.analysis.valid, "the local chooser supports the intended diagram")
	game.free()


func _revision_controls() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game._start(OldOpening.all()["o-second-dot"])
	_click(_point(game, "rtp"), true)
	_expect(game._status().begins_with("Loose tip"), "a selected continuation explains its line rule")
	game._cancel()
	_click(_point(game, "left"), false)
	_expect(game._status().begins_with("Junction"), "a selected interaction explains its role")
	game._cancel()
	_draw_moves(game, [["left", Vector2(720, 355), B.SOLID], ["rtp", "@0"], ["rbp", "@0"]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(not game.solved and game.draft.strokes.size() == 3, "the all-solid fork from the playtest is rejected")
	var bridge_at := _point(game, "left").lerp(_point(game, "@0"), 0.5)
	_click(bridge_at, true)
	_expect(game.selected_stroke == 0 and game._status().contains("replace"), "touch selects only the drawn bridge")
	var branches: Array = game.draft.strokes.slice(1).duplicate(true)
	_choose_brush(game, B.WAVE, true)
	_expect(game.draft.analysis.valid and game.draft.strokes.slice(1) == branches and game.draft.nodes.has("@0"),
		"replacing the early stroke preserves both later branches and the junction")
	game._undo()
	_expect(not game.draft.analysis.valid and game.draft.strokes[0][2] == B.SOLID and game.draft.strokes.slice(1) == branches,
		"Undo rolls back the replacement rather than discarding a branch")
	_click(bridge_at, true)
	_click(Paper.stroke_action_rect(bridge_at, 0, false).get_center(), true)
	_expect(game.draft.strokes == branches and game.draft.nodes.has("@0"),
		"removing an early stroke keeps a junction with other attachments")
	game._undo()
	_expect(game.draft.strokes.size() == 3 and game.draft.strokes.slice(1) == branches,
		"Undo restores the removed stroke in its original order")
	var solo := Diagram.new(game.draft.board)
	solo.add("left", "", B.WAVE, Vector2(720, 355))
	solo.remove(0)
	_expect(not solo.nodes.has("@0") and solo.strokes.is_empty() and solo.can_undo(),
		"removing the only attachment releases the placed ring and can still be undone")
	solo.undo()
	_expect(solo.nodes.has("@0") and solo.strokes.size() == 1, "Undo restores the released ring")

	game._start(OldAntimatter.all()["a-repair"])
	_draw_moves(game, [["b", "brp", B.SOLID]], true)
	var directed_at := _point(game, "b").lerp(_point(game, "brp"), 0.5)
	_click(directed_at, true)
	_expect(game.selected_stroke == 0 and game.draft.can_reverse(0), "a directed stroke offers Reverse")
	_click(Paper.stroke_action_rect(directed_at, 1, true).get_center(), true)
	_expect(game.draft.analysis.valid and game.draft.strokes[0].slice(0, 2) == ["brp", "b"],
		"Reverse flips only the selected arrow without redrawing it")

	game._start(OldStrongColor.color_tag())
	var at := _point(game, "anti")
	var colors: Array = game._tag_colors()
	_click(at + Paper.TAG_BADGE, true)
	_click(Paper.tag_rect(at, colors.find("qg"), colors.size()).get_center(), true)
	_draw_moves(game, [["q", "g", "rg"]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.draft.analysis.connected and game.draft.analysis.mismatches.is_empty()
		and game.session.conflict.get("sites", []) == ["b", "q"] and game.session.conflict.get("edges", []) == [1]
		and game.session.feedback.contains("different colors"), "Level 56 marks the exact shared color conflict")
	_click(at, true)
	_expect(game.tag_picker and game._status().begins_with("Change"), "a colored terminal reopens its swatches")
	_click(Paper.tag_rect(at, colors.find("qr"), colors.size()).get_center(), true)
	_expect(game.draft.analysis.valid and game.draft.strokes == [["anti", "b", "qr"], ["q", "g", "rg"]]
		and game.session.conflict.is_empty(), "retagging in place resolves the conflict without discarding the emission")
	game._undo()
	_expect(game.draft.strokes == [["anti", "b", "qg"], ["q", "g", "rg"]],
		"Undo after recoloring restores the former tag and leaves the other stroke alone")
	_click(at, true)
	_click(Paper.tag_rect(at, colors.find("qr"), colors.size()).get_center(), true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.solved and game._status() == "Solved" and game.replay != null,
		"a clear keeps its animation and shows an explicit success and next action")
	game.free()


func _progression_contrasts() -> void:
	var boards := {}
	for board: Dictionary in Chapters.all():
		boards[board.id] = board
	boards.merge(OldOpening.all())
	boards.merge(OldFlavor.all())
	for spec: Array in [
		["o-electron", "j", "r", B.SOLID],
		["o-solid", "left", "right", B.SOLID],
		["w-outgoing-neutrino", "a", "n", P.DASH],
		["w-z-neutrino-rails", "top", "bottom", P.Z],
		["f-strands", "lp", "rp", P.CHARM],
		["f-dots", "lp", "rp", P.STRANGE],
		["f-pilot", "top", "toprp", P.STRANGE],
	]:
		var board: Dictionary = boards[spec[0]]
		var wrong := Diagram.new(board)
		var right := Diagram.new(board)
		_expect(wrong.add(spec[1], spec[2], board.brush) and wrong.analysis.connected
			and not wrong.analysis.valid and right.add(spec[1], spec[2], spec[3]) and right.analysis.valid,
			"%s requires the player to distinguish the brush from the selected default" % spec[0])

	var guided := Diagram.new(boards["o-place"])
	_expect(not guided.board.has("place_hint") and not boards["o-second-dot"].has("place_hint")
		and guided.add("wp", "", B.WAVE, Vector2(670, 390))
		and guided.add("rtp", "@0", B.SOLID) and guided.add("rbp", "@0", B.SOLID) and guided.analysis.valid,
		"the optional starter doesn't pin placement to an authored location")
	var hint: Dictionary = boards["o-place"].duplicate(true)
	hint.place_hint = [0, 0]
	_expect(Pack.decode(Pack.encode([hint]), [boards["o-place"]]).has("error"), "placement cues stay inside the board")

	var arrow := Diagram.new(boards["a-arrow"])
	_expect(arrow.add("rp", "lp", B.SOLID) and not arrow.analysis.valid, "the plain arrow gap isolates drag direction")
	boards.merge(OldAntimatter.all())
	var same_side := Diagram.new(boards["a-diagonals"])
	same_side.add("tlp", "a", B.SOLID)
	same_side.add("b", "blp", B.SOLID)
	var diagonal := Diagram.new(boards["a-diagonals"])
	_expect(same_side.analysis.connected and not same_side.analysis.valid
		and diagonal.add("tlp", "b", B.SOLID) and not diagonal.add("a", "blp", B.SOLID),
		"the retired opposite-flow puzzle would require a crossing")
	_expect(Geometry2D.segment_intersects_segment(diagonal.nodes.tlp.at, diagonal.nodes.b.at,
		diagonal.nodes.a.at, diagonal.nodes.blp.at) != null, "the legal diagonals truly cross")

	var swapped := Diagram.new(boards["w-radiation-choice"])
	_expect(swapped.add("prp", "d", B.WAVE) and swapped.add("zrp", "a", P.Z) and swapped.add("b", "c", P.Z)
		and swapped.analysis.connected and not swapped.analysis.valid,
		"the swapped radiation strokes and their exchange fit, then fail at the neutrino vertex")
	var routed := Diagram.new(boards["w-radiation-choice"])
	_expect(routed.add("prp", "c", B.WAVE) and routed.add("zrp", "b", P.Z)
		and not routed.analysis.connected and routed.add("a", "d", P.Z) and routed.analysis.valid,
		"the two radiation branches still need the player to draw a neutral exchange")


func _poem_progress() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	var backdrop = game.poem.backdrop
	backdrop._rng.seed = 46
	_expect(not game.poem.visible and game.position.is_equal_approx((root.get_visible_rect().size - Paper.SIZE) * 0.5),
		"the opening board is centered and the poem is hidden")
	_expect(is_equal_approx(game.poem.next_delay, 0.5) and is_equal_approx(game.poem.fade_out_seconds, 0.32)
		and game.poem.stanzas[0].font_size == 27 and game.poem.stanzas[0].vapor,
		"the poem preserves its original reveal and display settings")
	var font: Font = game.poem.poetry.get_child(0).get_theme_font("font")
	_expect(font == preload("res://src/game/document_type.gd").italic
		and game.poem.stanzas.all(func(section: Dictionary) -> bool:
			var stanza: String = section.text
			for i in stanza.length():
				if stanza[i] != "\n" and not font.has_char(stanza.unicode_at(i)):
					return false
			return true),
		"Latin Modern Italic covers the entire poem")
	game.draft.add("lp", "rp", B.SOLID)
	game._submit()
	game._finish_replay()
	game._submit()
	_expect(game.level == 0 and not game.poem.visible, "the old board stays in place during the dissolve")
	var flight = game._book_flight
	game._process(0.35)
	_expect(flight.visible and flight._thumbnail.visible and flight._draft == game.draft
		and flight._thumbnail.position.x > Paper.FIELD.get_center().x
		and flight._thumbnail.position.y < Paper.FIELD.get_center().y,
		"the accepted drawing travels toward the book while the original fades")
	game._process(0.45)
	_expect(not flight._thumbnail.visible and flight._book.scale.x > 1.0 and game.chamber._puffs.count > 0,
		"the book absorbs the thumbnail with a pulse and vapor")
	game._process(game.PAGE_DISSOLVE - 0.8 + 0.001)
	_expect(not flight.visible and game.poem.visible and game.poem.revealed == 1
		and game.poem.poetry.get_child(0).text == game.poem.stanzas[0].text, "the first stanza appears after the dissolve")
	var items: Array[Node] = backdrop.get_children()
	var birds := items.filter(func(item): return item is Sprite2D)
	var icons := items.filter(func(item): return not item is Sprite2D)
	_expect(birds.size() >= 3 and birds.all(func(bird: Sprite2D):
		var box := bird.transform * bird.get_rect()
		return not box.intersects(game.poem.TEXT_AREA) and not box.intersects(Paper.CHECK)),
		"penguins leave the reading area and next button clear")
	var occupied := [game.poem.TEXT_AREA, Paper.CHECK]
	for bird: Sprite2D in birds:
		occupied.append(bird.transform * bird.get_rect())
	_expect(icons.size() >= 2, "the poem includes several particle symbols")
	for icon in icons:
		_expect(icon.radius >= 13.0 and icon.radius <= 48.0
			and is_equal_approx(icon.modulate.a, remap(icon.radius, 13.0, 48.0, 0.5, 1.2)),
			"larger particles gain intensity up to 120 percent at the new maximum radius")
		var half: Vector2 = Vector2.ONE * icon.radius * 1.3
		var sweep := Rect2(icon.position - half, half * 2.0)
		_expect(not occupied.any(func(box: Rect2): return box.intersects(sweep)),
			"spinning particles clear the poem, next button and other artwork throughout a turn")
		occupied.append(sweep)
	var by_size := birds.duplicate()
	by_size.sort_custom(func(a: Sprite2D, b: Sprite2D): return a.scale.y < b.scale.y)
	_expect(by_size.front().modulate.a >= 0.45 and by_size.back().modulate.a > 1.0
		and by_size.back().modulate.a <= 1.20, "nearby penguins use the extra brightness above full opacity")
	for i in range(1, by_size.size()):
		_expect(by_size[i].modulate.a > by_size[i - 1].modulate.a, "larger penguins are more opaque")
	var first_at: Vector2 = birds[0].position
	var pose: int = birds[0].frame
	backdrop._process(birds[0].step)
	_expect(birds[0].frame != pose and birds[0].position == first_at, "the penguin changes pose in place")
	var angles := icons.map(func(icon): return icon.rotation)
	backdrop._process(0.125)
	var turns := []
	for i in icons.size():
		var turn := absf(angle_difference(angles[i], icons[i].rotation))
		_expect(turn > 0.0 and turn not in turns, "each particle turns at its own speed")
		turns.append(turn)
	_expect(is_equal_approx(turns.max(), PI / 2.0)
		and icons[turns.find(turns.max())].symbol not in [Slots.LEPTON, Slots.QUARK],
		"a non-circular icon turns twice per second")
	game._submit()
	game._process(game.poem.next_delay - 0.01)
	_expect(game.poem.revealed == 1, "the next stanza waits half a second even if the player presses Enter early")
	game._process(0.01)
	_expect(game.poem.revealed == 2 and game.poem.poetry.get_child(1).text == game.poem.stanzas[1].text
		and game.poem.poetry.get_child(1).modulate.a == 0.0, "the second stanza begins to appear beneath the first")
	_expect(backdrop.get_children() == items, "the delayed stanza keeps the same penguins and icons")
	game._process(6.0)
	_expect(game.level == 0 and game.poem.visible, "the poem waits for the reader")
	_continue_interlude(game, true)
	game.draft.add("lp", "rp", B.WAVE)
	game._submit()
	game._finish_replay()
	game._submit()
	game._process(game.PAGE_DISSOLVE)
	_expect(game.poem.revealed == 2, "returning to the poem shows all previously revealed stanzas")
	_expect(backdrop.get_child(0).position != first_at, "the next interlude gets a new arrangement")
	game._process(game.poem.next_delay)
	_expect(game.poem.revealed == 3 and game.poem.poetry.get_child(0).text == game.poem.stanzas[0].text,
		"the third stanza extends the whole poem without replacing earlier text")
	game._open(0)
	game._submit()
	game._process(game.PAGE_DISSOLVE)
	game._process(game.poem.next_delay)
	_expect(game.poem.revealed == 3, "replaying a cleared level keeps the full poem without revealing another stanza")
	game.poem.present(false)
	_expect(not backdrop.is_processing() and backdrop.modulate.a == 1.0,
		"reduced motion keeps the penguins and particles still and visible")
	game.free()


func _campaign_session() -> void:
	var path := "user://campaign.cfg"
	var had_file := FileAccess.file_exists(path)
	var old_contents := FileAccess.get_file_as_string(path) if had_file else ""
	var first := Game.instantiate()
	root.add_child(first)
	var music: AudioStreamPlayer = first.get_node("Music")
	_expect(music.playing and music.stream is AudioStreamOggVorbis and music.stream.loop,
		"the background music starts automatically and loops")
	var playback := music.get_stream_playback()
	first.draft.add("lp", "rp", B.SOLID)
	first._submit()
	first._process(first._play_time())
	first._submit()
	_continue_interlude(first, false)
	_expect(first.level == 1 and first.poem.revealed == 2, "progress and stanzas advance within the session")
	_expect(music.playing and music.get_stream_playback() == playback, "advancing keeps the same music playback")
	var toggle := InputEventKey.new()
	toggle.keycode = KEY_M
	toggle.pressed = true
	root.push_input(toggle, true)
	_expect(music.stream_paused, "M pauses the music")
	root.push_input(toggle, true)
	_expect(not music.stream_paused and music.get_stream_playback() == playback, "M resumes the same track")
	first.free()

	var fresh := Game.instantiate()
	root.add_child(fresh)
	_expect(fresh.level == 0 and not fresh.completed.has(true) and fresh.solutions.is_empty()
		and fresh.poem.revealed == 1, "a new launch starts with puzzle 1 and the first stanza")
	_expect(FileAccess.file_exists(path) == had_file and
		(not had_file or FileAccess.get_file_as_string(path) == old_contents), "the session leaves prior progress files alone")
	fresh.free()


func _debug_controls() -> void:
	var game := Game.instantiate()
	game.debug_tools = true
	root.add_child(game)
	_expect(not game.show_hints and game._startup_level(PackedStringArray(["level=%d" % (game.chapter_starts[2] + 1)]))
		== game.chapter_starts[2],
		"the default is wordless and a debug link can open Weak without a save")
	_click(Paper.DEBUG_SKIP.get_center(), true)
	_expect(game.level == 1 and not game.completed[0], "debug skip advances without solving the skipped board")
	game.draft.add("lp", "rp", B.WAVE)
	game._submit()
	_expect(game.solved and game.completed[1], "debug play uses the same in-session progress")
	_select_level(game, game.chapter_starts[3] + 2, true)
	_expect(game.level == game.chapter_starts[3] + 2, "debug can jump to a locked level")
	game._open(game.boards.size() - 1)
	_click(Paper.DEBUG_SKIP.get_center(), true)
	_expect(game.level == game.boards.size() - 1, "debug skip stops at the last board")
	game.free()


func _level_picker() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	game.draft.add("lp", "rp", B.SOLID)
	var jump: int = game.boards.size() - 1
	_expect(not game._unlocked(jump), "the debug picker test destination starts locked")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_L
	root.push_input(key, true)
	var picker = game.level_picker
	_expect(picker != null and picker.visible
		and picker.levels.get_root().get_child_count() == game.chapter_starts.size() - 1,
		"L opens a level picker grouped by chapter")
	key.keycode = KEY_R
	root.push_input(key, true)
	key.keycode = KEY_ESCAPE
	root.push_input(key, true)
	_expect(not picker.visible and game.level == 0 and game.draft.strokes.size() == 1,
		"Escape closes the picker without editing the board beneath it")

	key.keycode = KEY_L
	root.push_input(key, true)
	picker.search.text = "Mixed interactions"
	picker.search.text_changed.emit(picker.search.text)
	_expect(picker.levels.get_root().get_child_count() == 1, "the picker filters by chapter")
	picker.search.text = str(jump + 1)
	picker.search.text_changed.emit(picker.search.text)
	key.keycode = KEY_ENTER
	root.push_input(key, true)
	_expect(not picker.visible and game.level == jump and game.completed.count(true) == 0
		and not game.debug_tools, "Enter jumps directly to the selected locked level without clearing earlier levels")
	game.free()


func _palette() -> void:
	var palette := Palette.new()
	for board in Chapters.all():
		palette.configure(board)
		var reachable := []
		for icon in palette.groups:
			var group: Palette.Group = palette.groups[icon]
			var rect := palette.tab(icon)
			var bounds := palette.panel(group)
			_expect(rect.position.x >= Paper.PALETTE.position.x and rect.end.x < Paper.ERASE.position.x
				and rect.end.y == Paper.SIZE.y - 24 and bounds.end.y == rect.position.y
				and bounds.position.y >= Paper.PALETTE.position.y
				and bounds.size.y <= 72 and bounds.end.x <= Paper.ERASE.position.x,
				board.id + " keeps the tabs docked and open options clear of the drawing area")
			var right := bounds.position.x
			for key in group.options:
				for value in group.options[key]:
					var cell := palette.cell(group, key, value)
					_expect(cell.position.x >= right and cell.end.x <= bounds.end.x
						and cell.size.x >= 56 and cell.size.y >= 56 and cell.position.y == bounds.position.y,
						board.id + " has separate tap targets on a single row")
					right = cell.end.x
			var queue := [palette.pick(rect.get_center(), "")]
			while not queue.is_empty():
				var kind: String = queue.pop_back()
				if kind in reachable:
					continue
				reachable.append(kind)
				for key in group.options:
					for value in group.options[key]:
						queue.append(palette.pick(palette.cell(group, key, value).get_center(), kind))
		_expect(reachable.size() == board.tools.size() and board.tools.all(func(t): return t in reachable),
			board.id + " can select exactly the level's brushes")
	palette.free()

	var game := Game.instantiate()
	root.add_child(game)
	game._open(game.boards.find_custom(func(b): return b.id == "f-maze"))
	var offset: Vector2 = game.diagram_offset
	var ys: Array = game.draft.nodes.values().map(func(node): return node.at.y)
	var top_gap: float = ys.min() + offset.y - 64
	var bottom_gap: float = game._palette.position.y + game._palette.panel_top - (ys.max() + offset.y)
	_expect(absf(top_gap - bottom_gap) <= 1, "6.9 has equal space above and below its outer rows")
	game._process(0.2)
	_expect(game._palette._time == game._pulse_time and game._palette._frame == game._ink_frame,
		"palette motion follows the junction animation clock")
	game.chamber.still = true
	game._process(0.2)
	_expect(game._palette._time < 0.0 and game._palette._pulse == 0 and game._palette._frame == 0,
		"reduced motion stops the icon drift, pulse and pen animation")
	game.chamber.still = false
	_choose_brush(game, P.NU_T, true)
	_choose_brush(game, P.Z, false)
	_click(game._palette.tab(Slots.LEPTON).get_center(), true)
	_expect(game.brush == P.NU_T and game.diagram_offset == offset,
		"returning to a tab restores its settings without moving the board")
	_click(Paper.ERASE.get_center(), true)
	_click(game._palette.tab(Slots.WEAK).get_center(), false)
	_expect(game.brush == P.Z and not game.session.erasing, "tapping the weak tab exits erase and restores Z")
	game._open(game.boards.find_custom(func(b): return b.id == "h-string-breaking"))
	_choose_brush(game, "charm:g", true)
	var quarks: Palette.Group = game._palette.groups[Slots.QUARK]
	_click(game._palette.cell(quarks, Palette.Group.MEMBER, P.DOWN).get_center(), true)
	_expect(quarks.charges and game.brush == "down:g",
		"the hadron panel shows thirds and keeps the color when the selected generation is unavailable")
	game.free()

	var view := SubViewport.new()
	view.size = Vector2i(Paper.SIZE)
	root.add_child(view)
	game = Game.instantiate()
	view.add_child(game)
	for height in [830, 1120, 900]:
		view.size.y = height
		var bottom: Vector2 = game._palette.to_global(Paper.ERASE.get_center())
		_expect(bottom.y == height - 54 and game.to_global(game._button_vapor_origin()).y == bottom.y,
			"Check, its vapor and the eraser remain on the bottom row after resize")
		game._press(game.to_local(bottom), game.MOUSE)
		_expect(game.session.erasing, "the eraser hit area follows the dock")
		game._reset()
	view.free()


func _puzzle_book() -> void:
	var previous := Paper.RESET
	for rect: Rect2 in [Paper.UNDO, Paper.REDO, Paper.DEBUG_SKIP, Paper.EDITOR, Paper.BOOK]:
		_expect(rect.size.x >= 56 and rect.size.y >= 56 and rect.position.x >= previous.end.x
			and rect.end.y <= Paper.FIELD.position.y, "toolbar targets are large and separate")
		previous = rect

	var game := Game.instantiate()
	root.add_child(game)
	_expect(game._startup_level(PackedStringArray(["level=50"])) == 0, "level links cannot bypass normal progression")
	_drag(_point(game, "lp"), _point(game, "rp"), false)
	_click(Paper.UNDO.get_center(), false)
	_expect(game.draft.strokes.is_empty() and game.draft.can_redo(), "Undo restores the starting diagram")
	_click(Paper.REDO.get_center(), true)
	_expect(game.draft.strokes.size() == 1 and not game.draft.can_redo(), "Redo restores the drawing on touch")
	_click(Paper.ERASE.get_center(), true)
	_click(Vector2(560, 350), true)
	_expect(game.session.erasing and game.draft.strokes.is_empty(), "the eraser removes a player stroke")
	_click(Paper.UNDO.get_center(), false)
	_expect(game.draft.strokes.size() == 1, "erasing is reversible")
	_click(Paper.BOOK.get_center(), true)
	var book = game.puzzle_book
	_expect(book != null and book.visible and book.rows.get_child(1).disabled,
		"the book shows the current chapter and disables a locked level")
	var current: Button = book.rows.get_child(0)
	_expect(not current.has_theme_stylebox_override("normal") and current.custom_minimum_size.y > 200.0,
		"the active row is frameless and tall enough for larger diagrams")
	book.rows.get_child(1).pressed.emit()
	_expect(book.visible and game.level == 0 and game.draft.strokes.size() == 1 and game.poem.revealed == 1,
		"a locked book entry leaves the board, drawing, and poem alone")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape, true)
	_expect(not book.visible and game.draft.strokes.size() == 1, "Escape closes the book without clearing the drawing")
	for chapter in range(1, Chapters.titles.size()) + [0]:
		var index: int = game.chapter_starts[chapter]
		_select_level(game, index, chapter % 2 == 0)
		_expect(game.level == index and not game.completed.has(true),
			"the first puzzle in chapter %d is available on a fresh launch" % (chapter + 1))
	_click(Paper.DEBUG_SKIP.get_center(), true)
	_expect(game.level == 0, "normal play has no debug hit target")
	var color: int = game.chapter_starts[4]
	_select_level(game, color, false)
	_select_level(game, color + 1, true)
	_expect(game.level == color, "later puzzles still require the previous puzzle in their own chapter")
	_draw_moves(game, Moves.solutions()["c-split"], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.book_solutions.get(color) == game.draft, "the book receives the accepted drawing")
	_click(Paper.RESET.get_center(), false)
	_expect(game.solved, "the trash hit target disappears as soon as Check accepts the diagram")
	var reset_key := InputEventKey.new()
	reset_key.keycode = KEY_R
	reset_key.pressed = true
	root.push_input(reset_key, true)
	_expect(not game.solved and game.draft.strokes.is_empty() and game.book_solutions.has(color),
		"reset clears the board while keeping its last accepted drawing in the book")
	_select_level(game, 0, false)
	_select_level(game, color + 1, true)
	_expect(game.level == color + 1 and game.completed[color] and not game.completed[0],
		"the newly unlocked level is available from the book")
	game.free()


func _book_resume() -> void:
	var solutions := Moves.solutions()
	for touch in [false, true]:
		var game := Game.instantiate()
		game.get_node("Music").autoplay = false
		if touch:
			game._options = PackedStringArray(["--no-motion"])
		root.add_child(game)
		for i in 5:
			_draw_moves(game, solutions[game.draft.board.id], touch)
			game._submit()
			game._finish_replay()
			if i == 4:
				_select_level(game, 1, touch)
			_click(Paper.CHECK.get_center(), touch)
			_continue_interlude(game, touch)
		_expect(game.level == 5 and game.poem.revealed == 6,
			"reviewing a page after a solve advances from the new solution and reveals its stanza")
		_draw_moves(game, [["tl", "a"]], touch)
		var interrupted = game.session
		_select_level(game, 1, touch)
		_select_level(game, 0, touch)
		_expect(game.level == 0 and game.solved, "an earlier solution can be reviewed from another page")
		_click(Paper.CHECK.get_center(), touch)
		if game.chamber.still:
			_expect(not game._book_flight.visible and game.level == 5, "reduced motion resumes immediately")
		else:
			game._process(game.PAGE_DISSOLVE)
		_expect(game.level == 5 and game.session == interrupted and game.draft.strokes.size() == 1
			and not game.poem.visible and game._next_level == -1 and game.finger == game.IDLE,
			"Next returns directly to the interrupted drawing after browsing solved pages")
		_click(Paper.UNDO.get_center(), touch)
		_expect(game.draft.strokes.is_empty() and game.draft.can_redo(), "the restored drawing still accepts input")
		_select_level(game, 1, touch)
		_select_level(game, game.chapter_starts[1], touch)
		_expect(game._next_required() == game.level + 1, "choosing a new puzzle cancels the return to the draft")
		game.free()


func _neutrino_controls() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	var index: int = game.boards.find_custom(func(b): return b.id == "w-outgoing-neutrino")
	for touch in [false, true]:
		game._open(index)
		_draw_moves(game, [["n", "a", P.DASH]], touch)
		_expect(not game.draft.analysis.valid and game.draft.strokes[0][0] == "n",
			"the dashed arrow keeps the player's direction even when it breaks flow")
		_click(_point(game, "a").lerp(_point(game, "n"), 0.5), touch)
		_click(Paper.stroke_action_rect(game.edit_at, 1, true).get_center(), touch)
		_expect(game.draft.analysis.valid and game.draft.strokes[0][0] == "a",
			"the reverse action repairs a neutrino stroke")
	game.free()


func _select_level(game, index: int, touch: bool) -> void:
	_click(Paper.BOOK.get_center(), touch)
	var book = game.puzzle_book
	_expect(book != null and book.visible, "the book opens to select level %d" % (index + 1))
	var chapter: int = game.boards[index].chapter
	book._show_chapter(chapter)
	book.rows.get_child(index - game.chapter_starts[chapter]).pressed.emit()
	if book.visible:
		book.hide()


func _later_playthrough(game, solutions: Dictionary) -> void:
	for number in range(game.chapter_starts[1], game.boards.size()):
		if game.boards[number].get("optional", false):
			_expect(game.level > number and game._unlocked(number),
				"the campaign skips optional rehearsal without locking it")
			_select_level(game, number, true)
		_expect(game.level == number, "campaign advances to board %d" % (number + 1))
		if game.level != number:
			return
		var moves: Array = solutions[game.draft.board.id]
		var touch := number % 2 == 0
		if game.draft.board.id == "a-exchange":
			_draw_moves(game, [["a", "tlp", B.SOLID]] + moves.slice(1), touch)
			_click(Paper.CHECK.get_center(), touch)
			_expect(not game.solved and game.draft.analysis.connected and game.session.rejected
				and game.draft.strokes.size() == moves.size(),
				"Check marks the reversed arrow on the fully connected exchange")
			_click(Paper.RESET.get_center(), touch)
		_draw_moves(game, moves, touch)
		_click(Paper.CHECK.get_center(), touch)
		_expect(game.solved, "board %d accepts its intended drawing" % (number + 1))
		_expect(game.completed[number], "board %d unlocks the next step" % (number + 1))
		if game.replay != null:
			game._process(game._play_time() + 0.08)
		if number + 1 < game.boards.size():
			_click(Paper.CHECK.get_center(), touch)
			_continue_interlude(game, touch)
	_expect(game.completed.count(true) == game.boards.size(), "the full campaign and pilot can be completed")


func _continue_interlude(game, touch: bool) -> void:
	game._process(game.PAGE_DISSOLVE)
	game._process(game.poem.next_delay)
	_click(Paper.CHECK.get_center(), touch)
	game._process(game.poem.fade_out_seconds)


func _choose_brush(game, kind: String, touch: bool) -> void:
	var palette: Palette = game._palette
	var icon := Palette.Group.family(kind)
	var group: Palette.Group = palette.groups[icon]
	_click(palette.tab(icon).get_center(), touch)
	for key in group.options:
		var value = group.properties[kind][key]
		if group.properties[game.brush][key] != value:
			_click(palette.cell(group, key, value).get_center(), touch)
	_expect(game.brush == kind, "palette selects " + kind)


func _draw_moves(game, moves: Array, touch: bool, snap_offset := Vector2.ZERO) -> void:
	for move: Array in moves:
		if move.size() == 3:
			_choose_brush(game, move[2], touch)
		var start := _point(game, move[0])
		if move[1] == null:
			_click(start, touch)
		else:
			var target: Vector2 = move[1] if move[1] is Vector2 else _point(game, move[1])
			# Fixtures store W edges opposite to their displayed arrow.
			if game.brush == P.W and move[1] is String:
				_drag(target, start + snap_offset, touch)
			else:
				_drag(start, target + (Vector2.ZERO if move[1] is Vector2 else snap_offset), touch)


func _point(game, id: String) -> Vector2:
	return game.draft.nodes[id].at


func _click(at: Vector2, touch: bool) -> void:
	_button(at, true, touch)
	_button(at, false, touch)


func _drag(from: Vector2, to: Vector2, touch: bool) -> void:
	_button(from, true, touch)
	var game := root.get_node("Feynman")
	var target: Vector2 = game.to_global(to + game.diagram_offset)
	if touch:
		var motion := InputEventScreenDrag.new()
		motion.index = 2
		motion.position = target
		root.push_input(motion, true)
	else:
		var motion := InputEventMouseMotion.new()
		motion.position = target
		root.push_input(motion, true)
	_button(to, false, touch)


func _button(at: Vector2, pressed: bool, touch: bool) -> void:
	var game := root.get_node("Feynman")
	if Paper.FIELD.has_point(at):
		at += game.diagram_offset
	elif Paper.CHECK.has_point(at):
		at += game.check_offset
	elif Paper.PALETTE.has_point(at):
		at += game._palette.position
	at = game.to_global(at)
	if touch:
		var event := InputEventScreenTouch.new()
		event.index = 2
		event.position = at
		event.pressed = pressed
		root.push_input(event, true)
	else:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = pressed
		root.push_input(event, true)
