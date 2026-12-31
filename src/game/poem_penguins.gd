extends Node2D
## A new flock on each visit. Scrolling and revealing a stanza leave it in place.

const Paper := preload("res://src/game/paper.gd")
const POSES := preload("res://assets/ink/penguins.svg")
const COLORS := [Color.WHITE, Color("#ffe3b8"), Color("#c2ebff"), Color("#b6f4db"),
	Color("#e5ceff"), Color("#ffc6cd")]

class Penguin extends Sprite2D:
	var step: float
	var phase: float

var _rng := RandomNumberGenerator.new()
var _time := 0.0


func scatter(text_area: Rect2, animate: bool) -> void:
	for bird in get_children():
		bird.free()
	var extent := get_viewport_rect().size
	var room := Rect2((Paper.SIZE - extent) * 0.5, extent).grow(-8)
	var pose_size := POSES.get_size() * Vector2(0.5, 1.0)
	var occupied := [text_area.grow(12), Paper.CHECK.grow(22)]
	var count := clampi(roundi(extent.x * extent.y / 150000.0), 6, 14)
	for i in count:
		# Place larger silhouettes first, leaving smaller ones to fill the gaps.
		var height := lerpf(142.0, 54.0, float(i) / (count - 1)) * _rng.randf_range(0.85, 1.12)
		var angle := _rng.randf_range(-0.42, 0.42)
		var ratio := height / pose_size.y
		var bounds := Transform2D(angle, Vector2.ZERO) * Rect2(Vector2.ZERO, pose_size * ratio)
		var half := bounds.size * 0.5
		for attempt in 80:
			var at := Vector2(_rng.randf_range(room.position.x + half.x, room.end.x - half.x),
				_rng.randf_range(room.position.y + half.y, room.end.y - half.y))
			var rect := Rect2(at - half, half * 2.0)
			if occupied.any(func(other: Rect2): return other.intersects(rect)):
				continue
			occupied.append(rect.grow(20))
			_add_penguin(at, angle, ratio)
			break
	_time = 0.0
	modulate.a = 0.0 if animate else 1.0
	set_process(animate)


func _add_penguin(at: Vector2, angle: float, ratio: float) -> void:
	var bird := Penguin.new()
	bird.texture = POSES
	bird.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bird.hframes = 2
	bird.position = at
	bird.rotation = angle
	bird.scale = Vector2.ONE * ratio
	bird.flip_h = _rng.randf() < 0.5
	bird.modulate = Color(COLORS[_rng.randi_range(0, COLORS.size() - 1)], _rng.randf_range(0.25, 0.55))
	bird.step = _rng.randf_range(0.43, 0.73)
	bird.phase = _rng.randf_range(0.0, 2.0)
	bird.frame = floori(bird.phase) % 2
	add_child(bird)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		set_process(false)
		return
	_time += delta
	modulate.a = smoothstep(0.0, 0.48, _time)
	for bird: Penguin in get_children():
		bird.frame = floori(_time / bird.step + bird.phase) % 2
