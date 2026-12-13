extends RefCounted
## Keep native controls consistent with the puzzle.

const Type := preload("res://src/game/document_type.gd")
const Paper := preload("res://src/game/paper.gd")


static func make() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 20
	theme.default_font = Type.roman
	theme.set_font("font", "TextEdit", Type.mono)
	for type: String in ["Button", "MenuButton", "OptionButton", "PopupMenu", "TextEdit", "Label"]:
		for variant: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			theme.set_color(variant, type, Paper.INK)
		theme.set_color("font_disabled_color", type, Paper.MUTED)
		theme.set_color("font_outline_color", type, Color.TRANSPARENT)
	for type: String in ["Button", "MenuButton", "OptionButton", "TextEdit"]:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			var base := Color.TRANSPARENT
			if state in ["pressed", "hover_pressed"]:
				base = Paper.WASH
			elif state in ["hover", "focus"]:
				base = Color(Paper.INK, 0.08)
			theme.set_stylebox(state, type, surface(base))
	theme.set_stylebox("panel", "PopupMenu", surface(Paper.WASH))
	theme.set_stylebox("hover", "PopupMenu", surface(Color(Paper.INK, 0.12)))
	theme.set_constant("v_separation", "PopupMenu", 14)
	theme.set_color("caret_color", "TextEdit", Paper.INK)
	theme.set_color("selection_color", "TextEdit", Paper.WASH)
	theme.set_color("font_selected_color", "TextEdit", Paper.INK)
	return theme


static func surface(fill: Color, pad := 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(10)
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
