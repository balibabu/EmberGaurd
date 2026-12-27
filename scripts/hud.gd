class_name Hud
extends CanvasLayer

@onready var score_label: Label = $Root/Score
@onready var streak_label: Label = $Root/Streak
@onready var hint_left: Label = $Root/HintLeft
@onready var hint_right: Label = $Root/HintRight


func update_run(score: int, streak: int, hint_time: float, both_moved: bool) -> void:
	score_label.text = str(score)
	streak_label.visible = streak >= 2
	streak_label.text = "x%d" % Rules.multiplier(streak)
	var alpha := 0.0 if both_moved else clampf(1.0 - (hint_time - (Rules.HINT_TIME - 1.0)), 0.0, 1.0)
	hint_left.modulate.a = alpha
	hint_right.modulate.a = alpha
	hint_left.visible = alpha > 0.0
	hint_right.visible = alpha > 0.0
