extends SceneTree
## Requires a rendering device. Run with --fixed-fps 30 to make updates repeatable.

const Chamber := preload("res://src/game/cloud_chamber.gd")
const Game := preload("res://src/scenes/main.tscn")
const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Diagram := preload("res://src/game/diagram.gd")
const Slots := Diagram.Slots
const Chapters := preload("res://src/game/chapters.gd")
const Replay := preload("res://src/game/solution_replay.gd")
const Type := preload("res://src/game/document_type.gd")
const FigureNote := preload("res://src/game/figure_note.gd")
const Paper := preload("res://src/game/paper.gd")
const Palette := preload("res://src/game/palette.gd")
const Model := preload("res://src/spatial/model.gd")
var failures := 0


class TextProbe extends Node2D:
	var text: Chamber.Lettering
	var value := ""
	var note := FigureNote.new("o-photon-stub")
	var progress := 0.7

	func _draw() -> void:
		text.begin_draw()
		text.line("probe", Type.mono, Vector2(-145, -60), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color.WHITE)
		note.draw(text, Rect2(-440, 0, 880, 140), Color.WHITE, Color.WHITE, progress)


func _initialize() -> void:
	_run.call_deferred()


func _chamber() -> Chamber:
	var chamber := Chamber.new()
	chamber.rng.seed = 42
	chamber.next_track = INF
	chamber.density_width = 512
	root.add_child(chamber)
	chamber.resize(Vector2(900, 480))
	return chamber


func _pixels(pair: Array[SubViewport], front: int) -> PackedByteArray:
	return pair[front].get_texture().get_image().get_data()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)


func _branches(drops: Chamber.Tracks) -> int:
	var branches := 0
	for i in drops.count:
		if drops.get_instance_color(i).g == 0.0:
			branches += 1
	return branches


func _profiles(chamber: Chamber) -> void:
	var drops := chamber._drops
	for kind: String in [B.CIRCLE, B.TRIANGLE, B.WAVE, "qr", P.CURL]:
		drops.particle(kind, Vector2.ZERO, 1.0)
		var first := drops.get_instance_transform_2d(0).origin
		var branches: int = {B.WAVE: 2, "qr": 3, P.CURL: 4}.get(kind, 1)
		_expect(_branches(drops) == branches, "%s emits the expected number of trails" % kind)
		_expect(first.length() > 20.0 if kind == B.WAVE else first.length() < 5.0,
			"only the photon travels a gap before its pair appears")

	var sectors := {}
	for i in 96:
		drops.particle(B.TRIANGLE, Vector2.ZERO, 1.0)
		var end := drops.get_instance_transform_2d(drops.count - 1).origin
		sectors[floori((end.angle() + PI) * 8.0 / TAU)] = true
	_expect(sectors.size() == 8, "a single diagram endpoint can emit into all eight octants")

	var arc := Diagram.new(Chapters.all()[11])
	arc.add("a", "b", B.SOLID)
	var replay := Replay.new(arc)
	var track: Replay.Track = replay.tracks.filter(func(t: Replay.Track) -> bool: return t.kind == B.SOLID)[0]
	var middle := lerpf(track.begin, track.end, 0.5)
	drops.count = 0
	drops.append_wakes(replay, middle, middle + 0.01, Vector2.ZERO, 1.0)
	_expect(drops.count > 0 and drops.get_instance_transform_2d(0).origin.distance_to(track.at(0.5)) < 10,
		"the replay deposits on the curved path through the middle of the arc")


func _check_letters(control: Chamber, ink: Chamber) -> void:
	var plain := control.density[control.front].get_texture().get_image()
	var actual := ink.density[ink.front].get_texture().get_image()
	var digit := false
	var caption := false
	var repeated := false
	for y in actual.get_height():
		for x in actual.get_width():
			if actual.get_pixel(x, y).r - plain.get_pixel(x, y).r < 0.02:
				continue
			if y < actual.get_height() / 2:
				digit = true
				if absf(x - actual.get_width() * 0.5) > 15:
					repeated = true
			elif y < actual.get_height() * 0.68:
				caption = true
			else:
				repeated = true
	_expect(digit and caption, "new font ink and the changed LaTeX caption reach the density field")
	_expect(not repeated, "unchanged letters and the shared equation stay quiet")


func _source_motion(fixed: Chamber, moving: Chamber) -> void:
	# Refill directly from the source to isolate it from airflow and old density.
	fixed.mist_evolution_speed = 0.0
	moving.mist_evolution_speed = 0.0
	for i in 2:
		fixed._reset = true
		moving._reset = true
		await process_frame
		await RenderingServer.frame_post_draw
		var same := _pixels(fixed.density, fixed.front) == _pixels(moving.density, moving.front)
		_expect(same == (i == 0), "moving the sampling windows changes the replenishing mist independently of airflow")
		moving.mist_evolution_speed = 1.0


func _expect_ink(game: Node2D, points: Dictionary, expected: Array, action: String, radius := 7) -> void:
	# Only new deposits write green. Red may still contain an earlier impression.
	await RenderingServer.frame_post_draw
	var chamber: Chamber = game.chamber
	var field := chamber.density[chamber.front].get_texture().get_image()
	var scale := Vector2(field.get_size()) / chamber.fog.size
	var found := []
	for key in points:
		var pixel := Vector2i(game.to_global(points[key]) * scale)
		var sample := field.get_region(Rect2i(pixel, Vector2i.ONE).grow(radius)).get_data()
		for offset in range(1, sample.size(), 4):
			if sample[offset] > 0:
				found.append(key)
				break
	_expect(found == expected, "%s expected fresh ink at %s, got %s" % [action, expected, found])
	await process_frame


