class_name ShieldPivot
extends Node2D

var flash_left := 0.0

@onready var shield_sprite: Sprite2D = $Shield


func _process(delta: float) -> void:
	if flash_left > 0.0:
		flash_left -= delta
		if flash_left <= 0.0:
			flash_left = 0.0
			shield_sprite.frame = 0


func turn(direction: int, delta: float) -> void:
	rotation = wrapf(rotation + direction * Rules.SHIELD_SPEED * delta, 0.0, TAU)


func arc_angle() -> float:
	return rotation - PI / 2.0


func flash() -> void:
	flash_left = Rules.SHIELD_FLASH_TIME
	shield_sprite.frame = 1
