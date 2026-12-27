class_name GameOverScreen
extends CanvasLayer

signal retry_pressed
signal menu_pressed

@onready var root: Control = $Root
@onready var panel: PanelContainer = $Root/Panel
@onready var score_label: Label = $Root/Panel/VBox/ScoreValue
@onready var best_label: Label = $Root/Panel/VBox/BestRow/BestLabel
@onready var new_best_label: Label = $Root/Panel/VBox/NewBest
@onready var retry_button: Button = $Root/Panel/VBox/Retry
@onready var menu_button: Button = $Root/Panel/VBox/Menu


func _ready() -> void:
	UiTheme.apply(root)
	Audio.attach_clicks(root)


func open(score: int, best: int, is_new_best: bool) -> void:
	score_label.text = str(score)
	best_label.text = "BEST %d" % best
	new_best_label.visible = is_new_best
	panel.modulate.a = 0.0
	show()
	await get_tree().process_frame
	var target := (root.size - panel.size) * 0.5
	panel.position = Vector2(target.x, root.size.y + 8.0)
	panel.modulate.a = 1.0
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "position", target, 0.4)


func _on_retry_pressed() -> void:
	retry_pressed.emit()


func _on_menu_pressed() -> void:
	menu_pressed.emit()
