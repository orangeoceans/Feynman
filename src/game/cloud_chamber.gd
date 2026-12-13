extends Node2D
## A top-down slice of supersaturated vapor. Distances and rates are in screen units.

const MIST := preload("res://src/game/mist.gdshader")
const DROPLETS := preload("res://src/game/droplets.gdshader")
const VAPOR := preload("res://src/game/vapor.tres")
const CAPACITY := 8192

var still := false
var fog := ColorRect.new()
var drops := MultiMesh.new()
var mist := ShaderMaterial.new()
var trails := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()
var seconds := 0.0
var next_track := 0.0
var cursor := 0
var disturbance := Vector3.ZERO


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
	trails.shader = DROPLETS
	var cloud := MultiMeshInstance2D.new()
	drops.transform_format = MultiMesh.TRANSFORM_2D
	drops.use_custom_data = true
	drops.mesh = QuadMesh.new()
	drops.instance_count = CAPACITY
	drops.visible_instance_count = 0
	cloud.multimesh = drops
	cloud.material = trails
	add_child(cloud)


func resize(extent: Vector2) -> void:
	fog.position = -extent * 0.5
	fog.size = extent
	mist.set_shader_parameter("extent", extent)
	if not still:
		trails.set_shader_parameter("extent", extent)


func disturb(at: Vector2, force: float) -> void:
	if is_processing():
		disturbance = Vector3(at.x, at.y, force)


func _process(delta: float) -> void:
	seconds += delta
	disturbance.z *= exp(-delta * 2.7)
	for shader: ShaderMaterial in [mist, trails]:
		shader.set_shader_parameter("seconds", seconds)
		shader.set_shader_parameter("disturbance", disturbance)
	if seconds >= next_track:
		_track()
		# Independent arrivals, with a short gap to bound the work per frame.
		next_track = seconds + 0.13 - 0.30 * log(maxf(0.0001, rng.randf()))


func _track() -> void:
	var roll := rng.randf()
	var alpha := roll < 0.28
	var electron := roll > 0.58
	var length := rng.randf_range(95, 210) if alpha else rng.randf_range(420, 1050)
	if electron:
		length *= 0.48
	var direction := Vector2.from_angle(rng.randf() * TAU)
	var mid := Vector2(rng.randf() - 0.5, rng.randf() - 0.5) * fog.size
	var point := mid - direction * length * 0.5
	var spacing := 0.45 if alpha else 1.15
	var count := int(length / spacing)
	var brightness := rng.randf_range(0.12, 0.22)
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
		var birth := seconds + fraction * 0.13 + rng.randf_range(0.0, 0.045)
		drops.set_instance_transform_2d(cursor, Transform2D(0.0, at))
		# Compatibility stores custom data as half floats. Split the clock to keep
		# sub-frame precision after the player has been here for several minutes.
		var epoch := floorf(birth / 16.0) * 16.0
		drops.set_instance_custom_data(cursor, Color(epoch, birth - epoch, rng.randf_range(1.6, 3.2), intensity))
		cursor = (cursor + 1) % CAPACITY
	if drops.visible_instance_count < CAPACITY:
		drops.visible_instance_count = mini(CAPACITY, drops.visible_instance_count + count)
