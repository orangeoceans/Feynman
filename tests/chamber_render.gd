extends SceneTree
## Requires a rendering device. Run with --fixed-fps 30 to make updates repeatable.

const Chamber := preload("res://src/game/cloud_chamber.gd")
const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Diagram := preload("res://src/game/diagram.gd")
const Chapters := preload("res://src/game/chapters.gd")
const Replay := preload("res://src/game/solution_replay.gd")
var failures := 0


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
		drops.particle(kind, Vector2.ZERO, Vector2.RIGHT, 1.0)
		var first := drops.get_instance_transform_2d(0).origin
		var branches: int = {B.WAVE: 2, "qr": 3, P.CURL: 4}.get(kind, 1)
		_expect(_branches(drops) == branches, "%s emits the expected number of trails" % kind)
		_expect(first.x > 20.0 if kind == B.WAVE else first.length() < 5.0,
			"only the photon travels a gap before its pair appears")

	var arc := Diagram.new(Chapters.all()[11])
	arc.add("a", "b", B.SOLID)
	var replay := Replay.new(arc)
	var track: Replay.Track = replay.tracks.filter(func(t: Replay.Track) -> bool: return t.kind == B.SOLID)[0]
	var middle := lerpf(track.begin, track.end, 0.5)
	drops.count = 0
	drops.append_wakes(replay, middle, middle + 0.01, Vector2.ZERO, 1.0)
	_expect(drops.count > 0 and drops.get_instance_transform_2d(0).origin.distance_to(track.at(0.5)) < 10,
		"the replay deposits on the curved path through the middle of the arc")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Use a display with the compatibility renderer to test the GPU buffers.")
		quit(1)
		return
	var control := _chamber()
	var swipe := _chamber()
	var track := _chamber()
	var diagram := _chamber()
	diagram.position = Vector2(340, 190)
	var initial: PackedByteArray
	for i in 23:
		await process_frame
		await RenderingServer.frame_post_draw
		if i == 12:
			initial = _pixels(control.density, control.front)
			_expect(initial == _pixels(swipe.density, swipe.front) and initial == _pixels(track.density, track.front)
				and initial == _pixels(diagram.density, diagram.front),
				"identical chambers start with the same density")
			swipe.disturb(Vector2.ZERO, Vector2(28, 0))
			track.next_track = 0.0
			diagram.emit_particle(B.CIRCLE, Vector2(120, 170), Vector2.RIGHT)
			_expect(diagram._drops.get_instance_transform_2d(0).origin.distance_to(Vector2(230, 220)) < 5.0,
				"a terminal emits in chamber coordinates with the board offset applied")
		if i == 13:
			track.next_track = INF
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
	_profiles(diagram)
	print("Chamber render checks completed with %d failures" % failures)
	quit(int(failures > 0))
