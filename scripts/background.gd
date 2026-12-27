class_name Background
extends Node2D

const SOURCE := Vector2(1080, 1920)
const LAYERS := [
	preload("res://assets/art/background/portrait_back.png"),
	preload("res://assets/art/background/portrait_front.png"),
]

var view := Rules.VIEW_SIZE
var layers: Array[Sprite2D] = []


func _ready() -> void:
	for texture in LAYERS:
		var layer := Sprite2D.new()
		layer.texture = texture
		add_child(layer)
		layers.append(layer)
	configure(view, view * 0.5)


func configure(p_view: Vector2, _p_focus: Vector2) -> void:
	view = p_view
	var cover := maxf(view.x / SOURCE.x, view.y / SOURCE.y)
	for layer in layers:
		layer.scale = Vector2(cover, cover)
		layer.position = view * 0.5
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Rules.COLORS["bg_outer"])
