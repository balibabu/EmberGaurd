class_name Background
extends Node2D

var view := Rules.VIEW_SIZE
var focus := Rules.VIEW_SIZE * Rules.FIRE_ANCHOR


func configure(p_view: Vector2, p_focus: Vector2) -> void:
	view = p_view
	focus = p_focus
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Rules.COLORS["bg_outer"])
	draw_circle(focus, 130.0, Rules.COLORS["bg_inner"])
