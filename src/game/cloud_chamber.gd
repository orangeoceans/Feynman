extends Node2D
## A top-down slice of supersaturated vapor. Distances are in logical screen pixels.

const MIST := preload("res://src/game/mist.gdshader")
const DENSITY := preload("res://src/game/condensation.gdshader")
const VELOCITY := preload("res://src/game/velocity.gdshader")
const CURL := preload("res://src/game/curl.gdshader")
const DROPLETS := preload("res://src/game/droplets.gdshader")
const VAPOR := preload("res://src/game/vapor.tres")

@export_group("Simulation")
## Cells along the longer side. The shorter side follows the window aspect ratio.
@export_range(128, 2048) var density_width := 1024
## Divide each density dimension by this number to get the airflow grid.
@export_range(1, 8) var velocity_divisor := 4
@export_range(10, 60) var simulation_hz := 30
## Seconds for a track or displaced wisp to fade halfway back to ambient density.
@export_range(0.1, 4.0) var density_half_life := 0.65
## Damping per second. Higher values make currents settle sooner.
@export_range(0.1, 4.0) var velocity_drag := 1.25
@export_range(0.0, 350.0) var curl_strength := 110.0
@export_group("Interaction")
## Scale taps and swipes together, including fast swipes that reach the impulse limit.
@export_range(0.0, 1.0, 0.05) var interaction_strength := 0.5
@export_range(10.0, 500.0) var pointer_radius := 105.0
@export var swipe_strength := 3.0
@export var tap_strength := 330.0
@export_group("Tracks")
## Mean seconds between tracks, subject to the sweep duration.
@export_range(0.1, 5.0) var track_interval := 0.43
@export_range(0.01, 0.3) var sweep_seconds := 0.12
@export_range(0.0, 6.0) var track_brightness := 3.0

var still := false
var fog := ColorRect.new()
var mist := ShaderMaterial.new()
var density: Array[SubViewport] = []
var velocity: Array[SubViewport] = []
var front := 0
var seconds := 0.0
var rng := RandomNumberGenerator.new()
var next_track := 0.0
var pending_tap := false
var pending_impulse := Vector2.ZERO

var _curl: SubViewport
var _drops := MultiMesh.new()
var _deposit := ShaderMaterial.new()
var _sweep := 1.0
var _pointer := Vector2.ZERO
var _accumulated := 0.0
var _reset := true
var _emitters: Array[MultiMeshInstance2D] = []


func _ready() -> void:
	z_index = -1
	mist.shader = MIST
	mist.set_shader_parameter("vapor", VAPOR)
	fog.material = mist
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fog)
	if still:
		set_process(false)
		return
	_curl = _surface(CURL)
	_curl.size = Vector2i(256, 256)
	_material(_curl).set_shader_parameter("vapor", VAPOR)
	# NoiseTexture2D may finish generating after the first draw.
	VAPOR.changed.connect(_bake_curl)
	_bake_curl()

	_drops.transform_format = MultiMesh.TRANSFORM_2D
	_drops.use_colors = true
	_drops.mesh = QuadMesh.new()
	_drops.instance_count = 1024
	_drops.visible_instance_count = 0
	_deposit.shader = DROPLETS
	for i in 2:
		velocity.append(_surface(VELOCITY))
		density.append(_surface(DENSITY))
		_material(velocity[i]).set_shader_parameter("curl", _curl.get_texture())
		_material(density[i]).set_shader_parameter("vapor", VAPOR)
		# Both targets share the same deposit geometry. Only the back buffer draws.
		var emitter := MultiMeshInstance2D.new()
		emitter.material = _deposit
		emitter.multimesh = _drops
		density[i].add_child(emitter)
		_emitters.append(emitter)
	for i in 2:
		_material(velocity[i]).set_shader_parameter("previous", velocity[1 - i].get_texture())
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
	# Bound the longer dimension even in portrait windows.
	var grid := Vector2i((extent * density_width / maxf(extent.x, extent.y)).round()).max(Vector2i(2, 2))
	for i in 2:
		density[i].size = grid
		velocity[i].size = (grid / velocity_divisor).max(Vector2i(2, 2))
		_material(density[i]).set_shader_parameter("extent", extent)
		_material(velocity[i]).set_shader_parameter("extent", extent)
		_emitters[i].scale = Vector2(grid) / extent
	mist.set_shader_parameter("static_mist", true)
	_reset = true


