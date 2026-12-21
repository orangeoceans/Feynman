extends RefCounted
## Known legal drawings by stable level ID, not used by the game.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")


static func solutions() -> Dictionary:
	return {
		"o-solid-continuation": [["lp", "rp"]],
		"o-wave-continuation": [["lp", "rp"]],
		"o-photon-stub": [["j", "p"]],
		"o-corner": [["j", "b", B.SOLID]],
		"o-emission": [["j", "p"]],
		"o-annihilation": [["tl", "a"], ["bl", "a"], ["tr", "b"], ["br", "b"]],
		"o-staircase": [["a", "pa"], ["b", "pb"], ["c", "pc"], ["d", "e", B.SOLID]],
		"o-box": [["a", "b"], ["d", "c"], ["b", "rt", B.WAVE], ["c", "rb"]],
		"o-five-vertex": [["a", "b"], ["b", "c"], ["c", "d"], ["d", "e"], ["e", "a"], ["c", "e", B.WAVE]],
		"o-diamond": [["a", "b"], ["b", "c"], ["c", "d"], ["d", "a"], ["b", "d", B.WAVE]],
		"o-three-rings": [["l", "ll"], ["lt", "ul"], ["lr", "lb"], ["ut", "ub"], ["ur", "rl"], ["rr", "r"]],
		"o-arc": [["a", "b"]],
		"o-nested": [["il", "it"], ["it", "ir"], ["ir", "ib"], ["ib", "il"],
			["l", "ol", B.WAVE], ["ot", "it"], ["ob", "ib"], ["or", "r"]],
		# Antiparticles and Crossing
		"a-arrow": [["lp", "rp"]],
		"a-opposite-pair": [["a", "tl"], ["tr", "b"]],
		"a-exchange": [["tlp", "a"], ["a", "trp"], ["brp", "b"], ["b", "blp"]],
		"a-three-rails": [["a", "b"], ["c", "d"]],
		"a-fold": [["tl", "a"], ["a", "b"], ["b", "c"], ["c", "bl"]],
		"a-mirror": [["tr", "a"], ["a", "b"], ["b", "c"], ["c", "br"], ["ml", "b", B.WAVE]],
		"a-ring": [["li", "lt"], ["lt", "lm"], ["lm", "lb"], ["lb", "lo"],
			["ri", "rb"], ["rb", "rm"], ["rm", "rt"], ["rt", "ro"],
			["t", "ul"], ["ul", "dl"], ["dl", "b"], ["b", "dr"], ["dr", "ur"], ["ur", "t"],
			["lp", "lm", B.WAVE], ["rm", "rp"], ["lt", "ul"], ["lb", "dl"], ["rt", "ur"], ["rb", "dr"]],
		"a-weave": _strand(["l", "a", "b", "h", "d", "f", "g", "m", "i", "j", "c", "e",
			"k", "t", "v", "o", "q", "p", "n", "s", "z", "u", "r", "out"]),
		"a-triangle": [["b", "c"], ["c", "e"], ["e", "b"], ["d", "f"], ["f", "g"], ["g", "l"],
			["a", "b", B.WAVE], ["c", "d"], ["e", "g"]],
		# Weak and Mixed Forces
		"w-muon": [["lower", "lowerrp", B.SOLID], ["upper", "lower", B.WAVE]],
		"w-dashed": [["lp", "rp", P.DASH]],
		"w-first-dash": [["nrp", "b", P.DASH]],
		"w-swap": [["top", "bottom", P.W]],
		"w-split": [["b", "erp", B.SOLID], ["b", "nrp", P.DASH]],
		"w-charged-rails": [["upper", "lower", B.WAVE]],
		"w-z-first": [["a", "r", P.Z]],
		"w-z-gauge-rails": [["tr", "br", P.Z]],
		"w-z-neutrino-rails": [["top", "bottom", P.Z]],
		"w-photon-vertex": [["l", "j", P.W], ["j", "r"]],
		"w-z-gauge-loop": [["a", "bl", B.SOLID], ["tr", "b", P.DASH], ["a", "left", P.Z], ["right", "b"],
			["right", "t", P.W], ["left", "d"]],
		"w-z-neutrino-loop": [["l", "a", P.Z], ["t", "a", P.DASH], ["a", "b"], ["t", "b", P.Z]],
		"w-z-finale": [["n_in", "n_t", P.DASH], ["n_t", "n_tr"], ["n_tr", "n_m"],
			["n_m", "n_r"], ["n_r", "n_out"], ["n_in", "e_t", P.Z], ["n_t", "n_m"], ["n_tr", "box_tl"],
			["box_br", "n_out"], ["n_r", "e_out"], ["e_in", "loop_tl"], ["loop_br", "e_b"],
			["e_in", "e_t", B.SOLID], ["e_t", "e_m"], ["e_m", "e_b"], ["e_b", "e_br"], ["e_br", "e_out"],
			["box_tl", "box_tr"], ["box_tr", "box_br"], ["box_br", "box_bl"], ["box_bl", "box_tl"],
			["loop_tl", "loop_tr", P.DASH], ["loop_tr", "loop_br"], ["loop_br", "loop_bl"], ["loop_bl", "loop_tl"]],
		"w-photon": [["prp", "c", B.WAVE]],
		"w-radiate": [["c", "b", P.W], ["prp", "c", B.WAVE]],
		"w-radiation-choice": [["prp", "c", B.WAVE], ["zrp", "b", P.Z], ["a", "d"]],
		"w-p1": [["t0", "b0", P.W]],
		"w-p3": [["mlp", Vector2(390, 285)], ["@0", "mrp", P.DASH],
			["@0", Vector2(578, 391), P.W], ["@2", "nrp", P.DASH],
			["@2", Vector2(733, 426), B.SOLID], ["@4", "erp"], ["@4", "php", B.WAVE]],
		# Strong Force
		"s-photon-exchange": [["t", "b"]],
		"s-three-photon-rails": [["t", "ml"], ["mr", "b"]],
		"s-quark-annihilation": [["a", "bl", "qr"], ["tr", "b", "qb"], ["a", "b", B.WAVE]],
		"s-color-transfer": [["a", "b", "rb"]],
		"s-color-cascade": [["t", "ml", "rg"], ["mr", "b", "rb"]],
		"s-quark-radiation": [["tr", "b", "qg"], ["b", "c"], ["c", "qr", "qr"],
			["gp", "c", "rg"], ["a", "b", B.WAVE]],
		"s-color-relay": [["lt", "rt", "qg"], ["rb", "lb"], ["lt", "lu", "rg"],
			["ld", "lb"], ["rt", "ru", "gb"], ["rd", "rb"], ["lu", "a", "qr"],
			["a", "ld"], ["b", "ru", "qb"], ["rd", "b"], ["a", "b", B.WAVE]],
		"s-quark-loops": [["al", "lp", "rb"], ["al", "at", "qb"], ["at", "ar"],
			["ar", "ab", "qr"], ["ab", "al"], ["at", "ab", B.WAVE],
			["cl", "ar", "rb"], ["bp", "cb", "gb"], ["bl", "cr", "rg"],
			["cl", "cb", "qb"], ["cb", "cr", "qg"], ["cr", "cl", "qr"],
			["bl", "bt", "qg"], ["bt", "br"], ["br", "bb", "qr"], ["bb", "bl"],
			["bt", "bb", B.WAVE], ["rp", "br", "rg"]],
		# Quark Color
		"c-split": [["l", "a", "gb"]],
		"c-four-gluons": [["tl", "a", "gb"], ["a", "br"]],
		"c-double-arc": [["tl", "a", "rg"], ["bl", "a", "gb"], ["b", "tr", "rg"], ["b", "br", "gb"]],
		"c-fusion": [["b", "t", "qr"], ["t", "a", "rg"], ["a", "b", "rb"], ["p", "a", "gb"]],
		"c-diamond": [["tl", "t", "rg"], ["t", "tr"], ["b", "bl", "gb"], ["br", "b"],
			["ml", "l"], ["r", "mr"], ["l", "t"], ["t", "r"], ["l", "b", "rb"], ["b", "r"],
			["ql", "qt", "qb"], ["qt", "qr"], ["qr", "qb", "qr"], ["qb", "ql"]],
		# Generation and Flavor
		"f-strands": [["lp", "rp", P.CHARM]],
		"f-dots": [["lp", "rp", P.STRANGE]],
		"f-pilot": [["top", "toprp", P.STRANGE]],
		"f-bottom": [["top", "toprp", P.BOTTOM], ["top", "bottom", P.W]],
		"f-p1": [["a", "b", P.CHARM]],
		"f-p2": [["t", "trp", P.DOWN]],
		"f-p3": [["t0", "b0", P.W]],
	}


