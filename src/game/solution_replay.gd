extends RefCounted
## A read-only replay of a checked diagram.

const B := preload("res://src/game/boards.gd")
const Diagram := preload("res://src/game/diagram.gd")
const Notation := preload("res://src/game/notation.gd")
const Path := preload("res://src/game/stroke_path.gd")
const P := preload("res://src/game/particles.gd")
const Paper := preload("res://src/game/paper.gd")
const SPEED := 0.67
# Let the diagram settle above the caption before the first particle launches.
const LEAD := 0.30
const HOLD := 0.15
const LANDING := 0.26
const EXCHANGE_SPAN := 0.30
const CONTACT_BEAT := 0.22
const CONTACT_RAMP := 0.02
const CONTACT_FADE := 0.045
const MIN_CONTACT := 0.012
const NETWORK_SPAN := 0.48
const PHOTON_WAVELENGTHS := 3
const PHOTON_STEPS := PHOTON_WAVELENGTHS * Notation.WAVE_STEPS
const BOSON_HALF_SPAN := 36.0
const MASS_SCALE_MEV := 0.511
const MASS_WEIGHT := 0.22
const FERMION_WEIGHT := 0.50
const QUARK_MARKER_SCALE := 0.65

enum { TRAVEL, EXCHANGE, NETWORK }

class Track:
	var from: String
	var to: String
	var edges := PackedInt32Array()
	var kind: String
	var points := PackedVector2Array()
	var lengths := PackedFloat32Array()
	var distance := 0.0
	var chord_distance := 0.0
	var antiparticle := false
	var mode := TRAVEL
	var contact := false
	var lands := false
	var stopped := false
	var initial_phase := 0.0
	var begin := 0.0
	var end := 0.0

	func measure() -> void:
		distance = 0.0
		lengths.clear()
		lengths.append(0.0)
		for i in range(1, points.size()):
			distance += points[i - 1].distance_to(points[i])
			lengths.append(distance)

	func at(fraction: float) -> Vector2:
		return _point_at(_sample_at(fraction))

	func reverse() -> void:
		var start := from
		from = to
		to = start
		points.reverse()
		if kind in P.COLOR_CURLS:
			kind = kind[1] + kind[0]
		measure()

	func packet_length() -> float:
		if P.matter(kind):
			return 0.0
		if kind == B.WAVE:
			return distance - lengths[maxi(0, points.size() - 1 - PHOTON_STEPS)]
		return minf(2.0 * BOSON_HALF_SPAN, distance)

	func contact_clear_time() -> float:
		return maxf(CONTACT_FADE, (end - begin) * packet_length() / maxf(distance, 0.01))

	func packet_range(phase: float, after_contact := 0.0, counterflow := false) -> Vector2:
		# On a synced exchange the leading edge makes contact before the packet clears.
		var clearance := packet_length()
		var travelled := (distance if contact or stopped else distance + clearance) * phase + clearance * after_contact
		var tail := travelled - clearance
		return Vector2(distance - travelled, distance - tail) if counterflow else Vector2(tail, travelled)

	func bright_segment(phase: float, after_contact := 0.0, counterflow := false) -> PackedVector2Array:
		var packet := packet_range(phase, after_contact, counterflow)
		var first := _sample_at(packet.x / maxf(distance, 0.01))
		var last := _sample_at(packet.y / maxf(distance, 0.01))
		if kind == B.WAVE:
			# Count wave crests directly so the highlight stays three wavelengths long.
			var tip := float(points.size() - 1)
			var width := minf(PHOTON_STEPS, tip)
			var clearance := packet.y - packet.x
			var travelled := distance - packet.x if counterflow else packet.y
			if travelled > distance and clearance > 0.0:
				last = tip + width * (travelled - distance) / clearance
			first = clampf(last - width, 0.0, tip)
			last = minf(last, tip)
		var path := PackedVector2Array([_point_at(first)])
		for i in range(floori(first) + 1, ceili(last)):
			path.append(points[i])
		path.append(_point_at(last))
		if counterflow:
			path.reverse()
		return path

	func _sample_at(fraction: float) -> float:
		if fraction >= 1.0:
			return points.size() - 1
		if fraction <= 0.0 or distance < 0.01:
			return 0.0
		var offset := fraction * distance
		var i := clampi(lengths.bsearch(offset), 1, points.size() - 1)
		return i - 1 + inverse_lerp(lengths[i - 1], lengths[i], offset)

	func _point_at(sample: float) -> Vector2:
		var i := floori(sample)
		return points[i].lerp(points[mini(i + 1, points.size() - 1)], sample - i)

	func progress_at(elapsed: float) -> float:
		return lerpf(initial_phase, 1.0, clampf(inverse_lerp(begin, end, elapsed), 0.0, 1.0))

	func alpha_at(elapsed: float) -> float:
		if elapsed < begin or begin == end:
			return 0.0
		if stopped:
			return 1.0
		if contact:
			return 1.0 - smoothstep(0.0, contact_clear_time(), elapsed - end)
		if mode != TRAVEL:
			var phase := progress_at(elapsed)
			return smoothstep(0.0, 0.10, phase) * (1.0 - smoothstep(0.84, 1.0, phase))
		if elapsed <= end:
			return 1.0
		return 1.0 - smoothstep(LANDING * 0.65, LANDING, elapsed - end) if lands else 0.0