func _diagram_impressions() -> void:
	var game := Game.instantiate()
	game.get_node("Music").autoplay = false
	game._options = PackedStringArray(["--no-typeout"])
	root.add_child(game)
	game._open(game.chapter_starts[2])
	game.set_process(false)
	game.chamber.text_condensation_strength = 0.0
	game.chamber.next_track = INF
	game.chamber._next_diagram = INF
	var nodes: Dictionary = game.draft.nodes
	var points := {
		"boson": nodes.a.at.lerp(nodes.w.at, 0.5),
		"fixed": nodes.e.at.lerp(nodes.a.at, 0.36),
		"terminal": nodes.e.at,
		"junction": nodes.a.at,
	}
	var outline := points.keys()
	# Only the outgoing cloud should reach this far beyond the upper rail.
	points["halo"] = points.fixed + Vector2.UP * 24.0
	await process_frame
	await _expect_ink(game, points, [], "opening a board")
	var chamber: Chamber = game.chamber
	var wisp := chamber._button_wisps[chamber.front]
	_expect(wisp.visible and wisp.color.a > 0.0, "Check feeds a small amount of vapor into the mist each step")
	var shift: Vector2 = game.diagram_offset
	var edit_ink := _edit_control_points(game._palette)
	var editing := points.duplicate()
	for key in editing:
		editing[key] += shift
	game._press(nodes.a.at + shift, game.MOUSE)
	game._move(nodes.w.at + shift)
	await _expect_ink(game, editing, [], "preview")
	game._release(Vector2.ZERO, game.MOUSE)
	await _expect_ink(game, editing, [], "rejected drop")
	game._press(nodes.a.at + shift, game.MOUSE)
	game._release(nodes.w.at + shift, game.MOUSE)
	await _expect_ink(game, editing, ["boson", "junction"], "mouse placement")
	game.queue_redraw()
	await _expect_ink(game, editing, [], "redraw")
	game._submit()
	editing.erase("halo")
	var acceptance_ink := editing.merged(edit_ink)
	await _expect_ink(game, acceptance_ink, acceptance_ink.keys(), "acceptance vaporizes the edit controls with the sketch")
	_expect(game.chamber._diagram_mask.dispersing and game.diagram_offset == shift,
		"the joint burst happens before the diagram moves")
	game._process(game.SOLVE_PAUSE + 0.01)
	await _expect_ink(game, edit_ink, [], "the slide does not stamp the controls again")
	game.session.replay_elapsed = game._play_time() - 0.01
	game._process(0.02)
	await _expect_ink(game, points, outline, "full brightness after replay")
	await _expect_ink(game, points, [], "next step after replay")

	game._start(game.draft.board)
	game._press(nodes.a.at + shift, 2)
	game._release(nodes.w.at + shift, 2)
	await _expect_ink(game, editing, ["boson", "junction"], "touch placement")
	game._submit()
	game._submit()
	await _expect_ink(game, acceptance_ink, acceptance_ink.keys(), "skipping the replay still leaves the acceptance burst")
	await _expect_ink(game, points, outline, "skipping the replay")
	await _expect_ink(game, points, [], "next step after skipping")
	game._submit()
	_expect(game.draft.nodes == nodes and not game.poem.visible,
		"the outgoing diagram stays on-screen during the dissolve")
	var cloud := points.keys()
	points["level number"] = Vector2(104, 69)
	cloud.append("level number")
	await _expect_ink(game, points, cloud, "the level number dissolves with the outgoing page")
	_expect(game.chamber._diagram_mask.dispersing, "the departing diagram stirs the surrounding air")
	await _expect_ink(game, points, [], "next step after advancing")
	_expect(not game.chamber._diagram_mask.dispersing, "the dispersal impulse lasts for one step")
	points.erase("level number")
	game._process(game.BookFlight.ARRIVAL)
	await _expect_ink(game, {"book": Paper.BOOK.get_center()}, ["book"], "the book releases vapor on arrival")
	await _expect_ink(game, {"book": Paper.BOOK.get_center()}, [], "the arrival burst fires only once")
	game.chamber.text_condensation_strength = 0.75
	game._process(game.PAGE_DISSOLVE - game.BookFlight.ARRIVAL)
	await process_frame
	await RenderingServer.frame_post_draw
	_expect(game.poem.visible and game.poem.revealed == 1, "the poem opens with the text already revealed")
	var vapor := chamber._material(chamber.density[chamber.front])
	_expect(is_equal_approx(vapor.get_shader_parameter("half_life"), chamber.density_half_life * 0.85)
		and is_equal_approx(vapor.get_shader_parameter("ambient_scale"), 0.86),
		"the poem clears the previous burst faster and replenishes less mist")
	game._process(game.poem.next_delay)
	var printed := false
	for i in 5:
		await process_frame
		await RenderingServer.frame_post_draw
		printed = printed or game.chamber._text_layers[game.chamber.front].visible
	_expect(printed and game.poem.revealed == 2, "the new stanza deposits a wisp in the chamber")
	_expect(chamber._button_wisps[chamber.front].visible, "the poem's Next badge also emits vapor")
	await _poem_scrolling(game)
	game._submit()
	game._process(game.poem.fade_out_seconds)
	_expect(game.draft.board.id == "w-exchange" and not game.poem.visible, "continuing opens the next required puzzle")
	await process_frame
	await RenderingServer.frame_post_draw
	vapor = chamber._material(chamber.density[chamber.front])
	_expect(is_equal_approx(vapor.get_shader_parameter("half_life"), chamber.density_half_life)
		and is_equal_approx(vapor.get_shader_parameter("ambient_scale"), 1.0),
		"the next puzzle restores the normal mist settings")
	game._open(game.chapter_starts[2])
	await _expect_ink(game, points, [], "returning to a solved puzzle")
	game.chamber.advance_condensation_strength = 0.0
	game._submit()
	await _expect_ink(game, points, [], "disabled advance effect")
	game.queue_free()


func _edit_control_points(palette: Palette) -> Dictionary:
	var offset := palette.position
	return {
		"palette": palette.tab(palette.groups.keys()[0]).get_center() + offset,
		"eraser": Paper.ERASE.get_center() + offset,
		"trash": Paper.RESET.get_center(),
		"undo": Paper.UNDO.get_center(),
		"redo": Paper.REDO.get_center(),
	}


