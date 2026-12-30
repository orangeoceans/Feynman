extends RefCounted
## Edge kinds describe whole particles, including bundles and color-flow marks.

const B := preload("res://src/game/boards.gd")
const DASH := "dash"
const W := "w"
const Z := "z"
const HIGGS := "higgs"
const CURL := "curl"
const NU_E := "nu_e"
const NU_M := "nu_m"
const NU_T := "nu_t"
const TAU := "tau"
const CHARGED_LEPTONS := [B.CIRCLE, B.TRIANGLE, TAU]
const NEUTRINO_FLAVORS := [NU_E, NU_M, NU_T]
const QUARK := "quark"
const CHARM := "charm"
const STRANGE := "strange"
const UP := "up"
const DOWN := "down"
const TOP := "top"
const BOTTOM := "bottom"
const UP_TYPE_QUARKS := [UP, CHARM, TOP]
const DOWN_TYPE_QUARKS := [DOWN, STRANGE, BOTTOM]
const HUES := ["r", "g", "b"]
const COLORS := {"r": Color("#ff7777"), "g": Color("#b1e45d"), "b": Color("#7493ff")}
const COLORED_QUARKS := ["qr", "qg", "qb"]
const FLAVORED_COLORS := ["up:r", "up:g", "up:b", "down:r", "down:g", "down:b",
	"charm:r", "charm:g", "charm:b", "strange:r", "strange:g", "strange:b",
	"top:r", "top:g", "top:b", "bottom:r", "bottom:g", "bottom:b"]
const COLOR_CURLS := ["rg", "gr", "rb", "br", "gb", "bg"]
const MASS_MEV := {
	B.CIRCLE: 0.511, B.SOLID: 0.511, B.TRIANGLE: 105.7, TAU: 1776.86, UP: 2.2,
	QUARK: 2.2, DOWN: 4.7, STRANGE: 93.0, CHARM: 1270.0, BOTTOM: 4180.0, TOP: 172760.0,
	W: 80370.0, Z: 91190.0, HIGGS: 125000.0,
}


static func rest_mass(kind: String) -> float:
	# Generic and colored quarks use the same light-quark stand-in. Neutrino masses
	# are negligible at this scale and are not assigned by flavor in the replay.
	return MASS_MEV.get(quark_flavor(kind), 0.0)


static func neutrino(kind: String) -> bool:
	return kind == DASH or kind in NEUTRINO_FLAVORS


static func matter(kind: String) -> bool:
	return kind == B.SOLID or kind in CHARGED_LEPTONS or neutrino(kind) or quark(kind)


static func electrically_charged(kind: String) -> bool:
	return kind == W or (matter(kind) and not neutrino(kind))


static func upper_doublet_member(kind: String) -> bool:
	return neutrino(kind) or quark_flavor(kind) in UP_TYPE_QUARKS


static func quark(kind: String) -> bool:
	var flavor := quark_flavor(kind)
	return flavor == QUARK or flavor in UP_TYPE_QUARKS or flavor in DOWN_TYPE_QUARKS


static func quark_flavor(kind: String) -> String:
	if kind in COLORED_QUARKS:
		return QUARK
	return kind.get_slice(":", 0) if kind in FLAVORED_COLORS else kind


static func quark_color(kind: String) -> String:
	if kind in COLORED_QUARKS:
		return kind[1]
	return kind.get_slice(":", 1) if kind in FLAVORED_COLORS else ""


static func gluon(kind: String) -> bool:
	return kind == CURL or kind in COLOR_CURLS


static func generation(kind: String) -> int:
	kind = quark_flavor(kind)
	if kind in [CHARM, STRANGE, B.TRIANGLE, NU_M]:
		return 2
	return 3 if kind in [TOP, BOTTOM, TAU, NU_T] else 1


static func shape(kind: String) -> String:
	if quark(kind):
		return QUARK
	if kind == B.WAVE:
		return B.WAVE
	if gluon(kind):
		return CURL
	return B.CIRCLE


