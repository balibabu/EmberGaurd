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
	rotation = 0.0 if kind == Rules.Kind.FIREFLY else angle
	apply_skin()


func step(delta: float, shield_angle: float) -> Dictionary:
	age += delta
	advance(delta)
	var previous := position
	position = Vector2.from_angle(travel_angle()) * dist
	if kind != Rules.Kind.FIREFLY:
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


const TEXTURES := {
	Rules.Kind.RAIN: preload("res://assets/sprites/raindrop_sheet.png"),
	Rules.Kind.STORM: preload("res://assets/sprites/stormdrop_sheet.png"),
	Rules.Kind.MOTH: preload("res://assets/sprites/moth_sheet.png"),
	Rules.Kind.FIREFLY: preload("res://assets/sprites/firefly_sheet.png"),
}


func apply_skin() -> void:
	sprite.texture = TEXTURES[kind]
	sprite.hframes = int(Rules.KIND_INFO[kind]["frames"])
	sprite.frame = 0
	modulate = Color.WHITE


func update_visual(frame: int) -> void:
	sprite.frame = frame
	if kind == Rules.Kind.STORM:
		if flash_left > 0.0:
			modulate = Color(2.0, 2.0, 2.4)
		elif age < Rules.STORM_TELEGRAPH:
			modulate = Color(1.3, 1.4, 1.6) if int(age * 10.0) % 2 == 0 else Color(0.7, 0.8, 1.0)
		else:
			modulate = Color.WHITE
