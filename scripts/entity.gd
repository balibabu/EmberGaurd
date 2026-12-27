class_name Entity
extends Node2D

var kind: Rules.Kind = Rules.Kind.RAIN
var angle := 0.0
var dist := 200.0
var speed := 100.0
var radius := 5.0
var age := 0.0
var frame_time := 0.0
var wobble_phase := 0.0
var flash_left := 0.0
var launched := false

@onready var sprite: Sprite2D = $Sprite


func setup(p_kind: Rules.Kind, p_angle: float, p_dist: float, speed_scale: float, rng: RandomNumberGenerator) -> void:
	kind = p_kind
	angle = p_angle
	dist = p_dist
	wobble_phase = rng.randf() * TAU
	var info: Dictionary = Rules.KIND_INFO[kind]
	radius = info["radius"]
	speed = info["speed"] * speed_scale
	position = Vector2.from_angle(angle) * dist
	rotation = angle
	apply_skin()


func step(delta: float, shield_angle: float) -> Dictionary:
	age += delta
	advance(delta)
	var previous := position
	position = Vector2.from_angle(travel_angle()) * dist
	rotation = (position - previous).angle()
	animate(delta)
	if previous.length() > Rules.SHIELD_RADIUS + radius and dist <= Rules.SHIELD_RADIUS + radius:
		var spread: float = asin(clampf(radius / maxf(dist, radius), 0.0, 1.0))
		if Rules.angular_distance(travel_angle(), shield_angle) <= Rules.SHIELD_HALF_ARC + spread:
			return {"kind": kind, "target": Rules.Target.SHIELD}
	if dist <= Rules.FIRE_RADIUS + radius:
		return {"kind": kind, "target": Rules.Target.FIRE}
	return {}


func advance(delta: float) -> void:
	match kind:
		Rules.Kind.STORM:
			if age < Rules.STORM_TELEGRAPH:
				dist -= Rules.STORM_CRAWL_SPEED * delta
			else:
				if not launched:
					launched = true
					flash_left = Rules.STORM_FLASH_TIME
				var t := age - Rules.STORM_TELEGRAPH
				dist -= minf(Rules.STORM_LAUNCH_SPEED + Rules.STORM_ACCEL * t, speed) * delta
		_:
			dist -= speed * delta


func travel_angle() -> float:
	match kind:
		Rules.Kind.MOTH:
			return angle + sin(age * 5.0 + wobble_phase) * 0.2
		Rules.Kind.FIREFLY:
			return angle + sin(age * 2.6 + wobble_phase) * 0.07
		_:
			return angle


func animate(delta: float) -> void:
	var info: Dictionary = Rules.KIND_INFO[kind]
	frame_time += delta * float(info["fps"])
	flash_left = maxf(flash_left - delta, 0.0)
	update_visual(int(frame_time) % int(info["frames"]))


func apply_skin() -> void:
	queue_redraw()


func update_visual(_frame: int) -> void:
	if kind == Rules.Kind.STORM:
		if flash_left > 0.0:
			modulate = Color(2.0, 2.0, 2.4)
		elif age < Rules.STORM_TELEGRAPH:
			modulate = Color(1.3, 1.4, 1.6) if int(age * 10.0) % 2 == 0 else Color(0.7, 0.8, 1.0)
		else:
			modulate = Color.WHITE
	queue_redraw()


func _draw() -> void:
	match kind:
		Rules.Kind.RAIN:
			var c: Color = Rules.COLORS["rain"]
			draw_colored_polygon(PackedVector2Array([Vector2(6, 0), Vector2(-1, -5), Vector2(-1, 5)]), c)
			draw_circle(Vector2(1, 0), 5.0, c)
			draw_circle(Vector2(3, -1), 1.5, Rules.COLORS["white"])
		Rules.Kind.STORM:
			draw_colored_polygon(PackedVector2Array([Vector2(9, 0), Vector2(0, 9), Vector2(-9, 0), Vector2(0, -9)]), Rules.COLORS["storm"])
			draw_colored_polygon(PackedVector2Array([Vector2(4, 0), Vector2(0, 4), Vector2(-4, 0), Vector2(0, -4)]), Rules.COLORS["storm_core"])
		Rules.Kind.MOTH:
			draw_circle(Vector2.ZERO, 8.0, Rules.COLORS["moth_dark"])
			draw_circle(Vector2.ZERO, 4.5, Rules.COLORS["moth"])
			draw_circle(Vector2(5, -2), 1.0, Rules.COLORS["flame_core"])
			draw_circle(Vector2(5, 2), 1.0, Rules.COLORS["flame_core"])
		Rules.Kind.FIREFLY:
			draw_circle(Vector2.ZERO, 8.0, Color(Rules.COLORS["firefly_glow"], 0.35))
			draw_circle(Vector2.ZERO, 4.5, Rules.COLORS["firefly"])
