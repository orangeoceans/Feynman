extends SceneTree

const B := preload("res://src/game/boards.gd")
const Diagram := preload("res://src/game/diagram.gd")
const Rules := preload("res://src/game/rules.gd")
const Paper := preload("res://src/game/paper.gd")
const Notation := preload("res://src/game/notation.gd")
const Game := preload("res://src/scenes/main.tscn")
const Chapters := preload("res://src/game/chapters.gd")
const P := preload("res://src/game/particles.gd")
const Moves := preload("res://tests/chapter_moves.gd")
const Pack := preload("res://src/game/level_pack.gd")
const Replay := preload("res://src/game/solution_replay.gd")
const FigureNote := preload("res://src/game/figure_note.gd")
const PoemSidebar := preload("res://src/game/poem_sidebar.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.time_scale = 4.0
	_figure_notes()
	_continuation_rules()
	_quark_ink()
	_muon_notation()
	_rules_and_undo()
	_later_rules()
	_practice_levels()
	_review_changes()
	_interaction_review()
	_revision_controls()
	_solution_replay()
	_replay_campaign()
	_progression_contrasts()
	_poem_progress()
	_save_roundtrip()
	_debug_controls()
	_level_editor()
	await _playthrough()
	print("%d/%d checks passed" % [checks - failures, checks])
	quit(int(failures > 0))


func _figure_notes() -> void:
	var boards := Chapters.all()
	for i in boards.size():
		var note := FigureNote.new(boards[i].id)
		_expect(note.tile == i and note.source.begins_with("\\textbf{Figure %d." % (i + 1))
			and note.source.contains("\\mathcal{L}") and note.active(),
			"figure %d has editable TeX and the matching compiled Lagrangian" % (i + 1))
	var first := FigureNote.new(boards[0].id, true)
	_expect(not first.active() and first.tile == 0, "reduced motion starts with the typeset figure")
	var draft := FigureNote.new("draft-without-a-caption")
	_expect(not draft.active() and draft.tile < 0, "custom playtests need not have a shipped caption")
	_expect(FigureNote.ATLAS.get_width() <= 4096 and FigureNote.ATLAS.get_height() <= 4096,
		"the caption atlas fits in a portable WebGL texture")


func _expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)


func _solution_replay() -> void:
	var boards := {}
	for board in Chapters.all():
		boards[board.id] = board
	var solutions := Moves.solutions()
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
	for kind in [B.WAVE, P.W, P.Z, P.CURL, "rg"]:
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
	for id in ["a-pair", "o-bridge", "o-loop", "o-loop-rail", "s-branch", "c-swap", "c-pass", "c-fork"]:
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
			"s-branch":
				var feeder: Replay.Track = replay.tracks.filter(func(t: Replay.Track) -> bool:
					return t.kind == P.CURL and t.to == "f")[0]
				_expect(feeder.from == "c" and feeder.mode == Replay.TRAVEL
					and replay.tracks.filter(func(t: Replay.Track) -> bool: return t.from == "f").all(
						func(t: Replay.Track) -> bool: return t.mode == Replay.TRAVEL and t.begin == feeder.end),
					"the quark sends a gluon back into its fork before either arm lights up")
			"c-swap", "c-pass", "c-fork":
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


func _replay_campaign() -> void:
	var answers := Moves.solutions()
	var boards := Chapters.all()
	for board in boards:
		var draft := Diagram.new(board)
		var brush: String = board.brush
		for move: Array in answers[board.id]:
			if move.size() == 3:
				brush = move[2]
			if move[1] is Vector2:
				draft.add(move[0], "", brush, move[1])
			else:
				draft.add(move[0], board.tag[1] if move[1] == null else move[1], brush)
		var replay := Replay.new(draft)
		_expect(draft.analysis.valid and is_finite(replay.play_time)
			and replay.tracks.all(func(t: Replay.Track) -> bool:
				return t.end > t.begin and t.alpha_at(lerpf(t.begin, t.end, 0.5)) > 0.0),
			"%s has a visible, finite replay for every track" % board.id)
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
		if board.id in ["s-fork", "s-capacities", "c-fork-example", "c-fork", "c-backward"]:
			_expect(replay.tracks.all(func(t: Replay.Track) -> bool: return t.mode == Replay.TRAVEL),
				"%s sequences its gluon tree instead of launching both sides at once" % board.id)
		elif board.id in ["s-rail", "w-radiation-choice"]:
			_expect(replay.tracks.any(func(t: Replay.Track) -> bool:
				return (t.mode == Replay.EXCHANGE and t.contact
					and replay.playback_at(t.end) - replay.playback_at(t.begin) > 0.15)),
				"%s keeps its exchange attached and visible between the rails" % board.id)
	# A true closed gluon ring has no uniquely ordered handoff along its internal lines.
	var ids := boards.map(func(b: Dictionary) -> String: return b.id)
	var ring := boards[ids.find("o-loop")].duplicate(true)
	var strong := boards[ids.find("s-fork")]
	for key in ["species", "forces", "directed", "tools", "brush"]:
		ring[key] = strong[key]
	for node: Dictionary in ring.nodes.values():
		if node.role == B.TERMINAL:
			node.kind = P.CURL
	for edge: Array in ring.fixed:
		edge[2] = P.CURL
	var draft := Diagram.new(ring)
	for move: Array in answers["o-loop"]:
		draft.add(move[0], move[1], P.CURL)
	_expect(draft.analysis.valid and Replay.new(draft).tracks.filter(func(t: Replay.Track) -> bool:
		return t.mode == Replay.NETWORK).size() == 4, "a closed gluon ring still uses the network sketch")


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
	var count: int = Chapters.IDS[0].size()
	_expect(not Paper.step_rect(count - 1, count).intersects(Paper.EDITOR),
		"all ten opening progress markers fit before the editor button")


