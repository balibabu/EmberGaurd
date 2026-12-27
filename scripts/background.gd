class_name Background
extends Node2D

const IMAGE_SIZE := Vector2(480, 800)

var view := Rules.VIEW_SIZE

@onready var picture: Sprite2D = $Texture


func configure(p_view: Vector2, _p_focus: Vector2) -> void:
	view = p_view
	var cover := maxf(view.x / IMAGE_SIZE.x, view.y / IMAGE_SIZE.y)
	picture.scale = Vector2(cover, cover)
	picture.position = view * 0.5
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Rules.COLORS["bg_outer"])
