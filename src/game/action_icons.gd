extends RefCounted
## White, supersampled masks shared by the play controls and puzzle book.

const ATLAS := preload("res://assets/ui/action_icons.png")
const CELL := 108
const COLUMNS := 3

enum Glyph { TRASH, UNDO, REDO, BOOK, ERASER, CHECK, ARROW, CROSS, RETRY, CHECK_BADGE, NEXT_BADGE, CROSS_BADGE }


static func paint(canvas: CanvasItem, center: Vector2, glyph: Glyph, ink: Color, size := 36.0) -> void:
	var extent := Vector2.ONE * size
	var cell := Vector2(glyph % COLUMNS, glyph / float(COLUMNS)).floor() * CELL
	canvas.draw_texture_rect_region(ATLAS, Rect2(center - extent * 0.5, extent),
		Rect2(cell, Vector2.ONE * CELL), ink)
