class_name ShieldPivot
extends Node2D

var flash_left := 0.0
var prev_rotation := 0.0

@onready var shield_sprite: SheetAnim = $Shield


func _ready() -> void:
	shield_sprite.finished.connect(_on_shield_finished)
	Art.apply(shield_sprite, "shield", "idle")


func _process(delta: float) -> void:
	if flash_left > 0.0:
		flash_left = maxf(flash_left - delta, 0.0)


func turn(direction: int, delta: float) -> void:
	prev_rotation = rotation
	rotation = wrapf(rotation + direction * Rules.SHIELD_SPEED * delta, 0.0, TAU)


func arc_angle() -> float:
	return rotation - PI / 2.0


func arc_angle_prev() -> float:
	return prev_rotation - PI / 2.0


func flash() -> void:
	flash_left = Rules.SHIELD_FLASH_TIME
	Art.apply(shield_sprite, "shield", "block")


func _on_shield_finished() -> void:
	Art.apply(shield_sprite, "shield", "idle")