func _stanza_settings() -> void:
	const Poem := preload("res://src/game/poem_interlude.gd")
	var data := Poem.Content.read("poem")
	data.stanzas = [{"lines": ["A"]}, {"lines": ["B", "C"], "display": {
		"align": "right", "font": "roman", "font_size": 32, "line_spacing": 8,
		"delay_seconds": 1.25, "fade_in_seconds": 0.0, "vapor": false}},
		{"lines": ["D"], "display": {"align": "center"}}]
	var poem := Poem.new(data)
	var text := Chamber.Lettering.new()
	text.canvas = Node2D.new()
	root.add_child(text.canvas)
	poem.stanza_shown.connect(text.stanza)
	root.add_child(poem)
	_expect(poem.next_delay == 1.25, "the next stanza sets its reveal delay")
	poem.reveal(true)
	for i in 3:
		await process_frame
	var label: Label = poem.poetry.get_child(1)
	_expect(label.text == "B\nC" and label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT
		and label.get_theme_font("font") == Type.roman and label.get_theme_font_size("font_size") == 32
		and label.get_theme_constant("line_spacing") == 8 and label.modulate.a == 1.0
		and text.pending.is_empty(), "a stanza can change layout and appear without fading or vapor")
	_expect(poem.next_delay == data.defaults.delay_seconds, "the next stanza uses the default delay")
	poem.reveal(true)
	for i in 3:
		await process_frame
	_expect(not poem.has_next and text.pending.size() == 1 and poem.poetry.get_child(2).get_theme_font("font")
		== Type.italic, "centered ink emits vapor and prior overrides do not leak")
	poem.queue_free()
	text.canvas.queue_free()


func _poem_scrolling(game: Node2D) -> void:
	for i in 9:
		game.poem.reveal(false)
	await process_frame
	await RenderingServer.frame_post_draw
	var scroll: ScrollContainer = game.poem.scroll
	var tail := scroll.scroll_vertical
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.position = scroll.get_global_rect().get_center()
	wheel.pressed = true
	root.push_input(wheel, true)
	_expect(tail > 0 and scroll.scroll_vertical < tail, "the mouse wheel scrolls back through the poem history")
	var earlier := scroll.scroll_vertical
	var touch := InputEventScreenTouch.new()
	touch.position = wheel.position
	touch.index = 1
	touch.pressed = true
	root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.index = touch.index
	drag.relative = Vector2(0, 160)
	drag.position = touch.position + drag.relative
	root.push_input(drag, true)
	touch.pressed = false
	root.push_input(touch, true)
	_expect(scroll.scroll_vertical < earlier and game.poem.revealed == 11,
		"touch can read earlier stanzas in the same accumulated poem")


func _has_caption_pixels(frame: Image, game: Node2D) -> bool:
	return _has_light_pixels(frame, Rect2i(game.to_global(Paper.NOTE.position), Paper.NOTE.size))


func _has_light_pixels(frame: Image, area: Rect2i) -> bool:
	var data := frame.get_region(area).get_data()
	for i in range(0, data.size(), 4):
		if data[i] > 100:
			return true
	return false


func _replay_fade() -> void:
	# Use a uniform background to isolate opacity from the moving mist.
	var view := SubViewport.new()
	view.size = Vector2i(1560, 830)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var game := Game.instantiate()
	game.get_node("Music").autoplay = false
	game._options = PackedStringArray()
	view.add_child(game)
	game.chamber.fog.hide()
	game.set_process(false)
	game._open(game.chapter_starts[2])
	game.draft.add("w", "a", P.W)
	# Sample the white rims. Both interiors are hollow once connected.
	var rim := Vector2i(8, 0)
	var joint := Vector2i(game.to_global(game.draft.nodes.a.at)) + rim
	var terminal := Vector2i(game.to_global(game.draft.nodes.e.at)) + rim
	var eraser := Rect2i(game.to_global(Paper.ERASE.get_center() - Vector2(11, 11)), Vector2i(22, 22))
	var level_number := Rect2i(game.to_global(Vector2(87, 34)), Vector2i(65, 31))
	var retry := Rect2i(game.to_global(Paper.RETRY.position), Paper.RETRY.size)
	var editor_area := Rect2i(game.to_global(Paper.EDITOR.position), Paper.EDITOR.size)
	var palette_space := Vector2i(game.to_global(Paper.PALETTE_ROW.position + Vector2(12, 10)))
	var shift := Vector2i(game.diagram_offset)
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := view.get_texture().get_image()
	_expect(shift.y > 0 and frame.get_pixelv(joint + shift).r8 > 240 and game.figure == null
		and frame.get_pixelv(joint + shift - rim).r8 < 60 and frame.get_pixelv(terminal + shift - rim).r8 < 60
		and _has_light_pixels(frame, eraser)
		and not _has_light_pixels(frame, editor_area)
		and frame.get_pixelv(palette_space) == frame.get_pixelv(palette_space - Vector2i(0, 30)),
		"the diagram shifts independently of the transparent bottom palette")
	game._submit()
	var edit_ink := _edit_control_points(game._palette)
	await _expect_ink(game, edit_ink, edit_ink.keys(), "the edit controls vaporize as Check accepts the diagram")
	frame = view.get_texture().get_image()
	_expect(game._replay_sketch.visible and is_zero_approx(game._replay_ink.modulate.a),
		"the replay begins with the sketch ink still visible")
	_expect(not _has_light_pixels(frame, eraser),
		"the edit controls are hidden on the first accepted frame")
	_expect(_has_light_pixels(frame, level_number) and not game._can_edit_solution(),
		"the level number stays visible while the retry button waits for the finished note")
	game._process(game.SOLVE_PAUSE)
	await process_frame
	await RenderingServer.frame_post_draw
	frame = view.get_texture().get_image()
	_expect(not game._replay_sketch.visible and frame.get_pixelv(joint + shift).r8 > 240
		and not _has_light_pixels(frame, eraser),
		"the clean diagram stays in place for half a second after the controls vanish")
	game._process(game.replay.playback_at(Replay.LEAD * 0.5))
	await _expect_ink(game, edit_ink, [], "the slide starts without another control burst")
	frame = view.get_texture().get_image()
	var mid := frame.get_pixelv(joint + shift / 2).r8
	_expect(mid > 100 and mid < 220 and not _has_light_pixels(frame, eraser)
		and not game._caption_visible() and not game._replay_sketch.visible,
		"the clean diagram lifts without the palette and before the caption appears")
	# Sample just before the moving markers appear on the terminals.
	game.session.replay_elapsed = game.SOLVE_PAUSE + game.replay.playback_at(Replay.LEAD * 0.95)
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	frame = view.get_texture().get_image()
	var line := frame.get_pixelv(Vector2i(Vector2(joint - rim).lerp(Vector2(terminal - rim), 0.12))).r8
	_expect(line > 50 and line < 100 and absi(frame.get_pixelv(joint).r8 - line) <= 1
		and absi(frame.get_pixelv(terminal).r8 - line) <= 1,
		"the replay fades a line, its junction and its terminal to the same brightness")
	var source_at: float = game.SOLVE_PAUSE + game.replay.playback_at(Replay.LEAD + 0.15)
	game._process(source_at - game.session.replay_elapsed)
	await _expect_ink(game, edit_ink, [], "the LaTeX source does not stamp the controls a second time")
	frame = view.get_texture().get_image()
	_expect(_has_caption_pixels(frame, game) and not game.chamber.lettering._current.has("tile"),
		"the LaTeX source appears once the diagram clears the caption area")
	_expect(not _has_light_pixels(frame, retry), "the retry button stays hidden while the LaTeX types")
	for point: Vector2 in edit_ink.values():
		var region := Rect2i(Vector2i(game.to_global(point)) - Vector2i(11, 11), Vector2i(22, 22))
		_expect(not _has_light_pixels(frame, region), "vaporized edit controls are hidden during the caption")
	var check := Rect2i(Vector2i(game.to_global(Paper.CHECK.get_center())) - Vector2i(15, 15), Vector2i(30, 30))
	_expect(_has_light_pixels(frame, check), "Check stays visible during the caption")
	game.session.replay_elapsed = game._play_time() - 0.01
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	_expect(not game.chamber.lettering._current.has("tile"), "the typeset caption waits for the last frame")
	game._process(0.02)
	await process_frame
	await RenderingServer.frame_post_draw
	frame = view.get_texture().get_image()
	_expect(game.chamber.lettering._current.has("tile") and _has_caption_pixels(frame, game)
		and frame.get_pixelv(joint).r8 > 240 and _has_light_pixels(frame, retry)
		and _has_light_pixels(frame, level_number), "the retry button appears with the finished caption")
	var next_center := Vector2i(game.to_global(Paper.CHECK.get_center()))
	_expect(frame.get_pixelv(next_center).r8 < 100 and frame.get_pixelv(next_center + Vector2i(0, 14)).r8 > 225,
		"Next has a transparent arrow through an opaque circular badge")
	view.queue_free()


