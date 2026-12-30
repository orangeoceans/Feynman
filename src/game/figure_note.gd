extends RefCounted
## Authored source and real pdfLaTeX output share an atlas entry by stable board ID.

const Callout := preload("res://src/game/figure_callout.gd")
const Diagram := preload("res://src/game/diagram.gd")
const Lettering := preload("res://src/game/chamber_text.gd")
const Type := preload("res://src/game/document_type.gd")
const INDEX := "res://assets/figure_notes/notes.json"
const CODE_SIZE := 17
# Tile coordinates in tools/build_figure_notes.py. Leave the controls clear of text.
const CAPTION_HEIGHT := 49.0 / 420.0
const PROSE_WIDTH := 368.0 / 420.0

static var _index := {}
static var _pages: Array[Texture2D] = []
var atlas: Texture2D
var tile := -1
var source := ""
var callouts: Array = []


func _init(id: String) -> void:
	if _index.is_empty():
		_index = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		for page in _index.pages:
			_pages.append(load(INDEX.get_base_dir().path_join(page)))
	var entry: Array = _index.notes.get(id, [])
	if entry.is_empty():
		return
	tile = int(entry[0])
	atlas = _pages[floori(float(tile) / (_index.columns * _index.rows))]
	source = entry[1]
	callouts = _index.callouts.get(id, [])


func annotate(canvas: CanvasItem, draft: Diagram) -> void:
	for mark: Dictionary in callouts:
		Callout.draw(canvas, draft, mark)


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
	var cell := Vector2(tile % columns, floori(float(tile) / columns) % int(_index.rows))
	var extent := size * minf(rect.size.x / size.x, rect.size.y / size.y)
	var target := Rect2(rect.position + Vector2.RIGHT * (rect.size.x - extent.x) * 0.5, extent)
	text.figure(atlas, target, Rect2(cell * size, size), ink, source, size.x * CAPTION_HEIGHT)


func _draw_source(canvas: CanvasItem, rect: Rect2, ink: Color, remaining: int) -> void:
	var step := Type.mono.get_string_size("m", HORIZONTAL_ALIGNMENT_LEFT, -1, CODE_SIZE).x
	var columns := maxi(1, floori(rect.size.x * PROSE_WIDTH / step))
	var at := rect.position + Vector2(0, CODE_SIZE)
	for row: String in source.split("\n"):
		while not row.is_empty():
			var split := row.rfind(" ", columns - 1) + 1 if row.length() > columns else 0
			var line := row.left(split if split > 0 else columns)
			row = row.substr(line.length())
			var count := mini(line.length(), remaining)
			canvas.draw_string(Type.mono, at, line.left(count), HORIZONTAL_ALIGNMENT_LEFT, -1, CODE_SIZE, ink)
			remaining -= count
			if remaining <= 0:
				var cursor := at + Vector2(count * step, -14)
				canvas.draw_line(cursor, cursor + Vector2(0, 16), ink, 1.7, true)
				return
			at.y += 21
		remaining -= 1
		if remaining < 0:
			return