func disturb(at: Vector2, motion := Vector2.ZERO) -> void:
	if not still:
		_pointer = at
		pending_tap = pending_tap or motion.is_zero_approx()
		pending_impulse += motion * swipe_strength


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
	var back := 1 - front
	var wind := _material(velocity[back])
	var vapor := _material(density[back])
	for shader: ShaderMaterial in [wind, vapor]:
		shader.set_shader_parameter("seconds", seconds)
		shader.set_shader_parameter("dt", dt)
		shader.set_shader_parameter("reset", _reset)
	wind.set_shader_parameter("drag", velocity_drag)
	wind.set_shader_parameter("forcing", curl_strength)
	wind.set_shader_parameter("pointer", _pointer)
	wind.set_shader_parameter("radius", pointer_radius)
	wind.set_shader_parameter("impulse", pending_impulse.limit_length(270.0) * interaction_strength)
	wind.set_shader_parameter("spin", tap_strength * interaction_strength if pending_tap else 0.0)
	pending_tap = false
	pending_impulse = Vector2.ZERO
	vapor.set_shader_parameter("half_life", density_half_life)
	if seconds >= next_track:
		_track()
		var wait := track_interval * (0.3 - 0.7 * log(maxf(0.0001, rng.randf())))
		next_track = seconds + maxf(sweep_seconds, wait)
	if _sweep < 1.0:
		var start := _sweep
		_sweep += dt / sweep_seconds
		_deposit.set_shader_parameter("slice", Vector2(start, _sweep))
	else:
		_drops.visible_instance_count = 0

	# Both passes read the previous pair, so there is no read/write feedback
	# within a frame and no dependence on sibling viewport render order.
	velocity[back].render_target_update_mode = SubViewport.UPDATE_ONCE
	density[back].render_target_update_mode = SubViewport.UPDATE_ONCE
	front = back
	mist.set_shader_parameter("field", density[front].get_texture())
	mist.set_shader_parameter("static_mist", false)
	_reset = false


func _track() -> void:
	var roll := rng.randf()
	var alpha := roll < 0.28
	var electron := roll > 0.58
	var length := rng.randf_range(95, 210) if alpha else rng.randf_range(420, 1050)
	if electron:
		length *= 0.48
	var direction := Vector2.from_angle(rng.randf() * TAU)
	var mid := Vector2(rng.randf(), rng.randf()) * fog.size
	var point := mid - direction * length * 0.5
	var spacing := 0.45 if alpha else 1.15
	var count := mini(int(length / spacing), _drops.instance_count)
	var brightness := rng.randf_range(0.11, 0.19) * track_brightness
	for i in count:
		var fraction := float(i) / count
		# Multiple scattering becomes more pronounced as an electron slows.
		if electron and i % 7 == 0:
			direction = direction.rotated(rng.randfn(0, 0.05 + 0.28 * fraction * fraction))
		point += direction * spacing
		var spread := 0.9 + fraction if alpha else 0.48
		var at := point + Vector2(rng.randfn(), rng.randfn()) * spread
		var intensity := brightness * rng.randf_range(0.18, 1.0)
		if alpha:
			intensity *= 0.45 + fraction * fraction
		var size := Vector2.ONE * rng.randf_range(3.5, 7.0)
		_drops.set_instance_transform_2d(i, Transform2D(0, size, 0, at))
		_drops.set_instance_color(i, Color(1, fraction, 0, intensity))
	_drops.visible_instance_count = count
	_sweep = 0.0