func _spatial_fade() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(Paper.SIZE)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var model := Model.new()
	view.add_child(model)
	var draft := Model.Structure.new(Model.Structure.levels()[0])
	for i in [1, 2, 3]:
		draft.add("a%d" % i, "b%d" % i, B.WAVE)
	model.build(draft, true)
	model.home()
	model.actors.hide()
	var replay := Replay.new(draft)
	model.animate(replay, 1.0)
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := view.get_texture().get_image()
	var background := frame.get_pixel(40, 300).r8
	# Each joint covers three stroke ends. Only one layer of faded ink should show.
	for id in ["a0", "a2", "b1", "b3"]:
		var opacity := replay.opacity(replay.story_at(1.0)) * model.opacity(id)
		var expected := lerpf(background, 255.0, opacity)
		var actual := frame.get_pixelv(Vector2i(model.at(id) + Vector2(8.5, 0))).r8
		_expect(absf(actual - expected) < 3.0, "spatial replay fades the overlapping ink once at " + id)
	view.queue_free()


func _photon_tips() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(544, 120)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var ink := Node2D.new()
	view.add_child(ink)
	ink.position = Vector2(32, 60)
	ink.scale = Vector2.ONE * 3.2
	ink.draw.connect(func():
		Paper.Notation.gesture_stroke(ink, Vector2.ZERO, Vector2(150, 0), B.WAVE,
			Color.WHITE, {}, 5.0, 0.0, 0.0, true))
	for i in 2:
		ink.set_meta(Paper.Sketch.FRAME_KEY, i)
		ink.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := view.get_texture().get_image()
		_expect(frame.get_pixel(30, 60).a > 0.9 and frame.get_pixel(513, 60).a > 0.9,
			"both photon tips extend past the clipping plane in frame %d" % i)
		_expect(frame.get_pixel(272, 60).a < 0.1 and frame.get_pixel(248, 60).a < 0.1
			and frame.get_pixel(296, 60).a < 0.1, "the wave stops outside the badge cutout")
	view.queue_free()