func _muon_notation() -> void:
	var shape := Notation.MUON_TRIANGLE
	var area: float = (shape[1] - shape[0]).cross(shape[2] - shape[0]) * 0.5
	_expect(absf(area) >= PI * Notation.ELECTRON_RADIUS ** 2 * 0.95,
		"the muon triangle has comparable visual weight to an electron dot")
	_expect(Notation.strand_count(B.CIRCLE, {}) == 1 and Notation.strand_count(P.NU_E, {}) == 1
		and Notation.strand_count(P.CHARM, {"bundles": true}) == 2
		and Notation.strand_count(P.BOTTOM, {"bundles": true}) == 3,
		"the muon notation does not change the electron or flavor exercises")
	for kind: String in [B.TRIANGLE, P.NU_M]:
		var brush := P.DASH if P.dashed(kind) else B.SOLID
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
		"leptons and uncolored gluons keep their dark ink")
	_expect(Notation.stroke_ink(P.QUARK, color, Paper.MUTED) == Paper.MUTED
		and Notation.stroke_ink(B.SOLID, color, ink) == ink,
		"an unassigned quark on a color puzzle does not look like a red charge")
	for hue: String in P.HUES:
		_expect(Notation.stroke_ink("q" + hue, color, ink) == P.COLORS[hue],
			"the %s color-charge tag overrides the family tint" % hue)


