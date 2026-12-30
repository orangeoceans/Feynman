extends RefCounted
## Each external bundle is one color component of a singlet. A quark arrow
## follows the hadron's motion, an antiquark arrow runs against it.

const P := preload("res://src/game/particles.gd")

enum Fault { NONE, PARTICLE, FLOW, COLOR, CHARGE }


static func thirds(kind: String) -> int:
	return 2 if P.upper_doublet_member(kind) else -1


static func inspect(group: Dictionary, links: Dictionary, edges: Array, preview := []) -> Dictionary:
	var parts := []
	var colors := []
	var quarks := 0
	var total := 0
	var filled := 0
	var fault := Fault.NONE
	for id: String in group.legs:
		var contribution := 0
		var color := ""
		var edge: Array = edges[links[id][0]] if not links[id].is_empty() else preview
		if not edge.is_empty() and (id == edge[0] or id == edge[1]):
			if edge[2] in P.FLAVORED_COLORS:
				var quark: bool = (edge[0] == id) == group.incoming
				quarks += int(quark)
				color = P.quark_color(edge[2])
				contribution = thirds(edge[2]) * (1 if quark else -1)
				total += contribution
				filled += 1
			else:
				fault = Fault.PARTICLE
		colors.append(color)
		parts.append(contribution)
	var full := filled == parts.size()
	var pair := parts.size() == 2
	if full:
		if (quarks != 1 if pair else quarks not in [0, 3]):
			fault = Fault.FLOW
		elif colors.any(func(c): return colors.count(c) != (2 if pair else 1)):
			fault = Fault.COLOR
		elif total % 3 != 0 or (group.has("charge") and total != 3 * group.charge):
			fault = Fault.CHARGE
	return {"parts": parts, "colors": colors, "thirds": total, "full": full, "fault": fault}


static func message(group: Dictionary, state: Dictionary) -> String:
	var pair: bool = group.legs.size() == 2
	match state.fault:
		Fault.FLOW:
			return "Meson arrows run in opposite directions." if pair else "All three baryon arrows run together."
		Fault.COLOR:
			return "Match a color with its anticolor." if pair else "A baryon needs red, green and blue."
		Fault.CHARGE:
			return "Gold triangles pointing opposite ways cancel in pairs."
	return "Each line inside the bracket must be a quark or antiquark."