# Isolate the symbols so a moving stroke or pulse cannot hide a static stamp.
func _sketch_symbols() -> void:
	var view := SubViewport.new()
	const MARKS := [Slots.BLOCKED, Slots.PHOTON, Slots.WEAK, Slots.EITHER_LEPTON, Slots.GLUON,
		Slots.DEFAULT, Slots.LEPTON, Slots.NEUTRINO, Slots.HIGGS]
	# The four-way ring extends beyond a 48-unit cell at the edge of a pen frame.
	view.size = Vector2i((5 + MARKS.size()) * 96, 224)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var ink := Node2D.new()
	view.add_child(ink)
	ink.scale = Vector2.ONE * 2
	ink.draw.connect(func():
		for sketch in [true, false]:
			var y := 28 if sketch else 84
			for i in 3:
				var at := Vector2(24 + i * 48, y)
				var span := Vector2(60, 0)
				var marks := Paper.Notation.direction_marks(PackedVector2Array([at - span, at + span]),
					B.WAVE if i == 2 else B.SOLID, Color.WHITE, {"directed": i == 1}, 5)
				Paper.Notation.draw_marks(ink, marks, sketch)
			Paper.point(ink, Vector2(168, y), [], false, 0.0, sketch)
			Paper.point(ink, Vector2(216, y), Slots.plain(4), false, 0.0, sketch)
			for j in MARKS.size():
				Paper.point(ink, Vector2(264 + j * 48, y), [MARKS[j]], false, 0.0, sketch))
	var frames: Array[Image] = []
	for i in 2:
		ink.set_meta(Paper.Sketch.FRAME_KEY, i)
		ink.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := view.get_texture().get_image()
		frames.append(frame)
		_expect(frame.get_pixel(144, 56).a < 0.1 and frame.get_pixel(144, 36).a > 0.9,
			"the hand-drawn arrow is cut through the diamond")
		for y in [56, 168]:
			_expect(frame.get_pixel(240, y).a < 0.1 and frame.get_pixel(240, y - 27).a > 0.9,
				"the neutral diamond has a hollow center in sketch and clean ink")
			_expect(frame.get_pixel(528, y).r > 0.96 and frame.get_pixel(538, y + 10).r > 0.96
				and frame.get_pixel(528, y + 10).r < 0.2, "an impossible slot draws a white cross")
			_expect(frame.get_pixel(624, y).is_equal_approx(Paper.Notation.EM_INK)
				and frame.get_pixel(720, y).is_equal_approx(Paper.Notation.WEAK_INK),
				"photon and weak symbols match their lines")
			_expect(frame.get_pixel(811, y).r > 0.95 and frame.get_pixel(821, y).r < 0.2,
				"either lepton is shown as a half circle")
			var upper := frame.get_pixel(912, y - 16)
			var lower := frame.get_pixel(912, y + 16)
			_expect(upper.r > 0.9 and lower.g > lower.r and lower.g > 0.65
				and frame.get_pixel(912, y - 8).is_equal_approx(upper)
				and frame.get_pixel(912, y + 8).is_equal_approx(lower),
				"the gluon figure eight has two solid lobes with different colors")
			var strokes := 0
			var drawing := false
			for x in range(988, 1028):
				var white := frame.get_pixel(x, y).r > 0.5
				if white and not drawing:
					strokes += 1
				drawing = white
			_expect(strokes == 1 and frame.get_pixel(1008, y - 9).r > 0.8
				and frame.get_pixel(1017, y).r < 0.2, "one unspecified leg has one vertical stroke")
			_expect(frame.get_pixel(1104, y).r > 0.95 and frame.get_pixel(1200, y).r < 0.2,
				"charged and neutral leptons have filled and hollow circles")
			_expect(frame.get_pixel(1296, y).r > 0.9 and frame.get_pixel(1296, y - 10).r < 0.2
				and frame.get_pixel(1286, y - 10).r > 0.8 and frame.get_pixel(1306, y - 10).r > 0.8,
				"the Higgs slot has two uprights joined by a crossbar")
	var symbols := ["plain diamond", "arrow diamond", "neutral diamond", "closed ring", "open ring",
		"cross", "four leaves", "star", "half circle", "figure eight", "unspecified stroke", "lepton", "neutrino", "Higgs"]
	for i in symbols.size():
		var area := Rect2i(i * 96, 0, 96, 112)
		_expect(frames[0].get_region(area).get_data() != frames[1].get_region(area).get_data(),
			symbols[i] + " changes with the pen frame")
	var strokes := Rect2i(411, 35, 42, 42)
	_expect(frames[0].get_region(strokes).get_data() != frames[1].get_region(strokes).get_data(),
		"the four connection strokes wiggle independently of the pulse")
	var clean := Rect2i(0, 112, view.size.x, 112)
	_expect(frames[0].get_region(clean).get_data() == frames[1].get_region(clean).get_data(),
		"accepted symbols ignore the pen frame")
	view.queue_free()


func _soft_pixels(frame: Image, area: Rect2i) -> int:
	var count := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var alpha := frame.get_pixel(x, y).a
			if alpha > 0.05 and alpha < 0.95:
				count += 1
	return count


