class_name GameOverScreen
extends CanvasLayer

signal retry_pressed
signal menu_pressed

@onready var root: Control = $Root
@onready var panel: TextureRect = $Root/Panel
@onready var score_digits: DigitRow = $Root/Panel/ScoreDigits
@onready var best_digits: DigitRow = $Root/Panel/BestRow/BestDigits
@onready var new_best_label: Label = $Root/Panel/NewBest
@onready var retry_button: TextureButton = $Root/Panel/Buttons/Retry
@onready var menu_button: TextureButton = $Root/Panel/Buttons/Menu


func _ready() -> void:
	UiTheme.apply(root)
	Audio.attach_clicks(root)
	UiTheme.icon_button(retry_button, "restart", 52.0)
	UiTheme.icon_button(menu_button, "home", 52.0)
	retry_button.pressed.connect(func() -> void: retry_pressed.emit())
	menu_button.pressed.connect(func() -> void: menu_pressed.emit())


func open(score: int, best: int, is_new_best: bool) -> void:
	score_digits.text = str(score)
	best_digits.text = str(best)
	new_best_label.visible = is_new_best
	panel.modulate.a = 0.0
	show()
	await get_tree().process_frame
	var target := (root.size - panel.size) * 0.5
	panel.position = Vector2(target.x, root.size.y + 8.0)
	panel.modulate.a = 1.0
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "position", target, 0.4)