var tracks: Array[Track] = []
var impacts := {}
var _stops: Dictionary
var duration := 0.0
var play_time := 0.0
var _contacts: Array[Vector3] = []
var _board: Dictionary
var _boson_phase := 0.0


func _init(draft: Diagram, boson_phase := 0.0, stops := {}) -> void:
	_board = draft.board
	_boson_phase = boson_phase
	_stops = stops
	var ids := draft.nodes.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var p: Vector2 = draft.nodes[a].at
		var q: Vector2 = draft.nodes[b].at
		return a < b if p == q else (p.y < q.y if p.x == q.x else p.x < q.x))
	var rank := {}
	var incident := {}
	for id: String in ids:
		rank[id] = rank.size()
		incident[id] = []
	var used := {}
	# Ports just break a stroke into pieces. Play one mark through each chain.
	for role in [false, true]:
		for id: String in ids:
			if (draft.nodes[id].role == B.PORT and not _stops.has(id)) != role:
				continue
			for index: int in draft.analysis.links[id]:
				if used.has(index):
					continue
				var track := _chain(draft, id, index, rank, used)
				tracks.append(track)
				incident[track.from].append(track)
				if track.to != track.from:
					incident[track.to].append(track)
	_schedule(draft, ids, incident)


func _chain(draft: Diagram, start: String, index: int, rank: Dictionary, used: Dictionary) -> Track:
	var track := Track.new()
	track.from = start
	var from := start
	var along_arrow: bool = draft.edges[index][0] == start
	while not used.has(index):
		used[index] = true
		track.edges.append(index)
		var edge: Array = draft.edges[index]
		var to: String = edge[1] if edge[0] == from else edge[0]
		var a: Vector2 = draft.nodes[edge[0]].at
		var b: Vector2 = draft.nodes[edge[1]].at
		track.chord_distance += a.distance_to(b)
		var kind := draft.stroke_kind(index, true)
		var joins := draft.bundle_joins(index, true)
		var path: PackedVector2Array
		if from != edge[0] and Notation.strand_count(kind, _board) % 2 == 0:
			# Follow the same strand through a continuation drawn in reverse.
			path = Notation.trace_path(b, a, kind, _board, -Path.bend(edge), _boson_phase,
				PackedVector2Array([-joins[1], -joins[0]]))
		else:
			path = Notation.trace_path(a, b, kind, _board, Path.bend(edge), _boson_phase, joins)
			if from != edge[0]:
				path.reverse()
		for point in path:
			if track.points.is_empty() or point != track.points[-1]:
				track.points.append(point)
		if track.kind in ["", B.SOLID, P.DASH]:
			track.kind = kind
			if track.kind in P.COLOR_CURLS and from != edge[0]:
				track.kind = track.kind[1] + track.kind[0]
		track.to = to
		var links: Array = draft.analysis.links[to]
		if _stops.has(to) or draft.nodes[to].role != B.PORT or links.size() != 2:
			break
		from = to
		index = links[1] if links[0] == index else links[0]
	if track.kind in [B.SOLID, P.DASH]:
		var choices := P.choices(track.kind, _board.get("species", []))
		if choices.size() == 1:
			track.kind = choices[0]
		elif track.kind == P.DASH:
			track.kind = P.NU_E
	if Notation.strand_count(track.kind, _board) > 1:
		# Center the marker only at the two ends of the complete rail.
		track.points[0] = draft.nodes[track.from].at
		track.points[-1] = draft.nodes[track.to].at
	var backwards: bool = rank[track.from] > rank[track.to]
	if backwards:
		track.reverse()
	else:
		track.measure()
	track.antiparticle = _board.get("directed", false) and P.matter(track.kind) and along_arrow == backwards
	return track