# Sample inside the diamond so the outer silhouette cannot satisfy the edge test.
func _badge_and_stroke_edges() -> void:
	const KINDS := [B.WAVE, P.Z, P.W, P.HIGGS, B.CIRCLE, P.NU_E, "up:r", P.CURL, "rg"]
	var view := SubViewport.new()
	view.size = Vector2i(48 * KINDS.size(), 240)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.transparent_bg = true
	root.add_child(view)
	var ink := Node2D.new()
	view.add_child(ink)
	ink.draw.connect(func():
		for i in KINDS.size():
			var at := Vector2(24 + 48 * i, 24)
			var span := Vector2(50, 29)
			var path := PackedVector2Array([at - span, at + span])
			var tint := Color(Color.WHITE, 0.5)
			if P.gluon(KINDS[i]):
				var badge: Dictionary = Paper.Notation.gluon_geometry(path, KINDS[i], tint, 5, 8).badges[0]
				badge.center = at
				Paper.Notation.draw_marks(ink, [badge])
			else:
				var marks := Paper.Notation.direction_marks(path, KINDS[i], tint, {"directed": true}, 5)
				Paper.Notation.draw_marks(ink, marks)
		Paper.Notation.stroke(ink, Vector2(12, 72), Vector2(372, 72), "rg", Color.WHITE, {})
		var tip := Vector2(393, 72)
		for barb in [Vector2(16, 8), Vector2(13, -7)]:
			Paper.Sketch.ribbon(ink, PackedVector2Array([tip, tip + barb]), Color.WHITE, 3, Paper.Sketch.Brush.PEN)
		for y in [168, 216]:
			var path := PackedVector2Array([Vector2(12, y), Vector2(372, y)])
			Paper.Notation.draw_higgs(ink, path, Color.WHITE, 5, [], y == 216)
		Paper.Notation.stroke(ink, Vector2(12, 120), Vector2(372, 120), P.NU_E, Color.WHITE,
			{}, 5, 8, 0, 0, PackedVector2Array(), null, true))
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := view.get_texture().get_image()
	for i in KINDS.size():
		var center := Vector2i(24 + 48 * i, 24)
		var partial := 0
		var peak := 0.0
		for y in range(-12, 12):
			for x in range(-12, 12):
				if Vector2(x + 0.5, y + 0.5).length() > 12:
					continue
				var alpha := frame.get_pixelv(center + Vector2i(x, y)).a
				peak = maxf(peak, alpha)
				if alpha > 0.04 and alpha < 0.46:
					partial += 1
		_expect(frame.get_pixelv(center).a < 0.01 and partial >= 12 and absf(peak - 0.5) < 0.02,
			"%s has a transparent, antialiased cutout without doubled ink" % KINDS[i])
	_expect(_soft_pixels(frame, Rect2i(56, 58, 70, 28)) > 60, "clean gluon stripes have antialiased edges")
	_expect(_soft_pixels(frame, Rect2i(390, 60, 22, 24)) > 30 and frame.get_pixel(401, 76).a > 0.9,
		"short label arrowheads have smooth edges and a solid pen core")
	# Measure ink across the dash at x=96 and the gap before the next one.
	var thickness := 0.0
	for y in range(115, 125):
		thickness += frame.get_pixel(96, y).a
	_expect(thickness > 2.3 and frame.get_pixel(102, 120).a < 0.1, "neutrino dashes are bold and separate")
	for y in [168, 216]:
		var stripes := 0
		for x in range(12, 372):
			if frame.get_pixel(x, y).a > 0.5 and frame.get_pixel(x - 1, y).a <= 0.5:
				stripes += 1
		_expect(stripes == 34, "a Higgs stroke has dense, separate transverse bars")
		# Sample both tips of the first bar. Allow up to two antialiased pixels per end.
		var partial := 0
		for row in range(y - 12, y + 12):
			var alpha := frame.get_pixel(17, row).a
			if alpha > 0.1 and alpha < 0.9:
				partial += 1
		_expect(partial <= 4, "Higgs bars have crisp tips in sketch and clean ink")
	view.queue_free()


func _hadron_symbols() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(440, 96)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.transparent_bg = true
	root.add_child(view)
	var ink := Node2D.new()
	view.add_child(ink)
	ink.draw.connect(func():
		for row in 2:
			var y := 24 + 48 * row
			Paper.HadronInk._charge(ink, Vector2(24, y), 1, {"thirds": 2}, row == 0, 1.0)
			Paper.HadronInk._charge(ink, Vector2(72, y), -1, {"thirds": -3}, row == 0, 1.0)
			Paper.HadronInk._charge(ink, Vector2(316, y), 1, {"thirds": 4}, row == 0, 1.0, Vector2.LEFT)
			Paper.HadronInk._charge(ink, Vector2(364, y), -1, {"thirds": -5}, row == 0, 1.0, Vector2.RIGHT)
			Paper.HadronInk._color(ink, Vector2(120, y), ["r", "g"], row == 0, 1.0)
			Paper.HadronInk._color(ink, Vector2(168, y), ["g", "g"], row == 0, 1.0)
			Paper.HadronInk._color(ink, Vector2(216, y), ["g", "r", ""], row == 0, 1.0))
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := view.get_texture().get_image()
	for y in [24, 72]:
		_expect(frame.get_pixel(13, y + 10).a > 0.9 and frame.get_pixel(35, y + 10).a > 0.9
			and frame.get_pixel(24, y - 10).a < 0.6, "two thirds light the base of an upward gold triangle")
		_expect(frame.get_pixel(72, y + 10).a > 0.9 and frame.get_pixel(61, y - 10).a > 0.9
			and frame.get_pixel(83, y - 10).a > 0.9, "a negative unit points down")
		_expect(frame.get_pixel(316, y - 10).a > 0.9 and frame.get_pixel(253, y + 10).a > 0.9
			and frame.get_pixel(275, y + 10).a < 0.6 and frame.get_pixel(264, y - 10).a < 0.6,
			"four thirds fill one upward triangle and light one more third to the left")
		_expect(frame.get_pixel(364, y + 10).a > 0.9 and frame.get_pixel(405, y - 10).a > 0.9
			and frame.get_pixel(427, y - 10).a > 0.9 and frame.get_pixel(416, y + 10).a < 0.6,
			"negative five thirds fill one downward triangle and light two more thirds to the right")
		_expect(frame.get_pixel(120, y).a < 0.2 and frame.get_pixel(168, y).g > 0.8,
			"only matching colors close the meson diamond")
		_expect(frame.get_pixel(205, y + 10).a > 0.9 and frame.get_pixel(227, y + 10).a > 0.9
			and frame.get_pixel(216, y - 10).a < 0.6, "the missing baryon color stays dim regardless of leg order")
	view.queue_free()