func _level_editor() -> void:
	var boards := Chapters.all()
	var encoded := Pack.encode(boards)
	var decoded := Pack.decode(encoded, boards)
	_expect(decoded.has("levels"), "all campaign levels encode and decode: " + decoded.get("error", ""))
	if not decoded.has("levels"):
		return
	for board: Dictionary in boards:
		_expect(decoded.levels[board.id] == board, "round trip preserves " + board.id)
	var bad := boards[0].duplicate(true)
	bad.fixed.append(["missing", "j", "wave"])
	_expect(Pack.decode(Pack.encode([bad]), boards).has("error"), "reject missing stroke endpoint")
	bad = boards[0].duplicate(true)
	bad.chapter = 5
	_expect(Pack.decode(Pack.encode([bad]), boards).has("error"), "cannot move a level to another chapter")
	_expect(Pack.decode(Pack.encode([boards[0], boards[0]]), boards).has("error"), "reject repeated level IDs")

	var game := Game.instantiate()
	game.save_path = ""
	root.add_child(game)
	var photon: int = Chapters.IDS[0].find("o-photon")
	game._open(photon)
	_expect(game.draft.add("j", "p", "wave"), "prepare an active campaign draft")
	var player_draft = game.draft
	game._open_editor()
	var editor = game.editor
	editor.save_path = "user://test-editor-drafts.json"
	editor.open_level(photon)
	_expect(editor.picker.item_count == boards.size(), "every level is available without unlocking")
	editor._press(Vector2(555, 494))
	editor._move(Vector2(595, 480))
	editor._release()
	_expect(editor.board.nodes.p.at == Vector2(600, 480) and game.boards[photon].nodes.p.at == Vector2(560, 494),
		"drag preserves the grab offset and only moves the editor's draft")
	var saved := Pack.decode(FileAccess.get_file_as_string(editor.save_path), boards)
	_expect(saved.has("levels") and saved.levels[boards[photon].id].nodes.p.at == Vector2(600, 480),
		"edited position is persisted in a separate pack")
	editor.open_level(boards.size() - 1)
	editor.open_level(photon)
	_expect(editor.board.nodes.p.at == Vector2(600, 480), "navigate away and back without discarding edits")
	editor._play()
	_expect(game.playtesting and game.draft.nodes.p.at == Vector2(600, 480),
		"playtest opens the edited board")
	_expect(game.draft.add("j", "p", "wave"), "playtest uses real game moves")
	game._submit()
	_expect(game.solved and game.replay != null and not game.completed[photon] and game.advance_in == 0,
		"solving a playtest neither marks progress nor advances the campaign")
	game._open_editor()
	_expect(editor.board.nodes.p.at == Vector2(600, 480), "return to the same editor draft after playtest")
	editor._undo()
	_expect(editor.board.nodes.p.at == Vector2(560, 494), "undo restores the original node position")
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
	_expect(editor.board.fixed.size() == 3 and editor.canvas.preview_from.is_empty(),
		"releasing in empty space clears the preview without adding a stroke")
	editor._press(Vector2(560, 241))
	editor._finish(Vector2(560, 241))
	editor._press(Vector2(560, 494))
	editor._finish(Vector2(560, 494))
	_expect(editor.board.fixed[-1] == ["j", "p", "wave"], "tapping a start then end still works")
	editor._undo()
	editor._select("", 2)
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
	game._close_editor()
	_expect(not game.playtesting and game.boards.size() == boards.size() and game.draft == player_draft
		and game.draft.strokes.size() == 1,
		"close editor resumes the exact campaign draft")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(editor.save_path))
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
		_expect(fresh.board.guide.is_empty() == (board.id not in ["o-solid-continuation", "o-photon"]),
			"the first drag and the first junction have visual guides")
		_expect(fresh.analysis.mismatches.is_empty(), "empty slots aren't mismatches on %s" % board.id)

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

	var mixed := B.bridge(B.CIRCLE, B.CIRCLE)
	mixed.nodes.upperr.kind = B.TRIANGLE
	mixed.fixed[1][2] = B.TRIANGLE
	var mixed_draft := Diagram.new(mixed)
	_expect(mixed_draft.add("upper", "lower", B.WAVE) and not mixed_draft.analysis.valid,
		"a junction cannot convert one solid family into another")
	_expect(mixed_draft.analysis.mismatches == ["upper"], "mark only the mixed-family junction")

	var loop := Diagram.new(boards["o-loop"])
	for edge in [["a", "c"], ["c", "b"], ["b", "d"], ["d", "a"]]:
		_expect(loop.add(edge[0], edge[1], B.SOLID), "crossed loop stroke attaches")
	_expect(loop.analysis.valid, "a crossing without a node is not a junction")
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
	game.save_path = ""
	root.add_child(game)
	await process_frame

	var solutions := Moves.solutions()
	var opening_count: int = game.chapter_starts[1]
	for i in opening_count:
		if game.boards[i].get("optional", false):
			_expect(game.level > i and game._unlocked(i), "the opening skips rehearsal without locking it")
			if game.draft.board.chapter != 0:
				_click(Paper.chapter_rect(0).get_center(), true)
			_click(Paper.step_rect(i, opening_count).get_center(), true)
		_expect(game.level == i, "playthrough reaches board %d in order" % (i + 1))
		var moves: Array = solutions[game.draft.board.id]
		var touch := i % 2 == 1
		if i == 0:
			_click(Paper.CHECK.get_center(), touch)
			_expect(not game.solved and game.flash == 0.0, "Check is inactive on a disconnected board")
			_drag(_point(game, "lp"), Vector2(320, 329), touch)
			_expect(game.draft.strokes.is_empty(), "missing a snap target leaves the fixed board intact")
		if game.draft.board.id == "o-electron":
			_expect(game.brush == B.WAVE, "the prior lesson's wave is still selected")
			_drag(_point(game, "j"), _point(game, "r"), touch)
			_expect(game.flash == 0.0 and "j" in game.draft.analysis.mismatches,
				"wrong join settles in the draft without pulsing before Check")
			_click(Paper.CHECK.get_center(), touch)
			_expect(game.flash > 0 and not game.solved and game.draft.strokes.size() == 1,
				"Check triggers rejection feedback without erasing the stroke")
			_click(Paper.UNDO.get_center(), touch)
			_expect(game.flash == 0.0, "undo dismisses rejection feedback")
		if game.draft.board.id in ["o-loop", "o-p3"]:
			_draw_moves(game, moves.slice(0, -1), touch)
			_click(Paper.CHECK.get_center(), touch)
			var open_ends: Array = ["a", "d"] if game.draft.board.id == "o-loop" else ["a", "@0"]
			_expect(not game.solved and game.unfinished == open_ends,
				"checking an open loop points to the two incomplete rings")
			await create_timer(1.0).timeout
			_expect(game.flash == 0.0 and game.unfinished == open_ends,
				"unfinished rings stay highlighted after the rejection pulse fades")
			_click(Paper.UNDO.get_center(), touch)
			_expect(game.unfinished.is_empty(), "the next edit clears the persistent hint")
			for j in moves.size() - 2:
				_click(Paper.UNDO.get_center(), touch)
		_draw_moves(game, moves, touch, Vector2(9, 7))
		_expect(game.draft.strokes.size() == moves.size(), "all strokes snap on board %d" % (i + 1))
		if i == 0:
			_click(Paper.UNDO.get_center(), touch)
			_expect(game.draft.strokes.is_empty(), "toolbar undo restores the starting board")
			_drag(_point(game, "lp"), _point(game, "rp"), touch)
			var saved: Array = game.draft.strokes.duplicate(true)
			_drag(_point(game, "l"), Vector2(320, 320), touch)
			_expect(game.draft.strokes == saved, "a failed gesture preserves prior work")
		_click(Paper.CHECK.get_center(), touch)
		_expect(game.solved and game.completed[i], "board %d accepts the submitted diagram" % (i + 1))
		if i == 0:
			_click(Paper.CHECK.get_center(), touch)
			_expect(game.level == 2 and game.replay == null, "checking again skips replay and optional practice")
		else:
			await create_timer(game.advance_in + 0.08).timeout

	await _later_playthrough(game, solutions)
	_click(Paper.chapter_rect(2).get_center(), true)
	var weak_ids: Array = Chapters.IDS[2]
	_click(Paper.step_rect(weak_ids.find("w-radiate"), weak_ids.size()).get_center(), true)
	_expect(game.draft.board.id == "w-radiate", "the Weak radiation board has its own progress marker")
	_click(Paper.chapter_rect(0).get_center(), true)
	_click(Paper.step_rect(opening_count - 1, opening_count).get_center(), true)
	_expect(game.draft.board.id == "o-p3", "the last opening practice board has its own progress marker")
	_click(Paper.step_rect(0, opening_count).get_center(), true)
	_expect(game.level == 0 and not game.solved and game.draft.strokes.is_empty(),
		"completed boards can be replayed through the progress markers")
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
	_expect(boards.size() == 67, "the expanded campaign has 67 boards")
	var by_id := {}
	for board in boards:
		by_id[board.id] = board
	_expect(by_id.size() == boards.size(), "campaign IDs are unique")
	var fixtures := Moves.solutions()
	_expect(fixtures.size() == boards.size() and by_id.keys().all(func(id: String): return fixtures.has(id)),
		"every shipped ID has an input fixture")
	for i in range(Chapters.IDS[0].size(), boards.size()):
		_expect(not Diagram.new(boards[i]).analysis.valid, "later board %d starts unsolved" % (i + 1))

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
	flip.add("tlp", "b", B.SOLID)
	flip.add("blp", "a", B.SOLID)
	_expect(flip.add("a", "b", B.WAVE) and flip.add("c", "pp", B.WAVE) and flip.analysis.valid,
		"crossed routing is accepted without a junction at the crossing")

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
	_expect(by_id["w-muon"].nodes.lowerl.kind == B.TRIANGLE and by_id["w-muon"].tools == [B.WAVE, B.SOLID],
		"the muon is introduced by completing its rail as well as the bridge")

	var z_bridge := Diagram.new(by_id["w-sideways"])
	_expect(z_bridge.board.fixed.has(["a", "z", P.Z]), "the neutral bridge is visibly started")
	_expect(z_bridge.add("z", "b", B.WAVE) and z_bridge.analysis.connected and not z_bridge.analysis.valid,
		"connectivity allows Check but a mismatched continuation is rejected")
	z_bridge.undo()
	_expect(z_bridge.add("z", "b", P.Z) and z_bridge.analysis.valid,
		"continuing the fixed stepped wave completes the diagram")

	var swap := Diagram.new(by_id["c-swap"])
	_expect(swap.add("bottom", "top", "rg") and not swap.analysis.valid,
		"color-flow direction matters")
	var fork := Diagram.new(by_id["c-fork"])
	_expect(fork.add("a", "b", "gb") and not fork.analysis.valid,
		"two individually valid forks cannot exchange the wrong color pair")

	var pilot := Diagram.new(by_id["f-pilot"])
	_expect(pilot.add("top", "toprp", P.BOTTOM) and not pilot.analysis.valid,
		"the pilot checks outgoing flavor as well as charge category")
	var mixed_generation: Dictionary = by_id["f-pilot"].duplicate(true)
	mixed_generation.nodes.topr.kind = P.BOTTOM
	for edge: Array in mixed_generation.fixed:
		if edge[1] == "topr":
			edge[2] = P.BOTTOM
	pilot = Diagram.new(mixed_generation)
	_expect(pilot.add("top", "toprp", P.BOTTOM) and pilot.analysis.valid,
		"the pilot's authored target does not impose a universal same-generation W rule")


