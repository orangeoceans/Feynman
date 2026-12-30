extends RefCounted
## Symbols describe the locally missing particles, never a particular solution.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")

# Sort each possible set of legs before combining it. A required lepton and
# neutrino stay distinct, while two alternative pairs yield two half circles.
enum { BLOCKED = 0, LEPTON = 1, NEUTRINO = 2, QUARK = 4, UP = 8,
	PHOTON = 16, WEAK = 32, GLUON = 64, DEFAULT = 128, HIGGS = 256 }
const EITHER_LEPTON := LEPTON | NEUTRINO
const EITHER_QUARK := QUARK | UP

var _fallback: Array
var _options: Array


func _init(fallback: Array, options := []) -> void:
	_fallback = fallback
	_options = options


func at(step: int) -> Array:
	return _fallback if step < 0 or _options.is_empty() else _options[step % _options.size()]


static func symbol(leg: String) -> int:
	var kind := leg.trim_suffix(">").trim_suffix("<")
	if kind == P.HIGGS:
		return HIGGS
	if kind == B.WAVE:
		return PHOTON
	if kind in [P.W, P.Z]:
		return WEAK
	if P.gluon(kind):
		return GLUON
	if P.quark(kind):
		return UP if P.upper_doublet_member(kind) else QUARK
	return NEUTRINO if P.neutrino(kind) else LEPTON


static func plain(count: int, value := DEFAULT) -> Array:
	var slots := []
	slots.resize(count)
	slots.fill(value)
	return slots


# Keep unrelated choices together. For example a gluon can meet two quarks
# or two gluons, but the symbols must never suggest one of each.
static func combine(count: int, choices: Array):
	var fallback := plain(count, BLOCKED)
	var groups := {}
	for legs: Array in choices:
		var row := legs.map(symbol)
		row.sort()
		while row.size() < count:
			row.append(DEFAULT)
		var families := row.map(_family)
		if not groups.has(families):
			groups[families] = row.duplicate()
		for i in count:
			groups[families][i] |= row[i]
			fallback[i] |= row[i]
	return new(fallback, groups.values())


static func _family(kind: int) -> int:
	if kind & EITHER_LEPTON:
		return EITHER_LEPTON
	if kind & EITHER_QUARK:
		return EITHER_QUARK
	return kind


static func opening(board: Dictionary, links: Array, edges: Array, count: int, mismatch := false):
	var needs := [LEPTON, LEPTON, PHOTON]
	if count + links.size() != needs.size():
		return new(plain(count))
	for index: int in links:
		needs.erase(symbol(edges[index][2]))
	var palette: Array = board.tools.map(symbol)
	if mismatch or not needs.all(func(kind): return kind in palette):
		return new(plain(count, BLOCKED))
	return new(needs)