static func choices(kind: String, species: Array) -> Array:
	if kind == B.SOLID or kind == DASH:
		return species.filter(func(k: String) -> bool: return neutrino(k) == (kind == DASH))
	return [kind]


# Relative orientation at a vertex. Boson arrows in the colored chapter
# denote color and anticolor, not momentum, and reverse at the other end.
static func leg(kind: String, outgoing: bool, directed: bool, w_charge := false) -> String:
	if kind in COLOR_CURLS:
		return kind if outgoing else kind[1] + kind[0]
	if directed and (matter(kind) or (kind == W and w_charge)):
		return kind + (">" if outgoing else "<")
	return kind


static func pair(kind: String, directed: bool, w_charge := false) -> Array:
	return [leg(kind, false, directed, w_charge), leg(kind, true, directed, w_charge)]


static func signatures(board: Dictionary) -> Array:
	var result: Array = []
	var directed: bool = board.directed
	var w_charge: bool = board.get("w_charge", false)
	# The displayed W arrow points opposite the stored stroke.
	var emit_w_minus := leg(W, false, directed, w_charge)
	var absorb_w_minus := leg(W, true, directed, w_charge)
	for kind: String in board.species:
		if not neutrino(kind):
			result.append(pair(kind, directed) + [B.WAVE])
		if Z in board.forces:
			result.append(pair(kind, directed) + [Z])
		if CURL in board.forces and quark(kind):
			result.append(pair(kind, directed) + [CURL])
	if HIGGS in board.forces:
		# Tree-level couplings in the mass basis, with massless neutrinos.
		for kind: String in board.species:
			if kind in CHARGED_LEPTONS or quark(kind):
				result.append(pair(kind, directed) + [HIGGS])
		for vector in [W, Z]:
			if vector in board.forces:
				var legs := pair(vector, directed, w_charge)
				result.append(legs + [HIGGS])
				result.append(legs + [HIGGS, HIGGS])
		result.append([HIGGS, HIGGS, HIGGS])
		result.append([HIGGS, HIGGS, HIGGS, HIGGS])
	if W in board.forces:
		for first: String in board.species:
			for second: String in board.species:
				var lepton := first in CHARGED_LEPTONS and second in NEUTRINO_FLAVORS
				var drops_charge := quark_flavor(first) in UP_TYPE_QUARKS \
					and quark_flavor(second) in DOWN_TYPE_QUARKS and quark_color(first) == quark_color(second)
				if not lepton and not drops_charge:
					continue
				result.append([leg(first, false, directed), leg(second, true, directed),
					absorb_w_minus if drops_charge else emit_w_minus])
				if directed:
					result.append([leg(second, false, true), leg(first, true, true),
						emit_w_minus if drops_charge else absorb_w_minus])
		if Z in board.forces:
			result.append([emit_w_minus, absorb_w_minus, Z])
	result.append([emit_w_minus, absorb_w_minus, B.WAVE])
	if CURL in board.forces:
		result.append_array([[CURL, CURL, CURL], [CURL, CURL, CURL, CURL]])
	if board.get("color", false):
		for tag: String in COLOR_CURLS:
			result.append(["q" + tag[0] + "<", "q" + tag[1] + ">", tag])
			for kind: String in board.species:
				if kind in FLAVORED_COLORS and quark_color(kind) == tag[0]:
					var out := quark_flavor(kind) + ":" + tag[1]
					if out in board.species:
						result.append([leg(kind, false, directed), leg(out, true, directed), tag])
		result.append_array([["rg", "gb", "br"], ["rb", "bg", "gr"]])
		# Four off-diagonal SU(3) gluons give a nonzero commutator pairing
		# when their outgoing color-flow labels form two conjugate pairs.
		var pairs := [["rg", "gr"], ["rb", "br"], ["gb", "bg"]]
		for i in pairs.size():
			for j in range(i, pairs.size()):
				result.append(pairs[i] + pairs[j])
	return result