func _schedule(draft: Diagram, ids: Array, incident: Dictionary) -> void:
	if not _stops.is_empty():
		_stop_at_faults(draft, ids, incident)
	elif _board.get("replay_policy") in [B.REPLAY_QED, B.REPLAY_COMPTON]:
		_stage_electromagnetism(draft, ids, incident)
	else:
		_stage_interactions(draft, incident)
	var times := {}
	var longest := Vector2.ZERO
	for id: String in ids:
		longest = longest.max(_event_time(id, incident, times))
	var span := clampf(longest.y / 780.0, 0.78, 1.24)
	var scale := minf(span / maxf(longest.y, 1.0), 1.8 / maxf(longest.x, 1.0))
	var pulse := 0
	for track in tracks:
		track.begin = LEAD + times[track.from].x * scale
		track.end = LEAD + times[track.to].x * scale
		if track.mode == NETWORK:
			track.begin = minf(track.begin, LEAD + span * 0.52) + 0.06 * (pulse % 4)
			track.end = track.begin + _pulse_span(track, NETWORK_SPAN)
			pulse += 1
		elif track.mode == TRAVEL and draft.nodes[track.from].role == B.TERMINAL:
			# Leave a terminal just in time rather than slowing the incoming particle.
			track.begin = maxf(track.begin, track.end - _leg_time(track).x * scale)
		track.lands = track.mode == TRAVEL and P.matter(track.kind) and draft.nodes[track.to].role == B.TERMINAL
		if track.stopped:
			impacts[track.to] = minf(impacts.get(track.to, INF), track.end)
	duration = LEAD
	for track in tracks:
		if track.mode == EXCHANGE and not _sync_exchange(track, incident):
			track.begin = maxf(LEAD, track.end - 0.07)
			track.end = track.begin + _pulse_span(track, EXCHANGE_SPAN)
		var hold_time := LANDING if track.lands or track.stopped else HOLD
		if track.contact:
			hold_time = maxf(hold_time, track.contact_clear_time())
		duration = maxf(duration, track.end + hold_time)
	_merge_contacts()
	play_time = playback_at(duration)


# The success choreography assumes complete rails and rings. For a failed
# check, walk in page order, keeping independent incoming branches alive.
func _stop_at_faults(draft: Diagram, ids: Array, incident: Dictionary) -> void:
	var reached := {}
	var active := []
	for id: String in ids:
		var legs: Array = incident[id]
		if not legs.any(func(t: Track): return t.to == id):
			reached[id] = true
		if not reached.has(id) or (_stops.has(id) and draft.nodes[id].role != B.TERMINAL):
			continue
		for track: Track in legs:
			if track.from == id and track.to != id:
				active.append(track)
				track.stopped = _stops.has(track.to)
				reached[track.to] = true
	# A loop can fold back to the left. If page order missed every fault, let
	# particles enter the loop from a junction they actually reached.
	if not active.is_empty() and not active.any(func(t: Track): return t.stopped):
		for track in tracks:
			if _stops.has(track.from) and draft.nodes[track.from].role == B.JUNCTION \
					and reached.has(track.to) and draft.nodes[track.to].role == B.JUNCTION:
				_reverse_leg(track)
				track.stopped = true
				active.append(track)
	# A fragment with no entrance can still show a particle already in flight.
	elif active.is_empty() and not tracks.is_empty():
		for track in tracks:
			if draft.nodes[track.to].role == B.TERMINAL:
				_reverse_leg(track)
				active.append(track)
				track.stopped = _stops.has(track.to)
		if active.is_empty():
			var fragment := tracks[0]
			fragment.initial_phase = 0.35
			if fragment.from == fragment.to:
				fragment.mode = NETWORK
			fragment.stopped = _stops.has(fragment.to)
			active.append(fragment)
	for track in tracks:
		if track not in active:
			incident[track.from].erase(track)
			incident[track.to].erase(track)
	tracks.assign(active)


func _reverse_leg(track: Track) -> void:
	track.reverse()
	track.antiparticle = _board.get("directed", false) and P.matter(track.kind) and not track.antiparticle


