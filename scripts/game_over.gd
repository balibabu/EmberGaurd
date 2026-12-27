class_name GameOverScreen
extends CanvasLayer

signal retry_pressed

@onready var score_label: Label = $Root/Center/Panel/VBox/Score


func open(score: int, _best: int) -> void:
	score_label.text = "SCORE %d" % score
	show()


func _on_retry_pressed() -> void:
	retry_pressed.emit()
