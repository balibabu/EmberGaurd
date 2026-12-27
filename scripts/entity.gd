class_name Entity
extends Node2D

var kind: Rules.Kind = Rules.Kind.RAIN
var angle := 0.0
var dist := 200.0
var speed := 100.0
var radius := 5.0
var block_radius := 10.0
var age := 0.0
var wobble_phase := 0.0
var flash_left := 0.0
var launched := false
var spawn_dist := 0.0
var marker: EdgeMarker

@onready var sprite: SheetAnim = $Sprite
@onready var face: SheetAnim = $Face


func setup(p_kind: Rules.Kind, p_angle: float, p_dist: float, speed_scale: float, rng: RandomNumberGenerator) -> void:
	kind = p_kind
	angle = p_angle
	dist = p_dist
	spawn_dist = p_dist
	wobble_phase = rng.randf() * TAU
	var info: Dictionary = Rules.KIND_INFO[kind]
	radius = info["radius"]
	block_radius = info["block"]
	speed = info["speed"] * speed_scale
	position = Vector2.from_angle(angle) * dist
	apply_skin()


func step(delta: float, shield_angle: float, shield_prev_angle: float = NAN) -> Dictionary:
	age += delta
	advance(delta)
	var previous := position
	position = Vector2.from_angle(travel_angle()) * dist
	if kind != Rules.Kind.FIREFLY:
		sprite.rotation = (position - previous).angle()
	update_visual(delta)
	update_marker()
	var guard := Rules.SHIELD_RADIUS + Rules.SHIELD_REACH + block_radius
	var inner := Rules.SHIELD_RADIUS - Rules.SHIELD_REACH - block_radius
	if dist <= guard and dist > inner:
		var spread: float = asin(clampf(block_radius / maxf(dist, block_radius), 0.0, 1.0))
		if covered_by(shield_angle, spread):
			return {"kind": kind, "target": Rules.Target.SHIELD}
		if not is_nan(shield_prev_angle) and covered_by(shield_prev_angle, spread):
			return {"kind": kind, "target": Rules.Target.SHIELD}
	if dist <= Rules.FIRE_RADIUS + radius:
		return {"kind": kind, "target": Rules.Target.FIRE}
	return {}


func covered_by(shield_angle: float, spread: float) -> bool:
	return Rules.angular_distance(travel_angle(), shield_angle) <= Rules.SHIELD_HALF_ARC + spread


func update_marker() -> void:
	if marker == null:
		return
	marker.visible = dist > spawn_dist - Rules.EDGE_CUE_RANGE
	if marker.visible:
		var view := get_viewport_rect().size
		marker.position = Vector2.from_angle(angle) * Rules.edge_distance(angle, view) - position
		marker.rotation = angle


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


func apply_skin() -> void:
	var info: Dictionary = Rules.KIND_INFO[kind]
	Art.apply(sprite, "creatures", info["anim"])
	face.visible = info["face"] != ""
	if face.visible:
		Art.apply(face, "creatures", info["face"])
	modulate = Color.WHITE
	if marker == null:
		marker = EdgeMarker.new()
		add_child(marker)
		marker.visible = false


func update_visual(delta: float) -> void:
	flash_left = maxf(flash_left - delta, 0.0)
	if kind != Rules.Kind.STORM:
		return
	if flash_left > 0.0:
		modulate = Color(1.9, 1.9, 2.2)
	elif age < Rules.STORM_TELEGRAPH:
		var pulse := 0.5 + 0.5 * sin(age * 24.0)
		modulate = Color(1.0 + pulse * 0.5, 1.0 + pulse * 0.6, 1.2 + pulse * 0.6)
		sprite.scale = Vector2.ONE * Art.SCALE * (1.0 + pulse * 0.12)
	else:
		modulate = Color.WHITE
		sprite.scale = Vector2.ONE * Art.SCALE
