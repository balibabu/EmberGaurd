class_name Bot
extends RefCounted

static func drive(main: Main) -> void:
	var best := 1e9
	var goal := 0.0
	var found := false
	for node in main.projectiles.get_children():
		var entity := node as Entity
		if entity == null:
			continue
		var speed: float = Rules.KIND_INFO[entity.kind]["speed"]
		var eta := (entity.dist - Rules.SHIELD_RADIUS) / speed
		if eta < best:
			best = eta
			goal = entity.travel_angle() if Rules.is_threat(entity.kind) else entity.travel_angle() + PI
			found = true
	if not found:
		main.touches = {}
		return
	var diff := wrapf(goal - main.shield.arc_angle(), -PI, PI)
	if absf(diff) < 0.04:
		main.touches = {}
	elif diff < 0.0:
		main.touches = {0: 0}
	else:
		main.touches = {0: 1}
