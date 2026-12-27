class_name MainMenu
extends CanvasLayer

signal play_pressed

@onready var root: Control = $Root
@onready var best_label: Label = $Root/TitleBox/BestRow/BestLabel
@onready var play_button: Button = $Root/Play


func _ready() -> void:
	UiTheme.apply(root)
	Audio.attach_clicks(root)
	play_button.pressed.connect(func() -> void: play_pressed.emit())
	play_button.resized.connect(func() -> void: play_button.pivot_offset = play_button.size * 0.5)
	var pulse := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(play_button, "scale", Vector2(1.06, 1.06), 0.55)
	pulse.tween_property(play_button, "scale", Vector2.ONE, 0.55)


func open(best: int) -> void:
	best_label.text = "BEST %d" % best
	play_button.scale = Vector2.ONE
	show()
