class_name Hud
extends CanvasLayer

signal pause_pressed
signal mute_pressed

const BUTTON_SIZE := 44.0
const FUEL_SCALE := 0.38
const FUEL_OFFSET := Vector2(112, 36) * FUEL_SCALE
const FUEL_WIDTH := 500.0 * FUEL_SCALE
const LOW_FUEL := 0.25

@onready var root: Control = $Root
@onready var score: DigitRow = $Root/Score
@onready var badge: TextureRect = $Root/Badge
@onready var fuel_bar: Control = $Root/FuelBar
@onready var fuel_fill: TextureRect = $Root/FuelBar/Fill
@onready var hint_left: TextureRect = $Root/HintLeft
@onready var hint_right: TextureRect = $Root/HintRight
@onready var pause_button: TextureButton = $Root/PauseButton
@onready var mute_button: TextureButton = $Root/MuteButton

var game_visible := false
var fill_normal: AtlasTexture
var fill_low: AtlasTexture


func _ready() -> void:
	UiTheme.apply(root)
	Audio.attach_clicks(root)
	UiTheme.icon_button(pause_button, "pause", BUTTON_SIZE)
	UiTheme.icon_button(mute_button, "soundOn", BUTTON_SIZE)
	UiTheme.icon(hint_left, "ui", "left", Vector2(36, 36))
	UiTheme.icon(hint_right, "ui", "right", Vector2(36, 36))
	fill_normal = AtlasTexture.new()
	fill_normal.atlas = preload("res://assets/art/sheets/fuel_fill.png")
	fill_normal.region = Rect2(0, 0, 500, 40)
	fill_low = AtlasTexture.new()
	fill_low.atlas = preload("res://assets/art/sheets/fuel_fill_low.png")
	fill_low.region = Rect2(0, 0, 500, 40)
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	mute_button.pressed.connect(func() -> void: mute_pressed.emit())
	get_viewport().size_changed.connect(apply_safe_margins)
	apply_safe_margins()


func set_muted(muted: bool) -> void:
	UiTheme.icon_button(mute_button, "soundOff" if muted else "soundOn", BUTTON_SIZE)


func show_game(visible_now: bool) -> void:
	game_visible = visible_now
	score.visible = visible_now
	badge.visible = false
	fuel_bar.visible = visible_now
	pause_button.visible = visible_now
	hint_left.visible = false
	hint_right.visible = false


func update_run(p_score: int, streak: int, hint_time: float, both_moved: bool, fuel_ratio: float) -> void:
	score.text = str(p_score)
	var multiplier := Rules.multiplier(streak)
	badge.texture = Art.badge(multiplier)
	badge.visible = game_visible and multiplier > 1
	fuel_fill.size.x = FUEL_WIDTH * clampf(fuel_ratio, 0.0, 1.0)
	var low := fuel_ratio < LOW_FUEL
	fuel_fill.texture = fill_low if low else fill_normal
	fuel_fill.modulate.a = 0.55 + 0.45 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)) if low else 1.0
	var alpha := 0.0 if both_moved else clampf(1.0 - (hint_time - (Rules.HINT_TIME - 1.0)), 0.0, 1.0)
	hint_left.modulate.a = alpha
	hint_right.modulate.a = alpha
	hint_left.visible = game_visible and alpha > 0.0
	hint_right.visible = game_visible and alpha > 0.0


func apply_safe_margins() -> void:
	var view := get_viewport().get_visible_rect().size
	var window_size := Vector2(get_window().size)
	var safe := DisplayServer.get_display_safe_area()
	var left := 8.0
	var right := 8.0
	var top := 8.0
	var bottom := 10.0
	if safe.size.x > 0 and safe.size.y > 0 and safe.end.x <= window_size.x and safe.end.y <= window_size.y:
		var scale := window_size / view
		left = maxf(left, safe.position.x / scale.x)
		top = maxf(top, safe.position.y / scale.y)
		right = maxf(right, (window_size.x - safe.end.x) / scale.x)
		bottom = maxf(bottom, (window_size.y - safe.end.y) / scale.y)
	mute_button.offset_left = left
	mute_button.offset_right = left + BUTTON_SIZE
	mute_button.offset_top = top
	mute_button.offset_bottom = top + BUTTON_SIZE
	pause_button.offset_left = -right - BUTTON_SIZE
	pause_button.offset_right = -right
	pause_button.offset_top = top
	pause_button.offset_bottom = top + BUTTON_SIZE
	score.offset_top = top + 4.0
	score.offset_bottom = top + 42.0
	badge.offset_left = -right - 44.0
	badge.offset_right = -right
	badge.offset_top = top + 52.0
	badge.offset_bottom = top + 96.0
	fuel_bar.offset_top = top + 54.0
	fuel_bar.offset_bottom = top + 96.4
	hint_left.offset_left = left + 6.0
	hint_left.offset_right = left + 42.0
	hint_left.offset_top = -(bottom + 54.0)
	hint_left.offset_bottom = -(bottom + 18.0)
	hint_right.offset_left = -(right + 42.0)
	hint_right.offset_right = -(right + 6.0)
	hint_right.offset_top = -(bottom + 54.0)
	hint_right.offset_bottom = -(bottom + 18.0)