func _stage_electromagnetism(draft: Diagram, ids: Array, incident: Dictionary) -> void:
	var matter := {}
	var seen := {}
	for track in tracks:
		if track.from == track.to:
			track.mode = NETWORK
	for id: String in ids:
		matter[id] = incident[id].filter(func(leg: Track) -> bool:
			return leg.mode == TRAVEL and P.matter(leg.kind))
	for id: String in ids:
		if seen.has(id) or matter[id].is_empty():
			continue
		var pending := [id]
		var strand := {}
		while not pending.is_empty():
			var joint: String = pending.pop_back()
			if seen.has(joint):
				continue
			seen[joint] = true
			strand[joint] = true
			for leg: Track in matter[joint]:
				pending.append(leg.to if leg.from == joint else leg.from)
		# Keep the page order for choosing the entrance and exit of each strand.
		var members := ids.filter(func(joint: String) -> bool: return strand.has(joint))
		var ends := members.filter(func(joint: String) -> bool: return matter[joint].size() == 1)
		if ends.size() == 2:
			var left: String = ends[0]
			var right: String = ends[1]
			var dx: float = draft.nodes[right].at.x - draft.nodes[left].at.x
			if dx < 24.0 and draft.nodes[members[-1]].at.x - draft.nodes[right].at.x > 24.0:
				_orient_matter(matter, left, members[-1])
				_orient_matter(matter, right, members[-1])
			elif dx < 24.0 and draft.nodes[left].at.x - draft.nodes[members[0]].at.x > 24.0:
				_orient_matter(matter, members[0], left)
				_orient_matter(matter, members[0], right)
			else:
				_orient_matter(matter, left, right)
		else:
			var anchors := members.filter(func(joint: String) -> bool:
				return incident[joint].any(func(leg: Track) -> bool:
					return not P.matter(leg.kind) and not strand.has(leg.to if leg.from == joint else leg.from)))
			if anchors.size() < 2:
				anchors = members
			var ends_at := _ring_ends(draft, anchors, members, incident)
			_orient_matter(matter, ends_at[0], ends_at[1])

	var forward := {}
	for id: String in ids:
		forward[id] = matter[id].filter(func(leg: Track) -> bool: return leg.from == id)
	if _board.get("replay_policy") == B.REPLAY_COMPTON:
		_stage_compton_photons(draft, forward)
	for track in tracks:
		if track.mode != TRAVEL or P.matter(track.kind):
			continue
		var along := _reaches(track.from, track.to, forward)
		var against := _reaches(track.to, track.from, forward)
		# A radiating W continues through the photon vertex, even if the
		# two remaining legs there happen to point in opposite directions.
		if not (along or against) and matter[track.from].size() == 2 and matter[track.to].size() == 2 \
				and _through_rail(incident[track.from], track.from, track) \
				and _through_rail(incident[track.to], track.to, track):
			track.mode = EXCHANGE
		else:
			# An added photon must preserve the existing order of junction events.
			if against:
				track.reverse()
			forward[track.from].append(track)


func _stage_compton_photons(draft: Diagram, forward: Dictionary) -> void:
	var photons := tracks.filter(func(track: Track) -> bool:
		return track.kind == B.WAVE and ((draft.nodes[track.from].role == B.TERMINAL)
			!= (draft.nodes[track.to].role == B.TERMINAL)))
	if photons.size() != 2:
		return
	for photon: Track in photons:
		if draft.nodes[photon.to].role == B.TERMINAL:
			photon.reverse()
	# Absorb at the earlier attachment along the electron path, regardless of the page layout.
	var emitted: Track = photons[1]
	if _reaches(photons[1].to, photons[0].to, forward):
		emitted = photons[0]
	emitted.reverse()


func _ring_ends(draft: Diagram, anchors: Array, members: Array, incident: Dictionary) -> Array:
	var first: String = anchors[0]
	var last: String = anchors[-1]
	var left: float = draft.nodes[members[0]].at.x
	var right: float = draft.nodes[members[-1]].at.x
	var has_input := false
	for joint: String in anchors:
		for track: Track in incident[joint]:
			var other := track.to if track.from == joint else track.from
			if P.matter(track.kind) or draft.nodes[other].role != B.TERMINAL:
				continue
			var x: float = draft.nodes[other].at.x
			if x < left:
				left = x
				first = joint
				has_input = true
			elif x >= right:
				right = x
				last = joint
	if first == last and anchors.size() > 1:
		if has_input:
			last = anchors[-2] if first == anchors[-1] else anchors[-1]
		else:
			first = anchors[1] if last == anchors[0] else anchors[0]
	return [first, last]


