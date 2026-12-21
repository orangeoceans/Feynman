extends RefCounted
## Former campaign boards retained for testing custom-level editing mechanics.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")


static func flexible_fork() -> Dictionary:
	var board := B.make([P.CURL], P.CURL, 3)
	board.merge({"id": "s-p2", "chapter": 3, "species": [P.QUARK], "forces": [P.CURL],
		"directed": false, "free_four_way": true})
	for spec: Array in [["l1", 164, 230], ["l2", 164, 470], ["r1", 956, 168],
			["r2", 956, 350], ["r3", 956, 532]]:
		var id: String = spec[0]
		B.node(board, id, spec[1], spec[2], B.TERMINAL, P.CURL)
		B.node(board, id + "p", spec[1] + (104 if spec[1] < 560 else -104), spec[2], B.PORT)
		board.fixed.append([id, id + "p", P.CURL])
	return board


static func color_tag() -> Dictionary:
	var board := B.make(P.COLORED_QUARKS + ["rg", "rb", "gb"], "rb")
	board.merge({"id": "c-p2", "chapter": 4, "species": [B.CIRCLE] + P.COLORED_QUARKS,
		"forces": [B.WAVE], "directed": true, "color": true, "tag": ["anti", "b"]})
	B.node(board, "a", 364, 350, B.JUNCTION)
	B.node(board, "b", 585, 350, B.JUNCTION)
	B.node(board, "q", 775, 256, B.JUNCTION)
	for spec: Array in [["tl", 164, 231, B.CIRCLE, true], ["bl", 164, 469, B.CIRCLE, false],
			["qr", 956, 188, "qg", false], ["g", 956, 322, "rg", false],
			["anti", 956, 501, P.QUARK, true]]:
		B.node(board, spec[0], spec[1], spec[2], B.TERMINAL, spec[3])
		board.nodes[spec[0]].outgoing = spec[4]
	board.fixed = [["a", "b", B.WAVE], ["b", "q", B.SOLID], ["tl", "a", B.CIRCLE],
		["a", "bl", B.CIRCLE], ["q", "qr", "qg"]]
	return board
