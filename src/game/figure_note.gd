extends RefCounted
## Authored source and real pdfLaTeX output share an atlas entry by stable board ID.

const ATLAS := preload("res://assets/figure_notes/ink.png")
const Type := preload("res://src/game/document_type.gd")
const INDEX := "res://assets/figure_notes/notes.json"
const CODE_SIZE := 18
const TYPESET_SCALE := 0.92
const SETTLE := 0.16
const FADE := 0.30

static var _index := {}
var tile := -1
var source := ""
var age := 0.0
var typing_time := 0.0


func _init(id: String, instant := false) -> void:
	if _index.is_empty():
		_index = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	var entry: Array = _index.notes.get(id, [])
	if entry.is_empty():
		return
	tile = int(entry[0])
	source = entry[1]
	typing_time = clampf(source.length() / 138.0, 0.95, 2.65)
	age = typing_time + SETTLE + FADE if instant else 0.0


func active() -> bool:
	return tile >= 0 and age < typing_time + SETTLE + FADE


func draw(canvas: CanvasItem, rect: Rect2, ink: Color, accent: Color) -> void:
	if tile < 0:
		return
	var blend := clampf((age - typing_time - SETTLE) / FADE, 0, 1)
	if blend < 0.5:
		_draw_source(canvas, rect, Color(accent, 1.0 - 2.0 * blend))
	else:
		var size := Vector2(int(_index.tile[0]), int(_index.tile[1]))
		var columns: int = int(_index.columns)
		var cell := Vector2(tile % columns, floori(float(tile) / columns))
		var target := Rect2(Vector2.ZERO, rect.size * TYPESET_SCALE)
		target.position = rect.get_center() - target.size * 0.5
		canvas.draw_texture_rect_region(ATLAS, target, Rect2(cell * size, size), Color(ink, 2.0 * blend - 1.0))


func _draw_source(canvas: CanvasItem, rect: Rect2, ink: Color) -> void:
	var step := Type.mono.get_string_size("m", HORIZONTAL_ALIGNMENT_LEFT, -1, CODE_SIZE).x
	var columns := maxi(1, floori((rect.size.x - step * 2) / step))
	var remaining := floori(source.length() * clampf(age / typing_time, 0, 1))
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
