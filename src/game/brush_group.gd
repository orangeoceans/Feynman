extends RefCounted
## One palette tab. Each row of properties describes a brush the level actually offers.

const P := preload("res://src/game/particles.gd")
const Slots := preload("res://src/game/connection_slots.gd")
const ORDER := [Slots.LEPTON, Slots.QUARK, Slots.PHOTON, Slots.WEAK, Slots.GLUON, Slots.HIGGS]
enum { GENERATION, MEMBER, COLOR, BOSON, PAIR }
const VALUES := [[1, 2, 3], [P.DOWN, P.UP], P.HUES, [P.W, P.Z], P.COLOR_CURLS]

var symbol: int
var selected: String
var properties := {}
var options := {}
var option_start := {}
var option_count := 0
var charges := false


static func family(brush: String) -> int:
	var icon := Slots.symbol(brush)
	if icon & Slots.EITHER_LEPTON:
		return Slots.LEPTON
	if icon & Slots.EITHER_QUARK:
		return Slots.QUARK
	return icon


func _init(icon: int, tools: Array, show_charge: bool) -> void:
	symbol = icon
	selected = tools[0]
	charges = show_charge and icon == Slots.QUARK and P.quark_flavor(selected) != P.QUARK
	for kind: String in tools:
		match icon:
			Slots.LEPTON, Slots.QUARK:
				properties[kind] = {GENERATION: P.generation(kind),
					MEMBER: P.UP if P.upper_doublet_member(kind) else P.DOWN,
					COLOR: P.quark_color(kind)}
			Slots.WEAK:
				properties[kind] = {BOSON: kind}
			Slots.GLUON:
				properties[kind] = {PAIR: kind}
			_:
				properties[kind] = {}
	for key: int in properties[selected]:
		var values: Array = VALUES[key].filter(func(value):
			return tools.any(func(kind): return properties[kind][key] == value))
		# Leave out conventions that haven't been introduced yet.
		if values.is_empty() or (key == GENERATION and values == [1]) \
				or (key == MEMBER and values == [P.DOWN] and not charges):
			continue
		options[key] = values
		option_start[key] = option_count
		option_count += values.size()


# Respect the tapped property first. For sparse palettes keep as many of
# the other settings as possible, without inventing a missing combination.
func choose(key: int, value) -> String:
	var best := selected
	var score := -1
	for kind: String in properties:
		if properties[kind][key] != value:
			continue
		var matches := 0
		for other: int in options:
			if properties[kind][other] == properties[selected][other]:
				matches += 1
		if matches > score:
			score = matches
			best = kind
	return best
