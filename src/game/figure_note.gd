extends RefCounted
## Authored source and real pdfLaTeX output share an atlas entry by stable board ID.

const ATLAS := preload("res://assets/figure_notes/ink.png")
const Lettering := preload("res://src/game/chamber_text.gd")
const Type := preload("res://src/game/document_type.gd")
const INDEX := "res://assets/figure_notes/notes.json"
const CODE_SIZE := 18
const TYPESET_SCALE := 0.92
# All figure tiles have an empty band between the two prose lines and the math.
const CAPTION_HEIGHT := 70.0

static var _index := {}
var tile := -1
var source := ""


func _init(id: String) -> void:
	if _index.is_empty():
		_index = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	var entry: Array = _index.notes.get(id, [])
	if entry.is_empty():
		return
	tile = int(entry[0])
	source = entry[1]


func draw(text: Lettering, rect: Rect2, ink: Color, accent: Color, progress := 1.0) -> void:
	if tile < 0:
		return
	if progress < 1.0:
		# Let the last line linger briefly. Only the final typeset ink leaves mist.
		var count := floori(source.length() * clampf(progress / 0.90, 0.0, 1.0))
		_draw_source(text.canvas, rect, Color(accent, 1.0 - smoothstep(0.95, 1.0, progress)), count)
		return
	var size := Vector2(int(_index.tile[0]), int(_index.tile[1]))
	var columns: int = int(_index.columns)
	var cell := Vector2(tile % columns, floori(float(tile) / columns))
	var target := Rect2(Vector2.ZERO, rect.size * TYPESET_SCALE)
	target.position = rect.get_center() - target.size * 0.5
	text.figure(ATLAS, target, Rect2(cell * size, size), ink, source, CAPTION_HEIGHT)


func _draw_source(canvas: CanvasItem, rect: Rect2, ink: Color, remaining: int) -> void:
	var step := Type.mono.get_string_size("m", HORIZONTAL_ALIGNMENT_LEFT, -1, CODE_SIZE).x
	var columns := maxi(1, floori((rect.size.x - step * 2) / step))
	var at := rect.position + Vector2(2, 19)
	for row: String in source.split("\n"):
		for i in maxi(1, ceili(float(row.length()) / columns)):
			var line := row.substr(i * columns, columns)
			var count := mini(line.length(), remaining)
			canvas.draw_string(Type.mono, at, line.left(count), HORIZONTAL_ALIGNMENT_LEFT, -1, CODE_SIZE, ink)
			remaining -= count
			if remaining <= 0:
				var cursor := at + Vector2(count * step, -14)
				canvas.draw_line(cursor, cursor + Vector2(0, 16), ink, 1.7, true)
				return
			at.y += 22
		remaining -= 1
		if remaining < 0:
			return