func _palette_symbols() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(640, 290)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var palette := Palette.new()
	palette.scale = Vector2.ONE * 2.0
	view.add_child(palette)
	palette.position = -Paper.PALETTE.position * 2
	palette.configure(B.make([B.CIRCLE, B.TRIANGLE, P.NU_E, B.WAVE], B.CIRCLE))
	var center := Vector2i((palette.tab(Slots.PHOTON).get_center() - Paper.PALETTE.position) * 2)
	var leptons: Palette.Group = palette.groups[Slots.LEPTON]
	var ring := Vector2i((palette.cell(leptons, Palette.Group.MEMBER, P.UP).get_center()
		- Paper.PALETTE.position) * 2)
	for brush in [B.CIRCLE, P.NU_E, B.WAVE]:
		palette.present(brush, false)
		await process_frame
		await RenderingServer.frame_post_draw
		var pixels := view.get_texture().get_image()
		var flower := pixels.get_pixelv(center)
		_expect(flower.r > 0.9 and flower.b < 0.55 and flower.a > 0.95,
			"the photon tab keeps its gold ink whether selected or idle")
		# The two pen passes trace slightly different curves along the lower rim.
		var rim := Rect2i(center + Vector2i(-20, 46), Vector2i(40, 14))
		_expect(_has_light_pixels(pixels, rim) == (brush == B.WAVE), "the outline follows the selected family")
		var hole := pixels.get_pixelv(ring)
		_expect(hole.r > 0.9 if brush == P.NU_E else hole.a < 0.1,
			"only the selected neutrino has a white backing inside the ring")
	var frames := []
	palette.present(P.NU_E, false)
	for pass_index in 2:
		palette.animate(0.4, 0.7, pass_index)
		await process_frame
		await RenderingServer.frame_post_draw
		frames.append(view.get_texture().get_image())
	var first := palette.cell(leptons, Palette.Group.MEMBER, P.DOWN)
	var divider := Vector2i((first.position - Paper.PALETTE.position) * 2) - Vector2i(Palette.GAP, 0)
	var samples := {
		"tab icon": Rect2i(center - Vector2i(30, 30), Vector2i(60, 60)),
		"selection box": Rect2i(ring + Vector2i(-44, -38), Vector2i(88, 12)),
		"panel outline": Rect2i(center - Vector2i(182, -45), Vector2i(44, 18)),
		"dotted divider": Rect2i(divider + Vector2i(-10, 14), Vector2i(20, 92)),
	}
	for key in samples:
		var area: Rect2i = samples[key]
		_expect(_has_light_pixels(frames[0], area) and _has_light_pixels(frames[1], area)
			and frames[0].get_region(area).get_data() != frames[1].get_region(area).get_data(),
			"the " + key + " alternates between pen strokes")
	view.queue_free()


func _crossing_preview() -> void:
	var view := SubViewport.new()
	var kinds := [B.SOLID, B.WAVE, P.W, "up:g", "gb"]
	view.size = Vector2i(260, kinds.size() * 60)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var ink := Node2D.new()
	view.add_child(ink)
	var board := B.make(kinds, B.WAVE)
	for phase in [0.0, 0.5]:
		ink.draw.connect(func():
			for i in kinds.size():
				var a := Vector2(8, i * 60 + 30)
				Paper.Notation.gesture_stroke(ink, a, a + Vector2(244, 0), kinds[i],
					Paper.overlap_ink(phase), board, 5.0, 0, 0, true, true), CONNECT_ONE_SHOT)
		ink.queue_redraw()
		await RenderingServer.frame_post_draw
		var frame := view.get_texture().get_image()
		for i in kinds.size():
			var red := 0
			var other := 0
			for y in range(i * 60, i * 60 + 60):
				for x in view.size.x:
					var c := frame.get_pixel(x, y)
					if c.a < 0.3:
						continue
					if c.r > 2.0 * maxf(c.g, c.b):
						red += 1
					else:
						other += 1
			_expect(red > 400 and other == 0, "blocked %s strokes and marks stay red throughout the pulse" % kinds[i])
	_expect(Paper.overlap_ink(0.0).a > Paper.overlap_ink(0.5).a and Paper.overlap_ink(-1) == Paper.overlap_ink(0.0),
		"blocked previews pulse gently or stay bright with reduced motion")
	view.queue_free()


func _w_badge() -> void:
	var board := B.make([P.W], P.W)
	B.node(board, "a", 8, 32, B.TERMINAL, P.W)
	B.node(board, "b", 152, 32, B.TERMINAL, P.W)
	board.fixed = [["a", "b", P.W]]
	var draft := Diagram.new(board)
	var view := SubViewport.new()
	view.size = Vector2i(480, 192)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var live := preload("res://src/game/live_ink.gd").new()
	var reference := Node2D.new()
	for layer in [live, reference]:
		view.add_child(layer)
		layer.scale = Vector2.ONE * 3
	# The moving layer must meet the diamond exactly as in a single-pass drawing.
	for i in 3:
		var settled := i == 2
		var phase := 0.15 * i
		live.show()
		reference.hide()
		live.present(draft, settled, i % 2, phase)
		await RenderingServer.frame_post_draw
		var moving := view.get_texture().get_image()
		live.hide()
		reference.show()
		reference.set_meta(Paper.Sketch.FRAME_KEY, i % 2)
		reference.draw.connect(Paper.draw_edges.bind(reference, draft, settled, not settled, phase), CONNECT_ONE_SHOT)
		await RenderingServer.frame_post_draw
		var still := view.get_texture().get_image()
		_expect(moving.get_data() == still.get_data(), "W badge covers the scrolling zigzag in frame %d" % i)
	view.queue_free()


func _sketch_frames() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1560, 830)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var game := Game.instantiate()
	game.get_node("Music").autoplay = false
	game._options = PackedStringArray(["--no-captions", "--no-typeout"])
	view.add_child(game)
	game.set_process(false)
	game.chamber.fog.hide()
	game._open(2)
	game.draft.add("j", "p", B.WAVE)
	var first := await _ink_pixels(view)
	var redraws := []
	for layer in game._live._frames:
		layer.draw.connect(func(): redraws.append(true))
	game._animate_ink(game.INK_FRAME_TIME)
	var second := await _ink_pixels(view)
	game._animate_ink(game.INK_FRAME_TIME)
	var repeated := await _ink_pixels(view)
	_expect(redraws.is_empty(), "alternating sketch frames reuses both sets of canvas commands")
	_expect(first[0] != second[0] and first[1] == second[1] and first == repeated,
		"the diagram alternates between two repeatable frames while the rest of the board stays steady")

	game._animate_ink(game.INK_FRAME_TIME)
	game.chamber.still = true
	game._animate_ink(game.INK_FRAME_TIME)
	var still := await _ink_pixels(view)
	_expect(still == first, "reduced motion holds the first ink frame")
	game.chamber.still = false
	game._submit()
	game._finish_replay()
	var clean := await _ink_pixels(view)
	game._animate_ink(game.INK_FRAME_TIME)
	var next := await _ink_pixels(view)
	_expect(clean == next, "the solved diagram stays steady")

	game._open(game.boards.find_custom(func(b): return b.id == "s-quark-loops"))
	var initial := await _ink_pixels(view)
	redraws.clear()
	game._live.animate(0.45)
	var moving := await _ink_pixels(view)
	game._live.animate(0.0)
	var restored := await _ink_pixels(view)
	_expect(initial[0] != moving[0] and initial == restored and redraws.is_empty(),
		"gluon stripes scroll independently of the retained diagram and return to their starting phase")
	view.queue_free()


