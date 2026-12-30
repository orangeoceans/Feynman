extends MultiMesh
## A batch of droplets for one sweep, or the distance traveled since the last mist update.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")
const Replay := preload("res://src/game/solution_replay.gd")
const SPACING := 1.15

var rng: RandomNumberGenerator
var count := 0


func _init(random: RandomNumberGenerator) -> void:
	rng = random
	transform_format = MultiMesh.TRANSFORM_2D
	use_colors = true
	mesh = QuadMesh.new()
	instance_count = 1024
	visible_instance_count = 0


# Soft, irregular plumes deposited along the rim of an open point.
func puff(center: Vector2, scale: float) -> void:
	var angle := rng.randf() * TAU
	for i in mini(12, instance_count - count):
		var offset := Vector2.from_angle(angle + i * TAU / 12) * 23.0
		_drop(center + offset * scale, 0.0, 0.38, 6.0 * scale, 10.5 * scale)


func ambient(extent: Vector2, brightness: float) -> void:
	count = 0
	var roll := rng.randf()
	var alpha := roll < 0.28
	var electron := roll > 0.58
	var length := rng.randf_range(95, 210) if alpha else rng.randf_range(420, 1050)
	if electron:
		length *= 0.48
	var direction := Vector2.from_angle(rng.randf() * TAU)
	var mid := Vector2(rng.randf(), rng.randf()) * extent
	_ray(mid - direction * length * 0.5, direction, length, rng.randf_range(0.11, 0.19) * brightness,
		1.0 if electron else 0.0, alpha)


func particle(kind: String, at: Vector2, brightness: float) -> void:
	count = 0
	var axis := Vector2.from_angle(rng.randf() * TAU)
	var light := rng.randf_range(0.17, 0.23) * brightness
	if kind in [B.CIRCLE, B.SOLID]:
		_ray(at, axis, rng.randf_range(180, 340), light, 1.0)
	elif kind == B.TRIANGLE:
		_ray(at, axis, rng.randf_range(390, 600), light, 0.0)
	elif kind == B.WAVE:
		# The photon leaves a gap before conversion to a scattering pair.
		var vertex := at + axis * rng.randf_range(30, 58)
		for sign_side in [-1, 1]:
			_ray(vertex, axis.rotated(sign_side * rng.randf_range(0.13, 0.28)),
				rng.randf_range(100, 195), light * 0.85, 0.75)
	elif P.quark(kind) or kind == P.CURL or kind in P.COLOR_CURLS:
		# Suggest charged fragments in a jet. Gluon jets fan out more.
		var quark := P.quark(kind)
		var width := 0.13 if quark else 0.28
		var strands := 3 if quark else 4
		for i in strands:
			var angle := lerpf(-width, width, float(i) / (strands - 1))
			_ray(at, axis.rotated(angle), rng.randf_range(95, 215), light * 0.73, 0.28)
	elif kind in [P.W, P.Z, P.HIGGS]:
		# One or two visible charged daughters of a leptonic decay.
		_ray(at, axis.rotated(-0.32), rng.randf_range(155, 250), light, 0.2)
		if kind != P.W:
			_ray(at, axis.rotated(0.32), rng.randf_range(155, 250), light, 0.2)
	elif P.neutrino(kind):
		# A neutrino has no direct trail. Occasionally show a faint recoil.
		if rng.randf() < 0.2:
			_ray(at + axis * 65.0, axis.rotated(0.45), 55.0, light * 0.5, 0.5)


func _ray(point: Vector2, direction: Vector2, length: float, light: float, scatter: float,
		alpha := false) -> void:
	var spacing := 0.45 if alpha else SPACING
	var steps := mini(int(length / spacing), instance_count - count)
	for i in steps:
		var fraction := float(i) / steps
		# Multiple scattering becomes more pronounced as an electron slows.
		if scatter > 0.0 and i % 7 == 0:
			direction = direction.rotated(rng.randfn(0, scatter * (0.05 + 0.28 * fraction * fraction)))
		point += direction * spacing
		var spread := 0.9 + fraction if alpha else 0.48
		var intensity := light * (0.45 + fraction * fraction if alpha else 1.0)
		_drop(point, fraction, intensity, spread)


func append_wakes(replay: Replay, previous: float, now: float, offset: Vector2, brightness: float) -> void:
	for track in replay.tracks:
		if not P.matter(track.kind) or P.neutrino(track.kind) or now <= track.begin or previous >= track.end:
			continue
		# Sample by distance along the actual bent strand, independent of frame rate.
		var steps := ceili(track.distance / SPACING)
		# Converting the replay clock back to story time can push an exact
		# droplet boundary a few floating-point units past the integer.
		var start := ceili(track.progress_at(previous) * steps - 1e-7)
		var stop := mini(ceili(track.progress_at(now) * steps - 1e-7), start + instance_count - count)
		var spread := 0.65 if track.kind == B.TRIANGLE else (3.0 if P.quark(track.kind) else 1.8)
		# Slightly wider droplets keep the wake visible underneath the faded stroke.
		for i in range(start, stop):
			_drop(offset + track.at(float(i) / steps), 0.0, brightness * 0.22, spread, 1.65)


func _drop(point: Vector2, fraction: float, light: float, spread: float, width := 1.0) -> void:
	var at := point + Vector2(rng.randfn(), rng.randfn()) * spread
	var intensity := light * rng.randf_range(0.18, 1.0)
	var size := Vector2.ONE * rng.randf_range(3.5, 7.0) * width
	set_instance_transform_2d(count, Transform2D(0, size, 0, at))
	set_instance_color(count, Color(1, fraction, 0, intensity))
	count += 1
