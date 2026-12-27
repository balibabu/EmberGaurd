class_name Hud
extends CanvasLayer

signal pause_pressed
signal mute_pressed

const ICON_ON := preload("res://assets/sprites/icon_audio_on.png")
const ICON_OFF := preload("res://assets/sprites/icon_audio_off.png")
const BUTTON_SIZE := 32.0

@onready var root: Control = $Root
@onready var score_label: Label = $Root/Score
@onready var streak_label: Label = $Root/Streak
@onready var hint_left: TextureRect = $Root/HintLeft
@onready var hint_right: TextureRect = $Root/HintRight
@onready var pause_button: TextureButton = $Root/PauseButton
@onready var mute_button: TextureButton = $Root/MuteButton

var game_visible := false


func _ready() -> void:
	UiTheme.apply(root)
	Audio.attach_clicks(root)
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	mute_button.pressed.connect(func() -> void: mute_pressed.emit())
	get_viewport().size_changed.connect(apply_safe_margins)
	apply_safe_margins()


func set_muted(muted: bool) -> void:
	mute_button.texture_normal = ICON_OFF if muted else ICON_ON


func show_game(visible_now: bool) -> void:
	game_visible = visible_now
	score_label.visible = visible_now
	streak_label.visible = visible_now and streak_label.visible
	pause_button.visible = visible_now
	hint_left.visible = false
	hint_right.visible = false


func update_run(score: int, streak: int, hint_time: float, both_moved: bool) -> void:
	score_label.text = str(score)
	streak_label.text = "×%d" % Rules.multiplier(streak)
	streak_label.visible = game_visible and streak >= 2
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
	score_label.offset_top = top + 4.0
	score_label.offset_bottom = top + 40.0
	streak_label.offset_top = top + 40.0
	streak_label.offset_bottom = top + 58.0
	hint_left.offset_left = left + 6.0
	hint_left.offset_right = left + 18.0
	hint_left.offset_top = -(bottom + 46.0)
	hint_left.offset_bottom = -(bottom + 26.0)
	hint_right.offset_left = -(right + 18.0)
	hint_right.offset_right = -(right + 6.0)
	hint_right.offset_top = -(bottom + 46.0)
	hint_right.offset_bottom = -(bottom + 26.0)