func _practice_levels() -> void:
	var boards := {}
	for board: Dictionary in Chapters.all():
		boards[board.id] = board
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
	var fork := Diagram.new(boards["s-p2"])
	fork.add("l1p", "", P.CURL, Vector2(555, 350))
	for id in ["l2p", "r1p", "r2p"]:
		fork.add("@0", id, P.CURL)
	_expect(not fork.add("@0", "r3p", P.CURL) and not fork.analysis.valid, "the open gluon tree rejects a five-way pileup")
	var choices := Diagram.new(boards["w-p2"])
	choices.add("t0", "m0", B.WAVE)
	choices.add("m1", "b0", P.Z)
	_expect(choices.analysis.connected and not choices.analysis.valid, "a photon cannot link the neutrino rail")
	var tag := Diagram.new(boards["c-p2"])
	_expect(tag.add("q", "g", "rg") and tag.add("anti", "b", "qg") and not tag.analysis.valid,
		"the missing antiquark is not green like the branch exit")
	var flavor := Diagram.new(boards["f-p2"])
	_expect(flavor.add("t", "trp", P.STRANGE) and not flavor.analysis.valid,
		"the missing down quark is not a second-generation strange quark")
	var pack := Pack.decode(Pack.encode(Chapters.all()), Chapters.all())
	_expect(pack.has("levels") and pack.levels.size() == 67 and pack.levels["s-p2"].free_four_way
		and pack.levels["f-p2"].tools.has(P.DOWN), "all practice boards round-trip through the editor")

	var game = Game.instantiate()
	game.save_path = ""
	root.add_child(game)
	var ids: Array = game.boards.map(func(b: Dictionary): return b.id)
	var resume: int = ids.find("w-first-dash")
	for i in resume:
		game.completed[i] = not game.boards[i].get("practice", false)
	_expect(game._resume_level() == resume and game._unlocked(ids.find("o-p1")),
		"existing clears resume at the old frontier and leave inserted practice available")
	game.free()