func _orient_matter(matter: Dictionary, start: String, finish: String) -> void:
	for first: Track in matter[start]:
		var leg := first
		var at := start
		while at != finish and leg != null:
			if leg.to == at:
				_reverse_leg(leg)
			at = leg.to
			var following: Array = matter[at]
			leg = null if following.size() != 2 else following[1 if following[0] == leg else 0]


func _reaches(start: String, finish: String, forward: Dictionary) -> bool:
	var pending := [start]
	var seen := {}
	while not pending.is_empty():
		var at: String = pending.pop_back()
		if at == finish:
			return true
		if seen.has(at):
			continue
		seen[at] = true
		for leg: Track in forward[at]:
			pending.append(leg.to)
	return false


func _stage_interactions(draft: Diagram, incident: Dictionary) -> void:
	# A radiated boson leaves at its terminal even when its path points back across the page.
	for track in tracks:
		if not P.matter(track.kind) and draft.nodes[track.from].get("radiation_exit", false):
			track.reverse()
	_orient_radiation_forks(draft, incident)
	var cycles: Array[Track] = []
	for track in tracks:
		var internal: bool = draft.nodes[track.from].role == B.JUNCTION and draft.nodes[track.to].role == B.JUNCTION
		var delta := track.points[-1] - track.points[0]
		if _is_cycle(track, incident):
			cycles.append(track)
			track.mode = NETWORK
		elif internal and not P.matter(track.kind) and absf(delta.x) <= maxf(35.0, absf(delta.y) * 0.25) \
				and _through_rail(incident[track.from], track.from, track) \
				and _through_rail(incident[track.to], track.to, track):
			track.mode = EXCHANGE
	_stage_matter_loop(cycles, incident)


static func pace(kind: String) -> float:
	var baseline := 1.0 + (FERMION_WEIGHT if P.matter(kind) else 0.0)
	return baseline + MASS_WEIGHT * log(1.0 + P.rest_mass(kind) / MASS_SCALE_MEV)


func _leg_time(track: Track) -> Vector2:
	var distance := maxf(track.distance, 94.0)
	if not P.matter(track.kind):
		# Compare screen distance, not the extra length drawn by each wiggle.
		distance = maxf(track.chord_distance, 94.0)
		var tail := track.packet_length() * track.chord_distance / maxf(track.distance, 0.01)
		return Vector2((distance + tail) * pace(track.kind), distance)
	return Vector2(distance * pace(track.kind), distance)


func _pulse_span(track: Track, span: float) -> float:
	return span * sqrt(pace(track.kind)) * (1.0 + track.packet_length() / maxf(track.distance, 1.0))


func _event_time(id: String, incident: Dictionary, times: Dictionary) -> Vector2:
	if not times.has(id):
		var arrival := Vector2.ZERO
		for track: Track in incident[id]:
			if track.mode == TRAVEL and track.to == id:
				arrival = arrival.max(_event_time(track.from, incident, times) + _leg_time(track))
		times[id] = arrival
	return times[id]


func _orient_radiation_forks(draft: Diagram, incident: Dictionary) -> void:
	# A radiating rail feeds its boson-only fork even if that fork bends back on the page.
	for id: String in incident:
		var legs: Array = incident[id]
		if legs.size() < 3 or legs.any(func(t: Track) -> bool: return P.matter(t.kind)):
			continue
		var feeders := legs.filter(func(t: Track) -> bool:
			var other := t.to if t.from == id else t.from
			return (_through_rail(incident[other], other, t)
				and incident[other].any(func(leg: Track) -> bool: return P.matter(leg.kind))))
		if feeders.size() != 1:
			continue
		var feeder: Track = feeders[0]
		var rail: String = feeder.to if feeder.from == id else feeder.from
		var arms := legs.filter(func(t: Track) -> bool: return t != feeder)
		if not arms.all(func(t: Track) -> bool:
			var other := t.to if t.from == id else t.from
			return draft.nodes[other].role == B.TERMINAL and draft.nodes[other].at.x > draft.nodes[rail].at.x):
			continue
		if feeder.from == id:
			feeder.reverse()
		for arm: Track in arms:
			if arm.to == id:
				arm.reverse()


