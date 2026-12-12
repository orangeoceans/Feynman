extends RefCounted
## Edge kinds describe whole particles, including bundles and color-flow marks.

const B := preload("res://src/game/boards.gd")
const DASH := "dash"
const W := "w"
const Z := "z"
const CURL := "curl"
const NU_E := "nu_e"
const NU_M := "nu_m"
const QUARK := "quark"
const CHARM := "charm"
const STRANGE := "strange"
const UP := "up"
const DOWN := "down"
const BOTTOM := "bottom"
const HUES := ["r", "g", "b"]
const COLORS := {"r": Color("#bd3934"), "g": Color("#167958"), "b": Color("#245cca")}
const COLORED_QUARKS := ["qr", "qg", "qb"]
const COLOR_CURLS := ["rg", "gr", "rb", "br", "gb", "bg"]
const MASS_MEV := {
	B.CIRCLE: 0.511, B.SOLID: 0.511, B.TRIANGLE: 105.7, UP: 2.2,
	QUARK: 2.2, DOWN: 4.7, STRANGE: 93.0, CHARM: 1270.0, BOTTOM: 4180.0,
	W: 80370.0, Z: 91190.0,
}


static func rest_mass(kind: String) -> float:
	# Generic and colored quarks use the same light-quark stand-in. Neutrino masses
	# are negligible at this scale and are not assigned by flavor in the replay.
	return MASS_MEV.get(QUARK if kind in COLORED_QUARKS else kind, 0.0)


static func dashed(kind: String) -> bool:
	return kind in [DASH, NU_E, NU_M]


static func matter(kind: String) -> bool:
	return kind in [B.SOLID, B.CIRCLE, B.TRIANGLE, DASH, NU_E, NU_M, QUARK,
		CHARM, STRANGE, UP, DOWN, BOTTOM] or kind in COLORED_QUARKS


static func quark(kind: String) -> bool:
	return kind in [QUARK, CHARM, STRANGE, UP, DOWN, BOTTOM] or kind in COLORED_QUARKS


static func muon_family(kind: String) -> bool:
	return kind in [B.TRIANGLE, NU_M]


static func generation(kind: String) -> int:
	if kind in [CHARM, STRANGE, B.TRIANGLE, NU_M]:
		return 2
	return 3 if kind == BOTTOM else 1


static func shape(kind: String) -> String:
	if quark(kind):
		return QUARK
	if kind in [B.WAVE, CURL, B.TRIANGLE, NU_M]:
		return kind
	if kind in COLOR_CURLS:
		return CURL
	return NU_E if kind == NU_E else B.CIRCLE


static func choices(kind: String, species: Array) -> Array:
	if kind == B.SOLID or kind == DASH:
		return species.filter(func(k: String) -> bool: return dashed(k) == (kind == DASH))
	return [kind]


# Relative orientation at a vertex. Boson arrows in the colored chapter
# denote color and anticolor, not momentum, and reverse at the other end.
static func leg(kind: String, outgoing: bool, directed: bool) -> String:
	if kind in COLOR_CURLS:
		return kind if outgoing else kind[1] + kind[0]
	if directed and matter(kind):
		return kind + (">" if outgoing else "<")
	return kind


static func pair(kind: String, directed: bool) -> Array:
	return [leg(kind, false, directed), leg(kind, true, directed)]


static func signatures(board: Dictionary) -> Array:
	var result: Array = []
	var directed: bool = board.directed
	for kind: String in board.species:
		if not dashed(kind):
			result.append(pair(kind, directed) + [B.WAVE])
		if Z in board.forces:
			result.append(pair(kind, directed) + [Z])
		if CURL in board.forces and quark(kind):
			result.append(pair(kind, directed) + [CURL])
	if W in board.forces:
		var transitions := [[B.CIRCLE, NU_E], [B.TRIANGLE, NU_M]]
		for up: String in [UP, CHARM]:
			for down: String in [DOWN, STRANGE, BOTTOM]:
				transitions.append([up, down])
		for transition: Array in transitions:
			if transition[0] in board.species and transition[1] in board.species:
				result.append([leg(transition[0], false, directed), leg(transition[1], true, directed), W])
				if directed:
					result.append([leg(transition[1], false, true), leg(transition[0], true, true), W])
		result.append([W, W, B.WAVE])
	if CURL in board.forces:
		result.append_array([[CURL, CURL, CURL], [CURL, CURL, CURL, CURL]])
	if board.get("color", false):
		for tag: String in COLOR_CURLS:
			result.append(["q" + tag[0] + "<", "q" + tag[1] + ">", tag])
		result.append_array([["rg", "gb", "br"], ["rb", "bg", "gr"]])
	return result
