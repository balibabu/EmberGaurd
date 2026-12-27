class_name ShieldPivot
extends Node2D

var flash_left := 0.0

@onready var shield_sprite: Sprite2D = $Shield


func _process(delta: float) -> void:
	if flash_left > 0.0:
		flash_left -= delta
		if flash_left <= 0.0:
			flash_left = 0.0
			queue_redraw()


func turn(direction: int, delta: float) -> void:
	rotation = wrapf(rotation + direction * Rules.SHIELD_SPEED * delta, 0.0, TAU)


func arc_angle() -> float:
	return rotation - PI / 2.0


func flash() -> void:
	flash_left = Rules.SHIELD_FLASH_TIME
	queue_redraw()


func _draw() -> void:
	var half := Rules.SHIELD_HALF_ARC
	var color := Rules.COLORS["white"] if flash_left > 0.0 else Rules.COLORS["shield"]
	draw_arc(Vector2.ZERO, Rules.SHIELD_RADIUS, -PI / 2.0 - half, -PI / 2.0 + half, 24, color, 5.0)
