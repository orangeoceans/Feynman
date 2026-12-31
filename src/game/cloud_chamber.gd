extends Node2D
## A top-down slice of supersaturated vapor. Distances are in logical screen pixels.

signal diagram_track_requested

const Lettering := preload("res://src/game/chamber_text.gd")
const DiagramMask := preload("res://src/game/diagram_mask.gd")
const Diagram := preload("res://src/game/diagram.gd")
const Tracks := preload("res://src/game/chamber_tracks.gd")
const Replay := preload("res://src/game/solution_replay.gd")
const MIST := preload("res://src/game/mist.gdshader")
const DENSITY := preload("res://src/game/condensation.gdshader")
const VELOCITY := preload("res://src/game/velocity.gdshader")
const CURL := preload("res://src/game/curl.gdshader")
const DROPLETS := preload("res://src/game/droplets.gdshader")
const VAPOR := preload("res://src/game/vapor.tres")
const MAX_IMPULSE := 270.0
const POEM_HALF_LIFE_SCALE := 0.85
const POEM_AMBIENT_SCALE := 0.86

@export_group("Simulation")
## Cells along the longer side. The shorter side follows the window aspect ratio.
@export_range(128, 2048) var density_width := 1024
## Divide each density dimension by this number to get the airflow grid.
@export_range(1, 8) var velocity_divisor := 4
@export_range(10, 60) var simulation_hz := 30
## Speed of the independent sampling windows, separate from the airflow.
@export_range(0.0, 3.0, 0.05) var mist_evolution_speed := 1.0
## Seconds for a track or displaced wisp to fade halfway back to ambient density.
@export_range(0.1, 4.0) var density_half_life := 0.65
## Damping per second. Higher values make currents settle sooner.
@export_range(0.1, 4.0) var velocity_drag := 1.25
@export_range(0.0, 350.0) var curl_strength := 110.0
@export_group("Interaction")
## Scale taps and swipes together, including fast swipes that reach the impulse limit.
@export_range(0.0, 1.0, 0.05) var interaction_strength := 0.5
## Fraction of drag strength for mouse movement with no button down.
@export_range(0.0, 1.0, 0.05) var hover_strength := 0.25
@export_range(10.0, 500.0) var pointer_radius := 105.0
@export var swipe_strength := 3.0
@export var tap_strength := 330.0
@export_group("Tracks")
## Mean seconds between unrelated background tracks.
@export_range(0.1, 5.0) var track_interval := 2.7
## Mean seconds between emissions across the entire diagram.
@export_range(0.1, 5.0, 0.05) var diagram_interval := 1.95
@export_range(0.01, 0.3) var sweep_seconds := 0.12
@export_range(0.0, 6.0) var track_brightness := 3.0

## Fraction of the available density deposited by newly visible lettering.
@export_range(0.0, 1.0, 0.01) var text_condensation_strength := 0.75
## Strength of one new line and the full diagram as it returns after a replay.
@export_range(0.0, 1.0, 0.01) var line_condensation_strength := 0.70
@export_range(0.0, 1.0, 0.01) var replay_condensation_strength := 0.55
## A broad cloud in the shape of the ink being dissolved.
@export_range(0.0, 1.0, 0.01) var advance_condensation_strength := 1.0
## Peak upward speed in logical pixels per second added once above fresh ink.
@export_range(0.0, 120.0, 1.0) var ink_lift := 95.0

var lettering := Lettering.new()
var still := false
var fog := ColorRect.new()
var mist := ShaderMaterial.new()
var reading_poem := false:
	set(value):
		reading_poem = value
		mist.set_shader_parameter("ambient_scale", _ambient_scale())
var button_vapor_origin: Callable
var density: Array[SubViewport] = []
var velocity: Array[SubViewport] = []
var front := 0
var seconds := 0.0
var rng := RandomNumberGenerator.new()
var next_track := 0.0
var pending_tap := false
var pending_impulse: Vector2:
	get:
		# Scale after limiting so even a fast hover pushes half as hard as a drag.
		var hover := _hover_impulse.limit_length(MAX_IMPULSE) * hover_strength
		return (_drag_impulse + hover).limit_length(MAX_IMPULSE)

var _curl: SubViewport
var _vapor_time := 0.0
var _diagram_mask: DiagramMask
var _diagram_layers: Array[Sprite2D] = []
var _drops: Tracks
var _puffs: Tracks
var _next_diagram := 0.5
var _wakes_pending := false
var _deposit := ShaderMaterial.new()
var _button_deposit := ShaderMaterial.new()
var _sweep := 1.0
var _pointer := Vector2.ZERO
var _hover_impulse := Vector2.ZERO
var _drag_impulse := Vector2.ZERO
var _accumulated := 0.0
var _reset := true
var _emitters: Array[MultiMeshInstance2D] = []
var _button_wisps: Array[ColorRect] = []
var _text_layers: Array[Lettering.Layer] = []