func _review_changes() -> void:
	var boards := {}
	for board: Dictionary in Chapters.all():
		boards[board.id] = board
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

	var tag := Diagram.new(boards["c-p2"])
	_expect(tag.add("anti", "b", "qr") and not tag.analysis.valid and tag.add("q", "g", "rg")
		and tag.analysis.valid, "backward color inference requires a tag and an emission")
	_expect(tag.stroke_kind(1) == B.SOLID and tag.stroke_kind(1, true) == "qr",
		"the replay reveals the inferred red parent without printing the answer on the starting diagram")
	for move in [["q", "f", "bg"], ["q", "f", "rb"], ["f", "q", "bg"]]:
		var branch := Diagram.new(boards["c-backward"])
		_expect(branch.add(move[0], move[1], move[2]) and branch.analysis.valid == (move[0] == "f"),
			"the new color branch uses the reversed green–blue gesture")
	var radiation := Diagram.new(boards["w-radiate"])
	_expect(radiation.add("prp", "c", B.WAVE) and not radiation.analysis.valid and radiation.add("c", "b", P.W)
		and radiation.analysis.valid, "radiating from W now needs a second segment")

	for other_side: bool in [false, true]:
		for kind: String in [B.WAVE, P.Z]:
			var neighbors := Diagram.new(boards["w-p2"])
			neighbors.add("t0", "m1" if other_side else "m0", P.Z)
			neighbors.add("m0" if other_side else "m1", "b0", kind)
			var shown := neighbors.companion()
			_expect(neighbors.analysis.valid and shown.has("draft") and shown.draft.analysis.valid
				and shown.draft.edges[shown.edge][2] == (P.Z if kind == B.WAVE else B.WAVE)
				and neighbors.strokes[1][2] == kind and shown.draft.strokes[0] == neighbors.strokes[0],
				"the companion swaps only the charged-side bridge, without changing the submitted diagram")
	var flex := Diagram.new(boards["s-p2"])
	flex.add("l1p", "", P.CURL, Vector2(425, 348))
	flex.add("@0", "l2p", P.CURL)
	_expect(not flex.analysis.flexible_ready.has("@0"), "the two-leg flexible ring remains unfinished")
	flex.add("@0", "r1p", P.CURL)
	_expect(flex.analysis.flexible_ready.has("@0") and flex.can_attach("@0") and not flex.analysis.valid,
		"a three-leg flexible ring is locally complete before the whole diagram is finished")
	flex.add("@0", "r2p", P.CURL)
	_expect(not flex.can_attach("@0"), "the marked fourth slot closes after a fourth leg")

	var game = Game.instantiate()
	game.save_path = ""
	root.add_child(game)
	var ids: Array = game.boards.map(func(b: Dictionary): return b.id)
	var index: int = ids.find("w-p2")
	game._open(index)
	game.draft.add("t0", "m0", P.Z)
	game.draft.add("m1", "b0", B.WAVE)
	game._submit()
	_expect(game.advance_in > game.replay.play_time and not game.comparison.is_empty(),
		"a successful comparison board has time to show its alternate")
	game._process(game.replay.play_time + 0.15)
	_expect(game.level == index and game.advance_in > 0.0, "the replay stays on the board during its companion")
	game._submit()
	_expect(game.level == index + 1 and game.comparison.is_empty(),
		"Check skips the companion and advances normally")
	var optional: int = ids.find("f-p2")
	for i in optional:
		game.completed[i] = true
	_expect(game._resume_level() == optional + 1 and game._unlocked(optional)
		and game._unlocked(optional + 1), "the flavor rehearsal is available but does not block resume")
	game.free()