static func _strand(ids: Array) -> Array:
	var moves := []
	for i in range(ids.size() - 1):
		moves.append([ids[i], ids[i + 1]])
	return moves


static func practice_alternatives() -> Dictionary:
	return {
		"a-flip": [
			[["tlp", "a", B.SOLID], ["blp", "b"], ["c", "b", B.WAVE], ["a", "pp"]],
		],
		"o-p3": [
			[["blp", Vector2(416, 451)], ["trp", Vector2(697, 247)], ["brp", Vector2(702, 442)],
				["a", "@1", B.SOLID], ["@1", "@2"], ["@2", "@0"], ["@0", "a"]],
		],
		"a-p3": [[["tlp", Vector2(409, 350)], ["@0", "blp"],
			["brp", Vector2(711, 350)], ["@2", "trp"], ["@0", "@2", B.WAVE]]],
		"w-p2": [[["t0", "m0", P.Z], ["m1", "b0"]],
			[["t0", "m1", P.Z], ["m0", "b0", B.WAVE]],
			[["t0", "m1", P.Z], ["m0", "b0"]]],
		"w-p3": [
			[["mlp", Vector2(388, 285)], ["@0", "php", B.WAVE],
				["@0", Vector2(549, 278), B.SOLID], ["@2", "mrp", P.DASH],
				["@2", Vector2(715, 388), P.W], ["@4", "nrp", P.DASH], ["@4", "erp", B.SOLID]],
			[["mlp", Vector2(391, 286)], ["@0", "mrp", P.DASH],
				["@0", Vector2(555, 353), P.W], ["@2", "php", B.WAVE],
				["@2", Vector2(714, 385), P.W], ["@4", "nrp", P.DASH], ["@4", "erp", B.SOLID]],
		],
	}


static func retired() -> Dictionary:
	return {
		"a-pair": [["tlp", "a", B.SOLID], ["a", "blp"]],
		"o-bridge": [["upper", "lower"]],
		"o-loop": [["a", "b"], ["b", "c"], ["c", "d"], ["d", "a"]],
		"o-loop-rail": [["upper", "a", B.WAVE], ["a", "b", B.SOLID], ["b", "c"], ["c", "d"], ["d", "a"]],
	}