func _ready() -> void:
	z_index = -1
	mist.shader = MIST
	mist.set_shader_parameter("vapor", VAPOR)
	fog.material = mist
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fog)
	lettering.enabled = not still
	if still:
		set_process(false)
		return
	_curl = _surface(CURL)
	_curl.size = Vector2i(256, 256)
	_material(_curl).set_shader_parameter("vapor", VAPOR)
	# NoiseTexture2D may finish generating after the first draw.
	VAPOR.changed.connect(_bake_curl)
	_bake_curl()

	_drops = Tracks.new(rng)
	_puffs = Tracks.new(rng)
	_deposit.shader = DROPLETS
	_button_deposit.shader = DROPLETS
	_button_deposit.set_shader_parameter("slice", Vector2(0.0, 1.0))
	_diagram_mask = DiagramMask.new()
	add_child(_diagram_mask)
	for i in 2:
		velocity.append(_surface(VELOCITY))
		density.append(_surface(DENSITY))
		_material(velocity[i]).set_shader_parameter("curl", _curl.get_texture())
		_material(density[i]).set_shader_parameter("vapor", VAPOR)
		# Both targets share the same deposit geometry. Only the back buffer draws.
		for batch in [_drops, _puffs]:
			var emitter := MultiMeshInstance2D.new()
			emitter.material = _deposit if batch == _drops else _button_deposit
			emitter.multimesh = batch
			density[i].add_child(emitter)
			_emitters.append(emitter)
		var wisp := ColorRect.new()
		wisp.size = Vector2(60, 58)
		wisp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wisp.material = _button_deposit
		wisp.hide()
		density[i].add_child(wisp)
		_button_wisps.append(wisp)
		var layer := Lettering.Layer.new()
		density[i].add_child(layer)
		_text_layers.append(layer)
		var diagram := _diagram_mask.layer()
		density[i].add_child(diagram)
		_diagram_layers.append(diagram)
	for i in 2:
		_material(velocity[i]).set_shader_parameter("previous", velocity[1 - i].get_texture())
		_material(velocity[i]).set_shader_parameter("deposits", density[1 - i].get_texture())
		_material(density[i]).set_shader_parameter("previous", density[1 - i].get_texture())
		_material(density[i]).set_shader_parameter("velocity", velocity[1 - i].get_texture())


func _surface(shader: Shader) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = shader
	rect.material = material
	return viewport


func _material(viewport: SubViewport) -> ShaderMaterial:
	return viewport.get_child(0).material


func _bake_curl() -> void:
	_curl.render_target_update_mode = SubViewport.UPDATE_ONCE
	_reset = true


func resize(extent: Vector2) -> void:
	extent = extent.max(Vector2.ONE)
	fog.position = -extent * 0.5
	fog.size = extent
	mist.set_shader_parameter("extent", extent)
	if still:
		return
	_sweep = 1.0
	_wakes_pending = false
	# Bound the longer dimension even in portrait windows.
	var grid := Vector2i((extent * density_width / maxf(extent.x, extent.y)).round()).max(Vector2i(2, 2))
	var grid_scale := Vector2(grid) / extent
	for emitter in _emitters:
		emitter.scale = grid_scale
	for i in 2:
		density[i].size = grid
		velocity[i].size = (grid / velocity_divisor).max(Vector2i(2, 2))
		_material(density[i]).set_shader_parameter("extent", extent)
		_material(velocity[i]).set_shader_parameter("extent", extent)
		_button_wisps[i].scale = grid_scale
		_text_layers[i].scale = grid_scale
		_text_layers[i].position = (-position - fog.position) * grid_scale
	_diagram_mask.resize(grid, extent, _text_layers[0].transform)
	mist.set_shader_parameter("static_mist", true)
	_reset = true


func disturb(at: Vector2, motion := Vector2.ZERO, hovering := false) -> void:
	if not still:
		_pointer = at
		if hovering:
			_hover_impulse += motion * swipe_strength
		elif motion.is_zero_approx():
			pending_tap = true
		else:
			_drag_impulse += motion * swipe_strength


func _ambient_scale() -> float:
	return POEM_AMBIENT_SCALE if reading_poem else 1.0


