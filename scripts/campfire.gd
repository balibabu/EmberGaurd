class_name Campfire
extends Node2D

const GLOW := preload("res://assets/sprites/glow.png")
const FPS := 8.0
const DIE_FLICKER_TIME := 0.3
const LOW_TINT := Color(0.95, 0.42, 0.36)

var fuel := 1.0
var extinguished := false
var time := 0.0
var flash_left := 0.0
var flash_color := Color.WHITE
var flicker_fast := 0.0
var die_flicker := 0.0
var swell_left := 0.0
var frame_time := 0.0

@onready var flame: Sprite2D = $Flame
@onready var smoke: CPUParticles2D = $Smoke
@onready var embers: CPUParticles2D = $Embers


func _process(delta: float) -> void:
	time += delta
	flash_left = maxf(flash_left - delta, 0.0)
	flicker_fast = maxf(flicker_fast - delta, 0.0)
	swell_left = maxf(swell_left - delta, 0.0)
	if die_flicker > 0.0:
		die_flicker -= delta
		if die_flicker <= 0.0:
			extinguish_now()
	if not extinguished:
		frame_time += delta * FPS * (3.0 if flicker_fast > 0.0 else 1.0)
		flame.frame = int(frame_time) % 4
		update_look()
	queue_redraw()


func update_look() -> void:
	var s := 0.72 + 0.28 * fuel
	if swell_left > 0.0:
		s += 0.18 * sin(swell_left / 0.25 * PI)
	flame.scale = Vector2(s, s)
	var tint := Color.WHITE.lerp(LOW_TINT, (1.0 - fuel) * 0.8)
	if flash_left > 0.0:
		tint = flash_color
	if die_flicker > 0.0:
		tint = tint * (1.8 if int(time * 40.0) % 2 == 0 else 0.35)
	flame.modulate = tint


func set_fuel(value: float) -> void:
	fuel = clampf(value, 0.0, 1.0)


func reset() -> void:
	fuel = 1.0
	extinguished = false
	flash_left = 0.0
	flicker_fast = 0.0
	die_flicker = 0.0
	swell_left = 0.0
	frame_time = 0.0
	flame.visible = true
	smoke.emitting = false
	embers.emitting = true
	update_look()
	queue_redraw()


func hit_flash(color: Color, duration := 0.12) -> void:
	flash_color = color
	flash_left = duration


func flicker_rapidly(duration := 0.6) -> void:
	flicker_fast = duration


func swell() -> void:
	swell_left = 0.25


func extinguish() -> void:
	die_flicker = DIE_FLICKER_TIME


func extinguish_now() -> void:
	extinguished = true
	die_flicker = 0.0
	flame.visible = false
	embers.emitting = false
	smoke.restart()


func flicker_amount() -> float:
	var f := sin(time * 9.0) * 0.5 + sin(time * 23.0) * 0.5
	if flicker_fast > 0.0:
		f += sin(time * 60.0) * 1.5
	return f


func _draw() -> void:
	if extinguished:
		return
	var f := flicker_amount()
	var glow_size := 30.0 * (0.55 + 0.45 * fuel) + f * 2.0
	if swell_left > 0.0:
		glow_size += 6.0 * sin(swell_left / 0.25 * PI)
	var glow_color := Rules.COLORS["flame_outer"]
	glow_color.a = 0.22 + 0.18 * fuel
	if flash_left > 0.0:
		glow_color = Color(flash_color, glow_color.a)
	draw_texture_rect(GLOW, Rect2(-glow_size, -glow_size, glow_size * 2.0, glow_size * 2.0), false, glow_color)
	draw_arc(Vector2.ZERO, Rules.RING_RADIUS, 0.0, TAU, 64, Color(1, 1, 1, 0.12), 3.0)
	draw_arc(Vector2.ZERO, Rules.RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * fuel, 64, ring_color(), 3.0)


func ring_color() -> Color:
	if fuel >= 0.5:
		return Rules.COLORS["firefly"]
	if fuel >= 0.25:
		return Rules.COLORS["flame_outer"]
	var pulse := 0.6 + 0.4 * (0.5 + 0.5 * sin(time * 12.0))
	return Color(Rules.COLORS["danger"], pulse)
