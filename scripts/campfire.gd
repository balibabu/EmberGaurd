class_name Campfire
extends Node2D

const BLAZE_ABOVE := 0.66
const STEADY_ABOVE := 0.33
const DIE_FLICKER_TIME := 0.3

var fuel := 1.0
var extinguished := false
var time := 0.0
var flash_left := 0.0
var flicker_fast := 0.0
var die_flicker := 0.0

@onready var firelight: Sprite2D = $Firelight
@onready var logs: SheetAnim = $Logs
@onready var fire: SheetAnim = $Fire
@onready var front: SheetAnim = $Front


func _ready() -> void:
	fire.finished.connect(_on_fire_finished)
	reset()


func _process(delta: float) -> void:
	time += delta
	flash_left = maxf(flash_left - delta, 0.0)
	flicker_fast = maxf(flicker_fast - delta, 0.0)
	fire.speed_scale = 3.0 if flicker_fast > 0.0 else 1.0
	firelight.modulate.a = 0.3 + 0.7 * fuel
	if die_flicker > 0.0:
		die_flicker -= delta
		fire.modulate = Color(1.8, 1.8, 1.6) if int(time * 30.0) % 2 == 0 else Color(0.6, 0.6, 0.7)
		if die_flicker <= 0.0:
			extinguish_now()


func tier_anim() -> String:
	if fuel > BLAZE_ABOVE:
		return "blaze"
	if fuel > STEADY_ABOVE:
		return "steady"
	return "low"


func sync_flame() -> void:
	if extinguished or fire.anim == "hurt":
		return
	var wanted := tier_anim()
	if fire.anim != wanted:
		Art.apply(fire, "fire", wanted)


func set_fuel(value: float) -> void:
	fuel = clampf(value, 0.0, 1.0)
	sync_flame()


func reset() -> void:
	fuel = 1.0
	extinguished = false
	die_flicker = 0.0
	flicker_fast = 0.0
	fire.modulate = Color.WHITE
	fire.speed_scale = 1.0
	Art.apply(logs, "campfire", "back")
	Art.apply(front, "campfire", "front")
	Art.apply(fire, "fire", "blaze")
	firelight.modulate.a = 1.0


func hit_flash(_color: Color, duration := 0.12) -> void:
	if extinguished:
		return
	flash_left = duration
	Art.apply(fire, "fire", "hurt")


func flicker_rapidly(duration := 0.6) -> void:
	if extinguished:
		return
	hit_flash(Color.WHITE)
	flicker_fast = duration


func swell() -> void:
	fire.scale = Vector2.ONE * Art.SCALE * 1.15
	var tween := create_tween()
	tween.tween_property(fire, "scale", Vector2.ONE * Art.SCALE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func extinguish() -> void:
	die_flicker = DIE_FLICKER_TIME


func extinguish_now() -> void:
	extinguished = true
	die_flicker = 0.0
	flicker_fast = 0.0
	fire.modulate = Color.WHITE
	fire.speed_scale = 1.0
	Art.apply(logs, "campfire", "charredBack")
	Art.apply(front, "campfire", "charredFront")
	Art.apply(fire, "fire", "extinguish")


func _on_fire_finished() -> void:
	if fire.anim == "hurt":
		sync_flame()
	elif fire.anim == "extinguish":
		Art.apply(fire, "fire", "smoke")
