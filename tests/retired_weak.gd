extends RefCounted
## Exercise the companion replay with the former three-rail practice board.

const B := preload("res://src/game/boards.gd")
const P := preload("res://src/game/particles.gd")


static func dashed() -> Dictionary:
	var board := B.continuation(P.DASH, P.NU_E)
	board.merge({"id": "w-dashed", "chapter": 2, "species": [P.NU_E], "forces": [], "directed": false})
	return board


static func neighbors() -> Dictionary:
	var board := B.make([B.WAVE, P.W, P.Z], B.WAVE)
	board.merge({"id": "w-p2", "chapter": 2, "species": [B.CIRCLE, B.TRIANGLE, P.NU_E],
		"forces": [B.WAVE, P.W, P.Z], "directed": false, "compare_brushes": [B.WAVE, P.Z]})
	for rail: Array in [["t", 195, ["t0"], P.NU_E], ["m", 350, ["m0", "m1"], B.CIRCLE],
			["b", 505, ["b0"], B.TRIANGLE]]:
		var y: float = rail[1]
		var joints: Array = rail[2]
		var kind: String = rail[3]
		var left: String = rail[0] + "l"
		var right: String = rail[0] + "r"
		B.node(board, left, 164, y, B.TERMINAL, kind)
		B.node(board, right, 956, y, B.TERMINAL, kind)
		for i in joints.size():
			var x := (715 if rail[0] == "b" else 405) if i == 0 else 715
			B.node(board, joints[i], x, y, B.JUNCTION)
		var points: Array = [left] + joints + [right]
		for i in range(1, points.size()):
			board.fixed.append([points[i - 1], points[i], kind])
	return board
