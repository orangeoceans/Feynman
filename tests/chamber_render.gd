extends SceneTree
## Requires a rendering device. Run with --fixed-fps 30 to make updates repeatable.

const Chamber := preload("res://src/game/cloud_chamber.gd")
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


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Use a display with the compatibility renderer to test the GPU buffers.")
		quit(1)
		return
	var control := _chamber()
	var swipe := _chamber()
	var track := _chamber()
	var initial: PackedByteArray
	for i in 23:
		await process_frame
		await RenderingServer.frame_post_draw
		if i == 12:
			initial = _pixels(control.density, control.front)
			_expect(initial == _pixels(swipe.density, swipe.front) and initial == _pixels(track.density, track.front),
				"identical chambers start with the same density")
			swipe.disturb(Vector2.ZERO, Vector2(28, 0))
			track.next_track = 0.0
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
	print("Chamber render checks completed with %d failures" % failures)
	quit(int(failures > 0))