func _process(delta: float) -> void:
	var interval := 1.0 / simulation_hz
	_accumulated += delta
	if _accumulated + 0.000001 < interval and not _reset:
		return
	# A viewport can draw just once per frame. Use elapsed time at low FPS,
	# avoiding a large backtrace after a suspended tab resumes.
	var dt := interval
	if _reset or delta > interval:
		dt = minf(_accumulated, 0.1)
		_accumulated = 0.0
	else:
		_accumulated = maxf(0.0, _accumulated - interval)
	seconds += dt
	_vapor_time += dt * mist_evolution_speed
	var back := 1 - front
	var wind := _material(velocity[back])
	var vapor := _material(density[back])
	for shader: ShaderMaterial in [wind, vapor]:
		shader.set_shader_parameter("dt", dt)
		shader.set_shader_parameter("reset", _reset)
	wind.set_shader_parameter("seconds", seconds)
	wind.set_shader_parameter("drag", velocity_drag)
	wind.set_shader_parameter("forcing", curl_strength)
	var fresh_ink := _text_layers[front].visible or _diagram_layers[front].visible
	wind.set_shader_parameter("ink_lift", ink_lift if fresh_ink else 0.0)
	wind.set_shader_parameter("disperse", _diagram_mask.dispersing)
	wind.set_shader_parameter("pointer", _pointer)
	wind.set_shader_parameter("radius", pointer_radius)
	wind.set_shader_parameter("impulse", pending_impulse * interaction_strength)
	wind.set_shader_parameter("spin", tap_strength * interaction_strength if pending_tap else 0.0)
	pending_tap = false
	_drag_impulse = Vector2.ZERO
	_hover_impulse = Vector2.ZERO
	vapor.set_shader_parameter("half_life", density_half_life * (POEM_HALF_LIFE_SCALE if reading_poem else 1.0))
	vapor.set_shader_parameter("ambient_scale", _ambient_scale())
	vapor.set_shader_parameter("vapor_time", _vapor_time)
	_update_tracks(dt)
	_puffs.visible_instance_count = _puffs.count
	_puffs.count = 0
	_update_button_wisp(_button_wisps[back], dt)
	lettering.deposit(_text_layers[back], text_condensation_strength)
	_diagram_mask.deposit(_diagram_layers[back], line_condensation_strength)

	# Both passes read the previous pair, so there is no read/write feedback
	# within a frame and no dependence on sibling viewport render order.
	velocity[back].render_target_update_mode = SubViewport.UPDATE_ONCE
	density[back].render_target_update_mode = SubViewport.UPDATE_ONCE
	front = back
	mist.set_shader_parameter("field", density[front].get_texture())
	mist.set_shader_parameter("static_mist", false)
	_reset = false


func _update_button_wisp(wisp: ColorRect, dt: float) -> void:
	var at: Vector2 = button_vapor_origin.call() if button_vapor_origin.is_valid() else Vector2.INF
	wisp.visible = at.is_finite()
	if not wisp.visible:
		return
	# Release a little mist over the rim each step so the chamber can carry it away.
	var phase := seconds * 2.1
	var drift := Vector2(sin(phase) * 7.0, -26.0 + cos(phase * 1.3) * 4.0)
	wisp.position = (at - position - fog.position + drift - wisp.size * 0.5) * wisp.scale
	wisp.color = Color(1.0, 0.0, 0.0, dt * (0.48 + 0.07 * sin(phase * 1.6)))


func place_line(draft: Diagram, offset: Vector2) -> void:
	if not still:
		_diagram_mask.place(draft, offset)


func restore_diagram(draft: Diagram) -> void:
	if not still:
		_diagram_mask.imprint(draft, replay_condensation_strength, false, Vector2.ZERO, true, true)


func dissolve_diagram(draft: Diagram, offset := Vector2.ZERO, settled := true) -> void:
	if not still:
		_diagram_mask.imprint(draft, advance_condensation_strength, true, offset, settled)


func dissolve_ink(draw_ink: Callable) -> void:
	if not still:
		_diagram_mask.impress(draw_ink, advance_condensation_strength, true)


func clear_diagram() -> void:
	if not still:
		_diagram_mask.clear_pending()
		_puffs.count = 0


# Diagram positions are relative to the parent. The density grid starts at the fog's top left.
func puff(at: Vector2, size := 1.0) -> void:
	if not still:
		_puffs.puff(at - position - fog.position, size)


func emit_particle(kind: String, at: Vector2) -> void:
	if still:
		return
	_drops.particle(kind, at - position - fog.position, track_brightness)
	if _drops.count > 0:
		_sweep = 0.0


func trace_replay(replay: Replay, previous: float, now: float, offset := Vector2.ZERO) -> void:
	if still:
		return
	# Several game frames may arrive before the next simulation step.
	if not _wakes_pending:
		_drops.count = 0
		_wakes_pending = true
	_drops.append_wakes(replay, replay.story_at(previous), replay.story_at(now),
		offset - position - fog.position, track_brightness)


func _update_tracks(dt: float) -> void:
	if _wakes_pending:
		# Wakes are already timed by the moving markers. Deposit the whole batch once.
		_wakes_pending = false
		_sweep = 1.0
		_deposit.set_shader_parameter("slice", Vector2(0.0, 1.0))
		_drops.visible_instance_count = _drops.count
		return
	if _sweep >= 1.0 and seconds >= _next_diagram and _next_diagram <= next_track:
		_next_diagram = seconds + diagram_interval * rng.randf_range(0.72, 1.28)
		diagram_track_requested.emit()
	if _sweep >= 1.0 and seconds >= next_track:
		_drops.ambient(fog.size, track_brightness)
		_sweep = 0.0
		var wait := track_interval * (0.3 - 0.7 * log(maxf(0.0001, rng.randf())))
		next_track = seconds + maxf(sweep_seconds, wait)
	if _sweep < 1.0:
		var start := _sweep
		_sweep += dt / sweep_seconds
		_deposit.set_shader_parameter("slice", Vector2(start, _sweep))
		_drops.visible_instance_count = _drops.count
	else:
		_drops.visible_instance_count = 0
