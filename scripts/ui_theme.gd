class_name UiTheme
extends RefCounted

const FONT := preload("res://assets/fonts/pixel_font.fnt")


static var cached: Theme


static func apply(root: Control) -> void:
	if cached == null:
		cached = build()
	root.theme = cached


static func build() -> Theme:
	var theme := Theme.new()
	var font: FontFile = FONT.duplicate()
	theme.default_font = font
	theme.default_font_size = 7
	theme.set_font("font", "Label", font)
	theme.set_font("font", "Button", font)
	theme.set_font_size("font_size", "Label", 7)
	theme.set_color("font_color", "Label", Rules.COLORS["text"])
	theme.set_stylebox("panel", "PanelContainer", panel_style())
	theme.set_stylebox("normal", "Button", button_style(false))
	theme.set_stylebox("hover", "Button", button_style(true))
	theme.set_stylebox("pressed", "Button", button_style(false, true))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("disabled", "Button", button_style(false))
	theme.set_color("font_color", "Button", Rules.COLORS["text"])
	theme.set_color("font_hover_color", "Button", Rules.COLORS["white"])
	theme.set_color("font_pressed_color", "Button", Rules.COLORS["text"])
	theme.set_color("font_focus_color", "Button", Rules.COLORS["text"])
	theme.set_font_size("font_size", "Button", 14)
	theme.set_constant("outline_size", "Button", 0)
	return theme


static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Rules.COLORS["bg_inner"], 0.96)
	style.border_color = Rules.COLORS["shield"]
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(10)
	return style


static func button_style(hover: bool, pressed := false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var base := Rules.COLORS["shield"] if not pressed else Rules.COLORS["shield"].darkened(0.2)
	style.bg_color = base.lightened(0.08) if hover else base
	style.border_color = Rules.COLORS["white"] if hover else Rules.COLORS["shield"].darkened(0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 4
	if pressed:
		style.content_margin_top = 8
		style.content_margin_bottom = 2
	return style
