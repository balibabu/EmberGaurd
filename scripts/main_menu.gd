class_name MainMenu
extends CanvasLayer

signal play_pressed
signal how_to_pressed

@onready var root: Control = $Root
@onready var best_digits: DigitRow = $Root/BestRow/BestDigits
@onready var version_label: Label = $Root/Version
@onready var play_button: TextureButton = $Root/Play
@onready var how_to_button: Button = $Root/HowTo


func _ready() -> void:
	version_label.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	if ResourceLoader.exists("res://scripts/build_info.gd"):
		version_label.text += "  build %s" % load("res://scripts/build_info.gd").new().ID
	UiTheme.apply(root)
	Audio.attach_clicks(root)
	UiTheme.icon_button(play_button, "play", 84.0)
	UiTheme.picture($Root/Logo, preload("res://assets/art/sheets/logo.png"), Vector2(312, 166))
	play_button.pressed.connect(func() -> void: play_pressed.emit())
	how_to_button.pressed.connect(func() -> void: how_to_pressed.emit())
	play_button.resized.connect(func() -> void: play_button.pivot_offset = play_button.size * 0.5)
	var pulse := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(play_button, "scale", Vector2(1.08, 1.08), 0.55)
	pulse.tween_property(play_button, "scale", Vector2.ONE, 0.55)


func open(best: int) -> void:
	best_digits.text = str(best)
	play_button.scale = Vector2.ONE
	show()
