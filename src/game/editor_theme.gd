extends RefCounted
## Gives native controls the same paper and ink as the board.

const Paper := preload("res://src/game/paper.gd")


static func make() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 20
	for type: String in ["Button", "MenuButton", "OptionButton", "PopupMenu", "TextEdit", "Label"]:
		for variant: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			theme.set_color(variant, type, Paper.INK)
		theme.set_color("font_disabled_color", type, Paper.MUTED)
		theme.set_color("font_outline_color", type, Color.TRANSPARENT)
	for type: String in ["Button", "MenuButton", "OptionButton", "TextEdit"]:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			var base := Paper.WASH if state in ["hover", "pressed", "hover_pressed"] else Paper.PAPER
			var rim := Paper.GRAPHITE if state in ["pressed", "hover_pressed", "focus"] else Paper.HAIRLINE
			theme.set_stylebox(state, type, surface(Color.TRANSPARENT if state == "focus" else base, rim))
	theme.set_stylebox("panel", "PopupMenu", surface(Paper.PAPER, Paper.HAIRLINE))
	theme.set_stylebox("hover", "PopupMenu", surface(Paper.WASH, Paper.WASH))
	theme.set_constant("v_separation", "PopupMenu", 14)
	theme.set_color("caret_color", "TextEdit", Paper.INK)
	theme.set_color("selection_color", "TextEdit", Color("#c8dcec"))
	theme.set_color("font_selected_color", "TextEdit", Paper.INK)
	return theme


static func surface(fill: Color, rim: Color, pad := 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = rim
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