func _interaction_review() -> void:
	var game = Game.instantiate()
	game.save_path = ""
	root.add_child(game)
	var ids: Array = game.boards.map(func(b: Dictionary): return b.id)
	_click(_point(game, "lp"), true)
	_expect(game.aiming and game.source == "lp" and game.draft.strokes.is_empty(),
		"a tap selects a source without drawing")
	_click(_point(game, "rp"), true)
	_expect(not game.aiming and game.draft.analysis.valid, "a second tap draws to an existing tip")

	game._open(ids.find("o-second-dot"))
	var empty := Vector2(720, 355)
	_click(_point(game, "rtp"), true)
	_click(empty, true)
	_expect(game.draft.nodes.has("@0") and game.draft.nodes["@0"].at == empty,
		"touch can deliberately place a ring with two taps")

	var loop_index: int = ids.find("o-p3")
	var blank: Dictionary = game.boards[loop_index].duplicate(true)
	blank.free_junctions = 4
	blank.nodes.erase("a")
	B.node(blank, "tlp", 268, 225, B.PORT)
	blank.fixed[0][1] = "tlp"
	game._start(blank)
	_draw_moves(game, [["tlp", "trp", B.WAVE]], true)
	var on_ink := Vector2(560, 225)
	game._press(_point(game, "blp"), 2)
	game._move(on_ink)
	_expect(game._drop_on_ink(), "the preview distinguishes a drop on a stroke from a junction")
	game._release(on_ink, 2)
	_expect(game.draft.strokes.size() == 1 and not game.feedback.is_empty() and not game.draft.nodes.has("@1"),
		"a drop on an existing line cannot create a false junction")
	_draw_moves(game, [["blp", "brp", B.WAVE]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.feedback.begins_with("2 separate pieces") and game.draft.analysis.mismatches.is_empty()
		and game.pieces.size() == 2 and game.draft.strokes.size() == 2,
		"straight photon rows are accepted as strokes and explained as two separate pieces")
	game._start(blank)
	_draw_moves(game, [["tlp", "brp", B.WAVE], ["blp", "trp"]], false)
	_click(Paper.CHECK.get_center(), false)
	_expect(game.pieces.size() == 2, "crossed lines remain separate without an actual junction")
	_click(Paper.UNDO.get_center(), false)
	_expect(game.feedback.is_empty() and game.pieces.is_empty(), "editing clears the prior diagnosis")

	game._start(blank)
	_draw_moves(game, [["tlp", Vector2(406, 238), B.SOLID], ["blp", Vector2(406, 462)],
		["trp", Vector2(714, 238)], ["brp", Vector2(714, 462)],
		["@0", "@1", B.WAVE], ["@1", "@3", B.SOLID], ["@3", "@2", B.WAVE], ["@2", "@0", B.SOLID]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.draft.analysis.connected and game.draft.analysis.mismatches == ["blp", "trp", "brp", "tlp"]
		and game.feedback.begins_with("At a loose tip"),
		"a wrong continuation marks its tip rather than the legal junction next to it")

	game._open(ids.find("a-p3"))
	_draw_moves(game, [["tlp", "trp", B.SOLID], ["brp", "blp"]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.pieces.size() == 2 and game.draft.analysis.mismatches.is_empty(),
		"two locally valid directed rails receive the same connectivity feedback")
	game._open(ids.find("s-p2"))
	_draw_moves(game, [["l1p", "l2p", P.CURL], ["r1p", Vector2(709, 346)],
		["r2p", "@1"], ["r3p", "@1"]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.pieces.size() == 2 and game.draft.analysis.flexible_ready.has("@1"),
		"the completed flexible fork and separate curl receive connectivity feedback")

	for id: String in ["c-tag", "c-p2"]:
		game._open(ids.find(id))
		var at := _point(game, game.draft.board.tag[0])
		var colors: Array = game._tag_colors()
		var color := "qb" if id == "c-tag" else "qr"
		_click(at, true)
		_expect(game.tag_picker and game.draft.strokes.is_empty(), "tapping the blank opens its color swatches")
		_click(Paper.tag_rect(at, colors.find(color), colors.size()).get_center(), true)
		_expect(not game.tag_picker and game.draft.strokes.size() == 1 and game.draft.strokes[0][2] == color,
			"a local swatch actually tags the tapped terminal")
		if id == "c-p2":
			_expect(not game.draft.analysis.valid, "choosing the tag does not solve the separate emission")
			_draw_moves(game, [["q", "g", "rg"]], true)
		_expect(game.draft.analysis.valid, "the local chooser supports the intended diagram")
	game.free()


func _revision_controls() -> void:
	var game = Game.instantiate()
	game.save_path = ""
	root.add_child(game)
	var ids: Array = game.boards.map(func(b: Dictionary): return b.id)
	game._open(ids.find("o-second-dot"))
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
	_click(Paper.tool_rect(game.draft.board.tools.find(B.WAVE), game.draft.board.tools.size()).get_center(), true)
	_expect(game.draft.analysis.valid and game.draft.strokes.slice(1) == branches and game.draft.nodes.has("@0"),
		"replacing the early stroke preserves both later branches and the junction")
	_click(Paper.UNDO.get_center(), true)
	_expect(not game.draft.analysis.valid and game.draft.strokes[0][2] == B.SOLID and game.draft.strokes.slice(1) == branches,
		"Undo rolls back the replacement rather than discarding a branch")
	_click(bridge_at, true)
	_click(Paper.stroke_action_rect(bridge_at, 0, false).get_center(), true)
	_expect(game.draft.strokes == branches and game.draft.nodes.has("@0"),
		"removing an early stroke keeps a junction with other attachments")
	_click(Paper.UNDO.get_center(), true)
	_expect(game.draft.strokes.size() == 3 and game.draft.strokes.slice(1) == branches,
		"Undo restores the removed stroke in its original order")
	var solo := Diagram.new(game.draft.board)
	solo.add("left", "", B.WAVE, Vector2(720, 355))
	solo.remove(0)
	_expect(not solo.nodes.has("@0") and solo.strokes.is_empty() and solo.can_undo(),
		"removing the only attachment releases the placed ring and can still be undone")
	solo.undo()
	_expect(solo.nodes.has("@0") and solo.strokes.size() == 1, "Undo restores the released ring")

	game._open(ids.find("a-repair"))
	_draw_moves(game, [["b", "brp", B.SOLID]], true)
	var directed_at := _point(game, "b").lerp(_point(game, "brp"), 0.5)
	_click(directed_at, true)
	_expect(game.selected_stroke == 0 and game.draft.can_reverse(0), "a directed stroke offers Reverse")
	_click(Paper.stroke_action_rect(directed_at, 1, true).get_center(), true)
	_expect(game.draft.analysis.valid and game.draft.strokes[0].slice(0, 2) == ["brp", "b"],
		"Reverse flips only the selected arrow without redrawing it")

	game._open(ids.find("c-p2"))
	var at := _point(game, "anti")
	var colors: Array = game._tag_colors()
	_click(at + Paper.TAG_BADGE, true)
	_click(Paper.tag_rect(at, colors.find("qg"), colors.size()).get_center(), true)
	_draw_moves(game, [["q", "g", "rg"]], true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.draft.analysis.connected and game.draft.analysis.mismatches.is_empty()
		and game.conflict.get("sites", []) == ["b", "q"] and game.conflict.get("edges", []) == [1]
		and game.feedback.contains("different colors"), "Level 56 marks the exact shared color conflict")
	_click(at, true)
	_expect(game.tag_picker and game._status().begins_with("Change"), "a colored terminal reopens its swatches")
	_click(Paper.tag_rect(at, colors.find("qr"), colors.size()).get_center(), true)
	_expect(game.draft.analysis.valid and game.draft.strokes == [["anti", "b", "qr"], ["q", "g", "rg"]]
		and game.conflict.is_empty(), "retagging in place resolves the conflict without discarding the emission")
	_click(Paper.UNDO.get_center(), true)
	_expect(game.draft.strokes == [["anti", "b", "qg"], ["q", "g", "rg"]],
		"Undo after recoloring restores the former tag and leaves the other stroke alone")
	_click(at, true)
	_click(Paper.tag_rect(at, colors.find("qr"), colors.size()).get_center(), true)
	_click(Paper.CHECK.get_center(), true)
	_expect(game.solved and game._status() == "Solved" and game.advance_in > 0.0,
		"a clear keeps its animation and shows an explicit success and next action")
	game.free()


func _progression_contrasts() -> void:
	var boards := {}
	for board: Dictionary in Chapters.all():
		boards[board.id] = board
	for spec: Array in [
		["o-electron", "j", "r", B.SOLID],
		["o-solid", "left", "right", B.SOLID],
		["w-dashed", "lp", "rp", P.DASH],
		["w-first-dash", "nrp", "b", P.DASH],
		["w-swap", "top", "bottom", P.W],
		["w-neutral", "top", "bottom", P.Z],
		["s-rail", "top", "bottom", P.CURL],
		["c-fork-example", "known", "b", "rb"],
		["c-retag", "rb", "b", "qr"],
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
	_expect(Pack.decode(Pack.encode([hint]), Chapters.all()).has("error"), "placement cues stay inside the board")

	var arrow := Diagram.new(boards["a-arrow"])
	_expect(arrow.add("rp", "lp", B.SOLID) and not arrow.analysis.valid, "the plain arrow gap isolates drag direction")
	var same_side := Diagram.new(boards["a-diagonals"])
	same_side.add("tlp", "a", B.SOLID)
	same_side.add("b", "blp", B.SOLID)
	var diagonal := Diagram.new(boards["a-diagonals"])
	_expect(same_side.analysis.connected and not same_side.analysis.valid
		and diagonal.add("tlp", "b", B.SOLID) and diagonal.add("a", "blp", B.SOLID) and diagonal.analysis.valid,
		"opposite flow forces the two diagonal routes without a geometry rule")
	_expect(Geometry2D.segment_intersects_segment(diagonal.nodes.tlp.at, diagonal.nodes.b.at,
		diagonal.nodes.a.at, diagonal.nodes.blp.at) != null, "the legal diagonals truly cross")

	var swapped := Diagram.new(boards["w-radiation-choice"])
	_expect(swapped.add("zrp", "c", P.Z) and swapped.add("prp", "d", B.WAVE)
		and swapped.analysis.connected and not swapped.analysis.valid, "the photon can't attach to the neutrino site")
	var mixed := Diagram.new(boards["s-mixed"])
	_expect(mixed.add("g1p", "d", P.CURL) and mixed.add("php", "c", B.WAVE)
		and mixed.analysis.connected and not mixed.analysis.valid, "the curl can't attach to the electron site")
	var branch := Diagram.new(boards["s-branch"])
	_expect(branch.add("c", "f", P.CURL) and not branch.analysis.valid
		and branch.add("f", "g2p", P.CURL) and branch.analysis.valid, "the branch still needs its second arm")


func _poem_progress() -> void:
	var path := "user://verify-poem-%d.cfg" % Time.get_ticks_msec()
	var game := Game.instantiate()
	game.save_path = path
	root.add_child(game)
	_expect(game.poem.revealed == 1 and game.poem.poetry.get_child(0).text == game.poem.sections[0],
		"the first level reveals the first stanza with its line breaks")
	game._open(2)
	_expect(game.poem.revealed == 2, "skipping an optional board reveals one stanza")
	_expect(game.poem.instant or game.poem.poetry.get_child(1).modulate.a == 0.0,
		"a newly revealed stanza starts transparent")
	game._open(0)
	_expect(game.poem.revealed == 2, "revisiting an earlier level keeps the revealed poem")
	game.free()
	game = Game.instantiate()
	game.save_path = path
	root.add_child(game)
	_expect(game.poem.revealed == 2 and game.poem.poetry.get_child(1).modulate.a == 1.0,
		"already read stanzas are restored without another fade")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _save_roundtrip() -> void:
	var path := "user://verify-campaign-%d.cfg" % Time.get_ticks_usec()
	var first := Game.instantiate()
	first.save_path = path
	root.add_child(first)
	first.draft.add("lp", "rp", B.SOLID)
	first._submit()
	first.free()

	var resumed := Game.instantiate()
	resumed.save_path = path
	root.add_child(resumed)
	_expect(resumed.level == 2 and resumed.completed[0] and resumed._unlocked(1),
		"reload at the first required unsolved board, with warm-up still available")
	resumed.free()

	var old := ConfigFile.new()
	var flags: Array = []
	flags.resize(31)
	flags.fill(false)
	for index: int in [0, 1, 2, 3, 4, 11]:
		flags[index] = true
	old.set_value("campaign", "completed", flags)
	old.save(path)
	resumed = Game.instantiate()
	resumed.save_path = path
	root.add_child(resumed)
	_expect(resumed.level == 0 and resumed.completed.count(true) == 3,
		"legacy progress reopens the new opening without inheriting revised or retired puzzles")
	var ids: Array = resumed.boards.map(func(board: Dictionary): return board.id)
	_expect(["o-bridge", "o-loop", "w-muon"].all(func(id: String): return resumed.completed[ids.find(id)]),
		"the familiar bridge, loop, and moved muon bridge retain their clears")
	resumed.free()
	DirAccess.remove_absolute(path)


func _debug_controls() -> void:
	var path := "user://verify-debug-%d.cfg" % Time.get_ticks_usec()
	var game := Game.instantiate()
	game.save_path = path
	game.debug_tools = true
	root.add_child(game)
	_expect(not game.show_hints and game._startup_level(PackedStringArray(["level=26"])) == 25,
		"the default is wordless and a debug link can open Weak without a save")
	_click(Paper.DEBUG_SKIP.get_center(), true)
	_expect(game.level == 1 and not game.completed[0], "debug skip advances without solving the skipped board")
	game.draft.add("lp", "rp", B.WAVE)
	game._submit()
	_expect(game.solved and not FileAccess.file_exists(path), "debug play doesn't write progress")
	_click(Paper.chapter_rect(3).get_center(), true)
	_expect(game.level == 39 and not FileAccess.file_exists(path), "debug can jump straight to Strong without unlocking it")
	game._open(game.boards.size() - 1)
	_click(Paper.DEBUG_SKIP.get_center(), true)
	_expect(game.level == game.boards.size() - 1, "debug skip stops at the last board")
	game.free()

	game = Game.instantiate()
	game.save_path = ""
	root.add_child(game)
	_expect(game._startup_level(PackedStringArray(["level=50"])) == 0, "level links cannot bypass normal progression")
	_click(Paper.chapter_rect(4).get_center(), true)
	_expect(game.level == 0, "the visible locked chapter badge does not skip the campaign")
	_click(Paper.DEBUG_SKIP.get_center(), true)
	_expect(game.level == 0, "normal play has no debug hit target")
	game.free()


func _later_playthrough(game, solutions: Dictionary) -> void:
	for number in range(game.chapter_starts[1], game.boards.size()):
		if game.boards[number].get("optional", false):
			_expect(game.level > number and game._unlocked(number),
				"the campaign skips optional rehearsal without locking it")
			var chapter: int = game.boards[number].chapter
			_click(Paper.step_rect(number - game.chapter_starts[chapter], Chapters.IDS[chapter].size()).get_center(), true)
		_expect(game.level == number, "campaign advances to board %d" % (number + 1))
		if game.level != number:
			return
		var moves: Array = solutions[game.draft.board.id]
		var touch := number % 2 == 0
		if game.draft.board.id == "a-flip":
			_draw_moves(game, moves.slice(0, 3), touch)
			_click(Paper.CHECK.get_center(), touch)
			var loose_photon: bool = game.pieces.any(func(piece: Array) -> bool: return piece.size() == 2 and "p" in piece)
			_expect(not game.solved and game.rejected and loose_photon,
				"wordless Check marks the detached photon even after the old solution is drawn")
			for j in 3:
				_click(Paper.UNDO.get_center(), touch)
			_draw_moves(game, [["a", "tlp", B.SOLID], ["blp", "b"], ["a", "b", B.WAVE], ["c", "pp"]], touch)
			_click(Paper.CHECK.get_center(), touch)
			_expect(not game.solved and game.flash > 0.0 and game.draft.strokes.size() == 4,
				"wrong flow on a connected draft gets the ordinary Check feedback and stays drawn")
			for j in 4:
				_click(Paper.UNDO.get_center(), touch)
		_draw_moves(game, moves, touch)
		_click(Paper.CHECK.get_center(), touch)
		_expect(game.solved, "board %d accepts its intended drawing" % (number + 1))
		if game.draft.board.id == "a-bridge":
			await create_timer(game.advance_in + 0.08).timeout
			_expect(game.level == number + 2, "the first Antiparticles bridge clear skips the photon rehearsal")
			var crossing_ids: Array = Chapters.IDS[1]
			_click(Paper.step_rect(crossing_ids.find("a-bridge"), crossing_ids.size()).get_center(), touch)
			_expect(game.level == number, "a completed Antiparticles board can be replayed")
			_draw_moves(game, moves, touch)
			_click(Paper.CHECK.get_center(), touch)
			_expect(game.solved and game.advance_in > 0,
				"replaying the Antiparticles bridge still advances")
		if game.draft.board.id == "a-electron-pair":
			_expect(game.completed[number] and game.draft.strokes.size() == 2,
				"pair production requires a photon and a directed matter leg")
		_expect(game.completed[number], "board %d unlocks the next step" % (number + 1))
		if number + 1 < game.boards.size():
			await create_timer(game.advance_in + 0.08).timeout
	_expect(game.completed.count(true) == game.boards.size(), "the full campaign and pilot can be completed")


func _draw_moves(game, moves: Array, touch: bool, snap_offset := Vector2.ZERO) -> void:
	for move: Array in moves:
		if move.size() == 3:
			var index: int = game.draft.board.tools.find(move[2])
			_click(Paper.tool_rect(index, game.draft.board.tools.size()).get_center(), touch)
		var start := _point(game, move[0])
		if move[1] == null:
			_click(start, touch)
		else:
			var target: Vector2 = move[1] if move[1] is Vector2 else _point(game, move[1]) + snap_offset
			_drag(start, target, touch)


func _point(game, id: String) -> Vector2:
	return game.draft.nodes[id].at


func _click(at: Vector2, touch: bool) -> void:
	_button(at, true, touch)
	_button(at, false, touch)


func _drag(from: Vector2, to: Vector2, touch: bool) -> void:
	_button(from, true, touch)
	if touch:
		var motion := InputEventScreenDrag.new()
		motion.index = 2
		motion.position = to + Vector2(PoemSidebar.WIDTH, 0)
		root.push_input(motion, true)
	else:
		var motion := InputEventMouseMotion.new()
		motion.position = to + Vector2(PoemSidebar.WIDTH, 0)
		root.push_input(motion, true)
	_button(to, false, touch)


func _button(at: Vector2, pressed: bool, touch: bool) -> void:
	at += Vector2(PoemSidebar.WIDTH, 0)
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