func _ink_pixels(view: SubViewport) -> Array[PackedByteArray]:
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := view.get_texture().get_image()
	return [frame.get_region(Rect2i(520, 150, 950, 430)).get_data(),
		frame.get_region(Rect2i(45, 500, 393, 224)).get_data()]


func _book_dissolve() -> void:
	var game := Game.instantiate()
	game.get_node("Music").autoplay = false
	game._options = PackedStringArray(["--no-typeout"])
	root.add_child(game)
	game.set_process(false)
	game.chamber.next_track = INF
	game.chamber._next_diagram = INF
	game.chamber.text_condensation_strength = 0.0
	game.draft.add("lp", "rp", B.SOLID)
	await process_frame
	var p := Vector2(480, 350)
	game._open_puzzle_book()
	_expect(game._book_ink == 1.0 and game.puzzle_book.modulate.a == 0.0,
		"the diagram begins to fade before the book comes into view")
	# Keep the unshifted probe clear of the 45 px vapor halo around the centered stroke.
	await _expect_ink(game, {"shifted stroke": p + game.diagram_offset, "unshifted": p},
		["shifted stroke"], "opening the book vaporizes the draft in its displayed position", 2)
	_expect(not game.chamber._button_wisps[game.chamber.front].visible, "the hidden button stops emitting in the book")
	await create_timer(game.PAGE_FADE + 0.08).timeout
	await RenderingServer.frame_post_draw
	_expect(not game._replay_group.visible and is_equal_approx(game.puzzle_book.modulate.a, 1.0),
		"the draft fades fully and leaves the transparent book visible")
	game.puzzle_book.hide()
	_expect(game.draft.strokes.size() == 1, "closing the book restores the draft")
	game.queue_free()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Use a display with the compatibility renderer to test the GPU buffers.")
		quit(1)
		return
	var control := _chamber()
	var swipe := _chamber()
	var track := _chamber()
	var diagram := _chamber()
	var ink := _chamber()
	var probe := TextProbe.new()
	probe.text = ink.lettering
	probe.text.canvas = probe
	root.add_child(probe)
	diagram.position = Vector2(340, 190)
	var initial: PackedByteArray
	for i in 23:
		await process_frame
		await RenderingServer.frame_post_draw
		if i == 4:
			probe.progress = 0.90
			probe.queue_redraw()
		if i == 8:
			_expect(_pixels(control.density, control.front) == _pixels(ink.density, ink.front)
				and _pixels(control.velocity, control.front) == _pixels(ink.velocity, ink.front)
				and ink.lettering.pending.is_empty(), "typing raw LaTeX and drawing its cursor leave no condensation")
			ink.text_condensation_strength = 0.0
			probe.value = "AAAAA0BBBBB"
			probe.progress = 1.0
			probe.queue_redraw()
		if i == 12:
			initial = _pixels(control.density, control.front)
			_expect(initial == _pixels(ink.density, ink.front)
				and _pixels(control.velocity, control.front) == _pixels(ink.velocity, ink.front),
				"zero text strength leaves both fields untouched")
			ink.text_condensation_strength = control.text_condensation_strength
			probe.value = "AAAAA1BBBBB"
			probe.note = FigureNote.new("o-corner")
			probe.queue_redraw()
			_expect(initial == _pixels(swipe.density, swipe.front) and initial == _pixels(track.density, track.front)
				and initial == _pixels(diagram.density, diagram.front),
				"identical chambers start with the same density")
			swipe.disturb(Vector2.ZERO, Vector2(28, 0))
			track.next_track = 0.0
			diagram.emit_particle(B.CIRCLE, Vector2(120, 170))
			_expect(diagram._drops.get_instance_transform_2d(0).origin.distance_to(Vector2(230, 220)) < 5.0,
				"a terminal emits in chamber coordinates with the board offset applied")
		if i == 13:
			track.next_track = INF
			probe.queue_redraw()
		if i == 14:
			_check_letters(control, ink)
			_expect(ink.lettering.pending.is_empty(), "a redraw of the same ink queues no new droplets")
		if i == 15:
			var air := _pixels(control.velocity, control.front)
			var lifted := _pixels(ink.velocity, ink.front)
			var strongest := 0
			for j in range(1, air.size(), 4):
				strongest = maxi(strongest, air[j] - lifted[j])
			_expect(strongest > 0, "the air above new letters moves upward")
			_expect(air == _pixels(track.velocity, track.front), "particle deposits do not trigger text lift")
		if i == 22:
			var density := _pixels(control.density, control.front)
			_expect(density != initial, "ambient mist evolves without any particle or pointer input")
			_expect(_pixels(swipe.velocity, swipe.front) != _pixels(control.velocity, control.front),
				"a single swipe leaves a persistent current")
			_expect(_pixels(swipe.density, swipe.front) != density,
				"that current moves the mist")
			_expect(_pixels(track.density, track.front) != density,
				"a particle deposits density that outlasts the track's arrival")
			_expect(_pixels(diagram.density, diagram.front) != density,
				"diagram streaks also persist in the mist after their sweep ends")
			_expect(_pixels(ink.density, ink.front) != density and not ink._text_layers[ink.front].visible,
				"the text impression persists after the one-shot emitter stops")
	_profiles(diagram)
	await _source_motion(control, swipe)
	await _diagram_impressions()
	await _stanza_settings()
	await _replay_fade()
	await _spatial_fade()
	await _photon_tips()
	await _sketch_symbols()
	await _badge_and_stroke_edges()
	await _hadron_symbols()
	await _palette_symbols()
	await _crossing_preview()
	await _w_badge()
	await _sketch_frames()
	await _book_dissolve()
	print("Chamber render checks completed with %d failures" % failures)
	quit(int(failures > 0))