func _through_rail(legs: Array, id: String, branch: Track) -> bool:
	if legs.size() != 3:
		return false
	return legs.filter(func(t: Track) -> bool: return t != branch and t.to == id).size() == 1


func _stage_matter_loop(cycle: Array[Track], incident: Dictionary) -> void:
	# A four-vertex matter box can stage a split and reunion between gauge legs.
	# More complicated loops still use the network sketch.
	if cycle.size() != 4 or not cycle.all(func(t: Track) -> bool: return P.matter(t.kind)):
		return
	var vertices := {}
	for track in cycle:
		vertices[track.from] = vertices.get(track.from, 0) + 1
		vertices[track.to] = vertices.get(track.to, 0) - 1
	if vertices.size() != 4 or vertices.values().count(2) != 1 or vertices.values().count(-2) != 1:
		return
	var feeder: Track
	var entrance: String
	for id: String in vertices:
		var legs: Array = incident[id].filter(func(t: Track) -> bool: return t not in cycle)
		if legs.size() != 1 or P.matter(legs[0].kind):
			return
		if vertices[id] == 2:
			feeder = legs[0]
			entrance = id
		elif vertices[id] == -2 and legs[0].from != id:
			return
	if feeder.from == entrance:
		feeder.reverse()
	feeder.mode = TRAVEL
	for track in cycle:
		track.mode = TRAVEL


func _sync_exchange(track: Track, incident: Dictionary) -> bool:
	# Prefer top to bottom, but don't send backwards in time on uneven or crossing rails.
	var reverse := track.points[0].y > track.points[-1].y
	var candidates: Array[Vector2] = []
	for _attempt in 2:
		var launch := _rail_contact(incident, track.to if reverse else track.from, true)
		var receive := _rail_contact(incident, track.from if reverse else track.to, false)
		candidates.append(Vector2(launch, receive))
		reverse = not reverse
	var choice := 0
	if _contact_span(candidates[0]) < MIN_CONTACT and _contact_span(candidates[1]) > _contact_span(candidates[0]):
		choice = 1
	var window := candidates[choice]
	if _contact_span(window) <= 0.0:
		return false
	if reverse != (choice == 1):
		track.reverse()
	track.begin = window.x
	track.end = window.y
	track.contact = true
	var beat := CONTACT_BEAT * sqrt(pace(track.kind))
	if _contact_span(window) < beat:
		_contacts.append(Vector3(window.x, window.y, beat))
	return true


func _contact_span(window: Vector2) -> float:
	return window.y - window.x if window.x >= 0.0 else -1.0


func _rail_contact(incident: Dictionary, id: String, incoming: bool) -> float:
	var legs: Array = incident[id].filter(func(t: Track) -> bool:
		return t.mode == TRAVEL and (t.to if incoming else t.from) == id)
	if legs.size() != 1:
		return -1.0
	var rail: Track = legs[0]
	if not P.matter(rail.kind):
		return rail.end if incoming else rail.begin
	var radius := _particle_radius(P.shape(rail.kind))
	var reach := radius + Notation.STROKE_WIDTH * 0.5 if incoming else radius
	var slice := minf(0.5, reach / maxf(1.0, rail.distance))
	return lerpf(rail.begin, rail.end, 1.0 - slice if incoming else slice)


func _merge_contacts() -> void:
	_contacts.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	var merged: Array[Vector3] = []
	for window in _contacts:
		if not merged.is_empty() and window.x <= merged[-1].y:
			merged[-1].y = maxf(window.y, merged[-1].y)
			merged[-1].z = maxf(window.z, merged[-1].z)
		else:
			merged.append(window)
	_contacts = merged


func playback_at(story_time: float) -> float:
	# Stretch the brief contact window on the shared clock without stopping either rail.
	var extra := 0.0
	for window in _contacts:
		var edge := minf(CONTACT_RAMP, (window.y - window.x) * 0.55)
		var ramp := smoothstep(window.x - edge, window.y + edge, story_time)
		extra += maxf(0.0, window.z - (window.y - window.x)) * ramp
	return (story_time + extra) / SPEED


func story_at(playback_time: float) -> float:
	if _contacts.is_empty():
		return playback_time * SPEED
	var lo := 0.0
	var hi := playback_time * SPEED
	for i in 16:
		var mid := (lo + hi) * 0.5
		if playback_at(mid) < playback_time:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


