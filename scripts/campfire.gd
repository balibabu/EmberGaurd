class_name Campfire
extends Node2D

const DIE_FLICKER_TIME := 0.3

var fuel := 1.0
var extinguished := false
var time := 0.0
var flash_left := 0.0
var flash_color := Color.WHITE
var flicker_fast := 0.0
var die_flicker := 0.0
var swell_left := 0.0

@onready var flame: Sprite2D = $Flame


func _process(delta: float) -> void:
	time += delta
	flash_left = maxf(flash_left - delta, 0.0)
	flicker_fast = maxf(flicker_fast - delta, 0.0)
	swell_left = maxf(swell_left - delta, 0.0)
	if die_flicker > 0.0:
		die_flicker -= delta
		if die_flicker <= 0.0:
			extinguished = true
	queue_redraw()


func set_fuel(value: float) -> void:
	fuel = clampf(value, 0.0, 1.0)


func reset() -> void:
	fuel = 1.0
	extinguished = false
	flash_left = 0.0
	flicker_fast = 0.0
	die_flicker = 0.0
	swell_left = 0.0
	show()


func hit_flash(color: Color, duration := 0.12) -> void:
	flash_color = color
	flash_left = duration


func flicker_rapidly(duration := 0.6) -> void:
	flicker_fast = duration


func swell() -> void:
	swell_left = 0.25


func extinguish() -> void:
	die_flicker = DIE_FLICKER_TIME


func flicker_amount() -> float:
	var f := sin(time * 9.0) * 0.5 + sin(time * 23.0) * 0.5
	if flicker_fast > 0.0:
		f += sin(time * 60.0) * 1.5
	return f


func _draw() -> void:
	if extinguished:
		return
	var s := 0.7 + 0.3 * fuel
	if swell_left > 0.0:
		s += 0.15 * sin(swell_left / 0.25 * PI)
	var f := flicker_amount()
	var dying := die_flicker > 0.0 and int(time * 40.0) % 2 == 0
	var outer: Color = Rules.COLORS["flame_outer"].lerp(Rules.COLORS["danger"], (1.0 - fuel) * 0.7)
	var body := flash_color if flash_left > 0.0 else outer
	if dying:
		body = outer.lerp(Rules.COLORS["bg_outer"], 0.6)
	draw_circle(Vector2.ZERO, 38.0 * s + f * 2.0, Color(Rules.COLORS["flame_outer"], 0.16))
	draw_circle(Vector2.ZERO, Rules.FIRE_RADIUS * s + f, body)
	draw_circle(Vector2(0, 4), Rules.FIRE_RADIUS * s * 0.55, flash_color if flash_left > 0.0 else Rules.COLORS["flame_core"])
	draw_arc(Vector2.ZERO, Rules.RING_RADIUS, 0.0, TAU, 64, Color(1, 1, 1, 0.12), 3.0)
	draw_arc(Vector2.ZERO, Rules.RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * fuel, 64, ring_color(), 3.0)


func ring_color() -> Color:
	if fuel >= 0.5:
		return Rules.COLORS["firefly"]
	if fuel >= 0.25:
		return Rules.COLORS["flame_outer"]
	var pulse := 0.6 + 0.4 * (0.5 + 0.5 * sin(time * 12.0))
	return Color(Rules.COLORS["danger"], pulse)
