extends Node2D
## Scatter penguins and palette symbols once per visit, independent of the scroll.

const Paper := preload("res://src/game/paper.gd")
const BrushGroup := preload("res://src/game/brush_group.gd")
const Slots := BrushGroup.Slots
const POSES := preload("res://assets/ink/penguins.svg")
const FAR_HEIGHT := 54.0
const NEAR_HEIGHT := 142.0
const HEIGHT_JITTER := Vector2(0.85, 1.12)
const SMALL_RADIUS := 13.0
const LARGE_RADIUS := 48.0
const MAX_INTENSITY := 1.20
const MAX_SPIN := 2.0 * TAU
const COLORS := [Color.WHITE, Color("#ffc771"), Color("#85d7ff"), Color("#78f4c2"),
	Color("#cb9dff"), Color("#ff8d9b")]

class Penguin extends Sprite2D:
	var step: float
	var phase: float

class ParticleIcon extends Node2D:
	var symbol: int
	var radius: float
	var spin: float
	var color_phase: float

	func _draw() -> void:
		Paper.SlotInk.draw(self, Vector2.ZERO, radius, symbol, color_phase, true, 0)

var _rng := RandomNumberGenerator.new()
var _time := 0.0


func _init() -> void:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://src/game/poem_ink.gdshader")
	material = ink


func scatter(text_area: Rect2, animate: bool) -> void:
	for item in get_children():
		item.free()
	var extent := get_viewport_rect().size
	var room := Rect2((Paper.SIZE - extent) * 0.5, extent).grow(-8)
	var pose_size := POSES.get_size() * Vector2(0.5, 1.0)
	var occupied := [text_area.grow(12), Paper.CHECK.grow(22)]
	var count := clampi(roundi(extent.x * extent.y / 150000.0), 6, 14)
	for i in count:
		# Place larger silhouettes first, leaving smaller ones to fill the gaps.
		var height := lerpf(NEAR_HEIGHT, FAR_HEIGHT, float(i) / (count - 1))
		height *= _rng.randf_range(HEIGHT_JITTER.x, HEIGHT_JITTER.y)
		var angle := _rng.randf_range(-0.42, 0.42)
		var ratio := height / pose_size.y
		var bounds := Transform2D(angle, Vector2.ZERO) * Rect2(Vector2.ZERO, pose_size * ratio)
		var at := _place(room, occupied, bounds.size * 0.5)
		if at.is_finite():
			var depth := inverse_lerp(FAR_HEIGHT * HEIGHT_JITTER.x, NEAR_HEIGHT * HEIGHT_JITTER.y, height)
			_add_penguin(at, angle, ratio, lerpf(0.47, MAX_INTENSITY, depth))
	var symbols := BrushGroup.ORDER.duplicate()
	for i in mini(count - 2, symbols.size()):
		var radius := _rng.randf_range(SMALL_RADIUS, LARGE_RADIUS)
		# Reserve the full sweep, including the tips of the hand-drawn star.
		var at := _place(room, occupied, Vector2.ONE * radius * 1.3)
		if not at.is_finite():
			radius = SMALL_RADIUS
			at = _place(room, occupied, Vector2.ONE * radius * 1.3)
		if not at.is_finite():
			continue
		var index := BrushGroup.ORDER.size() - symbols.size()
		# A spinning disc looks still. Give the fastest turn to a distinct silhouette.
		var choices := symbols
		if index == 0:
			choices = symbols.filter(func(s): return s not in [Slots.LEPTON, Slots.QUARK])
		var symbol: int = choices[_rng.randi_range(0, choices.size() - 1)]
		symbols.erase(symbol)
		_add_icon(at, radius, symbol, index)
	_time = 0.0
	modulate.a = 0.0 if animate else 1.0
	set_process(animate)


func _place(room: Rect2, occupied: Array, half: Vector2) -> Vector2:
	for attempt in 80:
		var at := Vector2(_rng.randf_range(room.position.x + half.x, room.end.x - half.x),
			_rng.randf_range(room.position.y + half.y, room.end.y - half.y))
		var rect := Rect2(at - half, half * 2.0)
		if occupied.any(func(other: Rect2): return other.intersects(rect)):
			continue
		occupied.append(rect.grow(20))
		return at
	return Vector2.INF


func _add_icon(at: Vector2, radius: float, symbol: int, index: int) -> void:
	var icon := ParticleIcon.new()
	icon.use_parent_material = true
	icon.position = at
	icon.symbol = symbol
	icon.radius = radius
	icon.modulate.a = remap(radius, SMALL_RADIUS, LARGE_RADIUS, 0.50, MAX_INTENSITY)
	icon.rotation = _rng.randf_range(0.0, TAU)
	var speed := MAX_SPIN * pow(0.4, index)
	icon.spin = speed if _rng.randf() < 0.5 else -speed
	icon.color_phase = _rng.randf_range(0.0, 1.5)
	add_child(icon)


func _add_penguin(at: Vector2, angle: float, ratio: float, opacity: float) -> void:
	var bird := Penguin.new()
	bird.use_parent_material = true
	bird.texture = POSES
	bird.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bird.hframes = 2
	bird.position = at
	bird.rotation = angle
	bird.scale = Vector2.ONE * ratio
	bird.flip_h = _rng.randf() < 0.5
	bird.modulate = Color(COLORS[_rng.randi_range(0, COLORS.size() - 1)], opacity)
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
	for item in get_children():
		if item is Penguin:
			item.frame = floori(_time / item.step + item.phase) % 2
		elif item is ParticleIcon:
			item.rotate(item.spin * delta)