func _is_cycle(track: Track, incident: Dictionary) -> bool:
	var pending := [track.from]
	var seen := {}
	while not pending.is_empty():
		var id: String = pending.pop_back()
		if id == track.to:
			return true
		if seen.has(id):
			continue
		seen[id] = true
		for link: Track in incident[id]:
			if link != track:
				pending.append(link.to if link.from == id else link.from)
	return false


func entrance(elapsed: float) -> float:
	return smoothstep(0.0, LEAD, elapsed)


func opacity(elapsed: float) -> float:
	return lerpf(1.0, 0.22, entrance(elapsed))


func draw(canvas: Node2D, elapsed: float, offset := Vector2.ZERO) -> void:
	canvas.draw_set_transform(offset)
	for track in tracks:
		var alpha := track.alpha_at(elapsed)
		if alpha <= 0.0 or track.contact:
			continue
		var phase := track.progress_at(elapsed)
		if not P.matter(track.kind):
			_draw_boson(canvas, track, phase, alpha)
			continue
		if track.mode != TRAVEL:
			# A short trail stays on the stroke, without timing the adjacent particles.
			for i in range(3, 0, -1):
				var tail := phase - i * 0.055
				if tail > 0.0:
					var tint := Notation.stroke_ink(track.kind, _board, Color(Paper.INK, alpha * (0.45 - i * 0.08)))
					canvas.draw_circle(track.at(tail), 5.5 - i, tint, true, -1, true)
		_draw_particle(canvas, track, phase, alpha, offset)
	# Put the rounded front over the particles' paper outlines at contact.
	for track in tracks:
		var alpha := track.alpha_at(elapsed)
		if track.contact and alpha > 0.0:
			var clearing := clampf((elapsed - track.end) / track.contact_clear_time(), 0.0, 1.0)
			_draw_boson(canvas, track, track.progress_at(elapsed), alpha, clearing)
	canvas.draw_set_transform(Vector2.ZERO)


func _draw_boson(canvas: Node2D, track: Track, phase: float, alpha: float, clearing := 0.0) -> void:
	var ink := Notation.stroke_ink(track.kind, _board, Color(Paper.INK, alpha))
	if track.kind == P.HIGGS:
		Notation.draw_higgs(canvas, track.points, ink, Notation.STROKE_WIDTH, [], false,
			track.packet_range(phase, clearing))
		return
	if P.gluon(track.kind):
		var packets: Array[Vector2] = [track.packet_range(phase, clearing)]
		if track.kind in P.COLOR_CURLS and not track.stopped:
			packets.append(track.packet_range(phase, clearing, true))
		Notation.draw_gluon(canvas, track.points, track.kind, ink, Notation.STROKE_WIDTH, 8.0, _boson_phase, packets)
		return
	Notation.draw_ink_path(canvas, track.bright_segment(phase, clearing), ink, Notation.STROKE_WIDTH)
	if track.contact:
		canvas.draw_circle(track.at(phase), Notation.STROKE_WIDTH * 0.5, ink, true, -1, true)


func _draw_particle(canvas: Node2D, track: Track, phase: float, alpha: float, offset: Vector2) -> void:
	var at := track.at(phase)
	var ink := Color(Paper.INK, alpha)
	var paper := Color(Paper.PAPER, alpha)
	var shape := P.shape(track.kind)
	canvas.draw_circle(at, _particle_radius(shape) + 2.5, paper, true, -1, true)
	if P.neutrino(track.kind):
		Notation.draw_neutral_marker(canvas, at, Notation.ELECTRON_RADIUS, ink)
		return
	if shape == P.QUARK:
		canvas.draw_set_transform(at + offset, 0.0, Vector2.ONE * QUARK_MARKER_SCALE)
		Notation.terminal(canvas, Vector2.ZERO, track.kind, ink, paper, _board)
		canvas.draw_set_transform(offset)
	else:
		Notation.terminal(canvas, at, track.kind, ink, paper, _board)
	if _board.get("directed", false) and shape == B.CIRCLE:
		canvas.draw_line(at - Vector2(5, 0), at + Vector2(5, 0), paper, 2.4, true)
		if track.antiparticle:
			canvas.draw_line(at - Vector2(0, 5), at + Vector2(0, 5), paper, 2.4, true)


static func _particle_radius(shape: String) -> float:
	match shape:
		P.QUARK: return Notation.QUARK_RADIUS * QUARK_MARKER_SCALE
		_: return Notation.ELECTRON_RADIUS
