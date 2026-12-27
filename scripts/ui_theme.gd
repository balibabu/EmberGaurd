class_name UiTheme
extends RefCounted

const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const OUTLINE := Color("1C1A3E")
const GOLD := Color("F2C14E")
const PURPLE := Color("2E2360")
const TEXT := Color("F5F3EC")

static var cached: Theme


static func apply(root: Control) -> void:
	if cached == null:
		cached = build()
	root.theme = cached


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 16
	theme.set_font("font", "Label", FONT)
	theme.set_font("font", "Button", FONT)
	theme.set_font_size("font_size", "Label", 16)
	theme.set_font_size("font_size", "Button", 15)
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_outline_color", "Label", OUTLINE)
	theme.set_constant("outline_size", "Label", 0)
	theme.set_stylebox("normal", "Button", button_style(false))
	theme.set_stylebox("hover", "Button", button_style(true))
	theme.set_stylebox("pressed", "Button", button_style(false, true))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("disabled", "Button", button_style(false))
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", GOLD)
	theme.set_color("font_pressed_color", "Button", TEXT)
	theme.set_color("font_focus_color", "Button", TEXT)
	theme.set_constant("outline_size", "Button", 0)
	return theme


static func button_style(hover: bool, pressed := false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var base := PURPLE.darkened(0.15) if pressed else PURPLE
	style.bg_color = base.lightened(0.12) if hover else base
	style.border_color = GOLD.lightened(0.15) if hover else GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	if pressed:
		style.content_margin_top = 6
		style.content_margin_bottom = 4
	return style


static func icon_button(button: TextureButton, anim: String, size: float) -> void:
	button.texture_normal = Art.frame_texture("ui", anim)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.custom_minimum_size = Vector2(size, size)
	button.focus_mode = Control.FOCUS_NONE


static func icon(rect: TextureRect, sheet: String, anim: String, size: Vector2) -> void:
	rect.texture = Art.frame_texture(sheet, anim)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


static func picture(rect: TextureRect, texture: Texture2D, size: Vector2) -> void:
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
