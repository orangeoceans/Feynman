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
		"w-neutral": [["top", "bottom", P.Z]],
		"w-sideways": [["z", "b", P.Z]],
		"w-photon": [["prp", "c", B.WAVE]],
		"w-radiate": [["c", "b", P.W], ["prp", "c", B.WAVE]],
		"w-radiate-z": [["c", "b", P.W], ["prp", "c", P.Z]],
		"w-radiation-choice": [["prp", "c", B.WAVE], ["zrp", "d", P.Z]],
		"w-p1": [["t0", "b0", P.W]],
		"w-p2": [["t0", "m0", P.Z], ["m1", "b0", B.WAVE]],
		"w-p3": [["mlp", Vector2(390, 285)], ["@0", "mrp", P.DASH],
			["@0", Vector2(578, 391), P.W], ["@2", "nrp", P.DASH],
			["@2", Vector2(733, 426), B.SOLID], ["@4", "erp"], ["@4", "php", B.WAVE]],
		"w-p3-z": [["mlp", Vector2(391, 286)], ["@0", "mrp", P.DASH],
			["@0", Vector2(555, 353), P.W], ["@2", "php", P.Z],
			["@2", Vector2(714, 385), P.W], ["@4", "nrp", P.DASH], ["@4", "erp", B.SOLID]],
		# Strong Force
		"s-bridge": [["top", "bottom", P.CURL]],
		"s-fork": [["curl", "b", P.CURL], ["trp", "b"], ["brp", "b"]],
		"s-four": [["tlp", "a", P.CURL], ["blp", "a"], ["trp", "a"], ["brp", "a"]],
		"s-capacities": [["l2p", "a"], ["r2p", "b"], ["r3p", "b"]],
		"s-rail": [["top", "bottom", P.CURL]],
		"s-mixed": [["php", "d", B.WAVE], ["g1p", "c", P.CURL]],
		"s-branch": [["c", "f", P.CURL], ["f", "g2p"]],
		"s-p1": [["a", "b", B.SOLID]],
		"s-p2": [["l1p", Vector2(418, 350)], ["l2p", "@0"], ["@0", Vector2(702, 350)],
			["@2", "r1p"], ["@2", "r2p"], ["@2", "r3p"]],
		"s-p3": [["b", Vector2(715, 234)], ["@0", "qtp"], ["@0", "g1p", P.CURL],
			["b", Vector2(715, 467), B.SOLID], ["@3", "qbp"], ["@3", "g2p", P.CURL]],
		# Quark Color
		"c-swap": [["top", "bottom", "rg"]],
		"c-choose": [["top", "bottom", "rb"]],
		"c-pass": [["tl", "ml", "rg"], ["mr", "br", "rb"]],
		"c-tag": [["rb", null, "qb"]],
		"c-retag": [["rb", null, "qr"]],
		"c-fork-example": [["known", "b", "rb"]],
		"c-fork": [["a", "b", "rb"]],
		"c-backward": [["f", "q", "bg"]],
		"c-p1": [["t0", "b0", "br"]],
		"c-p2": [["anti", null, "qr"], ["q", "g", "rg"]],
		"c-p3": [["inp", "a", "rg"], ["a", "b", "rb"], ["b", "r1p", "rg"], ["b", "r2p", "gb"], ["a", "r3p", "bg"]],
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
		"c-p2": [[["q", "g", "rg"], ["anti", "b", "qr"]]],
		"w-p3": [
			[["mlp", Vector2(388, 285)], ["@0", "php", B.WAVE],
				["@0", Vector2(549, 278), B.SOLID], ["@2", "mrp", P.DASH],
				["@2", Vector2(715, 388), P.W], ["@4", "nrp", P.DASH], ["@4", "erp", B.SOLID]],
			[["mlp", Vector2(391, 286)], ["@0", "mrp", P.DASH],
				["@0", Vector2(555, 353), P.W], ["@2", "php", B.WAVE],
				["@2", Vector2(714, 385), P.W], ["@4", "nrp", P.DASH], ["@4", "erp", B.SOLID]],
		],
		"w-p3-z": [[
			["mlp", Vector2(390, 285)], ["@0", "mrp", P.DASH], ["@0", Vector2(578, 391), P.W],
			["@2", "nrp", P.DASH], ["@2", Vector2(733, 426), B.SOLID], ["@4", "erp"], ["@4", "php", P.Z],
		]],
		"s-p2": [[["l1p", Vector2(390, 346)], ["l2p", "@0"], ["@0", Vector2(552, 390)],
			["@2", "r3p"], ["@2", Vector2(713, 273)], ["@4", "r1p"], ["@4", "r2p"]]],
		"s-p3": [[["b", Vector2(712, 234)], ["@0", "qtp"], ["b", "qbp"],
			["@0", Vector2(769, 350), P.CURL], ["@3", "g1p"], ["@3", "g2p"]]],
		"c-p1": [[["b0", "t0", "rb"]]],
	}


static func retired() -> Dictionary:
	return {
		"a-pair": [["tlp", "a", B.SOLID], ["a", "blp"]],
		"o-bridge": [["upper", "lower"]],
		"o-loop": [["a", "b"], ["b", "c"], ["c", "d"], ["d", "a"]],
		"o-loop-rail": [["upper", "a", B.WAVE], ["a", "b", B.SOLID], ["b", "c"], ["c", "d"], ["d", "a"]],
	}
