class_name Rules
extends RefCounted

enum Kind { RAIN, STORM, MOTH, FIREFLY }
enum Target { SHIELD, FIRE }
enum GameState { MENU, PLAYING, PAUSED, GAME_OVER }

const VIEW_SIZE := Vector2(360, 640)
const FIRE_ANCHOR := Vector2(0.5, 0.42)
const FIRE_RADIUS := 40.0
const SHIELD_RADIUS := 190.0 * Art.SCALE
const SHIELD_REACH := 11.0
const SHIELD_HALF_ARC := 29.0 * PI / 180.0
const SHIELD_SPEED := 480.0 * PI / 180.0
const SHIELD_FLASH_TIME := 0.09
const SPAWN_INSET := 12.0
const LANE_REFERENCE := 170.0
const LANE_MIN := 0.7
const EDGE_INSET := 24.0
const EDGE_CUE_RANGE := 36.0
const FAIRNESS_WINDOW := 0.5
const FAIRNESS_SEPARATION := 55.0 * PI / 180.0
const FUEL_MAX := 100.0
const DRAIN_BASE := 3.0
const DRAIN_STEP := 0.4
const DRAIN_STEP_SECONDS := 10.0
const DRAIN_CAP := 6.0
const HINT_TIME := 3.0
const FIRST_SPAWN_DELAY := 0.6
const STORM_TELEGRAPH := 0.55
const STORM_CRAWL_SPEED := 70.0
const STORM_LAUNCH_SPEED := 170.0
const STORM_ACCEL := 1100.0
const STORM_MAX_SPEED := 460.0
const STORM_FLASH_TIME := 0.12
const EXTINGUISH_TIME := 0.7
const SPEED_RAMP_SECONDS := 60.0
const SPEED_RAMP_FACTOR := 0.25

const COLORS := {
	"bg_outer": Color("121726"),
	"firefly": Color("FFD94A"),
}

const KIND_INFO := {
	Kind.RAIN: {"radius": 12.0, "block": 24.0, "speed": 165.0, "anim": "raindrop", "face": "raindropFace"},
	Kind.STORM: {"radius": 14.0, "block": 28.0, "speed": STORM_MAX_SPEED, "anim": "storm", "face": "stormFace"},
	Kind.MOTH: {"radius": 14.0, "block": 26.0, "speed": 135.0, "anim": "moth", "face": ""},
	Kind.FIREFLY: {"radius": 12.0, "block": 22.0, "speed": 105.0, "anim": "firefly", "face": ""},
}

const PHASES := [
	{"until": 15.0, "interval": 1.35, "pool": {Kind.RAIN: 0.65, Kind.FIREFLY: 0.35}},
	{"until": 35.0, "interval": 1.05, "pool": {Kind.RAIN: 0.5, Kind.STORM: 0.15, Kind.FIREFLY: 0.35}},
	{"until": 60.0, "interval": 0.85, "pool": {Kind.RAIN: 0.4, Kind.STORM: 0.25, Kind.MOTH: 0.1, Kind.FIREFLY: 0.25}},
	{"until": 1e9, "interval": 0.8, "floor": 0.48, "ramp": 60.0, "pool": {Kind.RAIN: 0.35, Kind.STORM: 0.25, Kind.MOTH: 0.2, Kind.FIREFLY: 0.2}},
]

const OUTCOMES := {
	Kind.RAIN: {
		Target.SHIELD: {"points": 2, "fuel": 0.0, "reset": false, "catch": false, "shake": 0.0, "freeze": 0.0},
		Target.FIRE: {"points": 0, "fuel": -22.0, "reset": true, "catch": false, "shake": 5.0, "freeze": 0.0},
	},
	Kind.STORM: {
		Target.SHIELD: {"points": 4, "fuel": 0.0, "reset": false, "catch": false, "shake": 2.0, "freeze": 0.04},
		Target.FIRE: {"points": 0, "fuel": -30.0, "reset": true, "catch": false, "shake": 9.0, "freeze": 0.0},
	},
	Kind.MOTH: {
		Target.SHIELD: {"points": 8, "fuel": 0.0, "reset": false, "catch": false, "shake": 3.0, "freeze": 0.05},
		Target.FIRE: {"points": 0, "fuel": -35.0, "reset": true, "catch": false, "shake": 9.0, "freeze": 0.0},
	},
	Kind.FIREFLY: {
		Target.SHIELD: {"points": 0, "fuel": 0.0, "reset": true, "catch": false, "shake": 0.0, "freeze": 0.0},
		Target.FIRE: {"points": 10, "fuel": 12.0, "reset": false, "catch": true, "shake": 0.0, "freeze": 0.0},
	},
}


static func fuel_drain(elapsed: float) -> float:
	return minf(DRAIN_BASE + floorf(elapsed / DRAIN_STEP_SECONDS) * DRAIN_STEP, DRAIN_CAP)


static func multiplier(streak: int) -> int:
	if streak >= 20:
		return 5
	if streak >= 10:
		return 3
	if streak >= 5:
		return 2
	return 1


static func phase_index(elapsed: float) -> int:
	for i in PHASES.size():
		if elapsed < float(PHASES[i]["until"]):
			return i
	return PHASES.size() - 1


static func spawn_interval(elapsed: float) -> float:
	var index := phase_index(elapsed)
	var phase: Dictionary = PHASES[index]
	if phase.has("floor"):
		var start := float(PHASES[index - 1]["until"])
		var t := clampf((elapsed - start) / float(phase["ramp"]), 0.0, 1.0)
		return lerpf(float(phase["interval"]), float(phase["floor"]), t)
	return float(phase["interval"])


static func pick_kind(elapsed: float, rng: RandomNumberGenerator) -> Kind:
	var pool: Dictionary = PHASES[phase_index(elapsed)]["pool"]
	var roll := rng.randf()
	for kind in pool:
		roll -= float(pool[kind])
		if roll <= 0.0:
			return kind
	return Kind.RAIN


static func speed_scale(elapsed: float) -> float:
	return 1.0 + SPEED_RAMP_FACTOR * clampf(elapsed / SPEED_RAMP_SECONDS, 0.0, 1.0)


static func is_threat(kind: Kind) -> bool:
	return kind != Kind.FIREFLY


static func angular_distance(a: float, b: float) -> float:
	return absf(wrapf(a - b, -PI, PI))


static func fair_angle(prev_kind: int, prev_angle: float, prev_time: float, kind: Kind, angle: float, now: float, rng: RandomNumberGenerator) -> float:
	if prev_kind < 0 or is_threat(prev_kind as Kind) == is_threat(kind) or now - prev_time > FAIRNESS_WINDOW:
		return angle
	if angular_distance(prev_angle, angle) >= FAIRNESS_SEPARATION:
		return angle
	var away := FAIRNESS_SEPARATION + rng.randf_range(0.0, 0.4)
	var side := 1.0 if wrapf(angle - prev_angle, -PI, PI) >= 0.0 else -1.0
	return wrapf(prev_angle + side * away, 0.0, TAU)


static func ray_to_rect(origin: Vector2, dir: Vector2, rect: Rect2) -> float:
	var best := 1e9
	if dir.x > 0.0001:
		best = minf(best, (rect.end.x - origin.x) / dir.x)
	elif dir.x < -0.0001:
		best = minf(best, (rect.position.x - origin.x) / dir.x)
	if dir.y > 0.0001:
		best = minf(best, (rect.end.y - origin.y) / dir.y)
	elif dir.y < -0.0001:
		best = minf(best, (rect.position.y - origin.y) / dir.y)
	return best


static func spawn_distance(angle: float, view: Vector2) -> float:
	return ray_to_rect(FIRE_ANCHOR * view, Vector2.from_angle(angle), Rect2(Vector2.ZERO, view)) - SPAWN_INSET


static func lane_factor(angle: float, view: Vector2, block_radius: float) -> float:
	var runup := spawn_distance(angle, view) - (SHIELD_RADIUS + SHIELD_REACH + block_radius)
	return clampf(runup / LANE_REFERENCE, LANE_MIN, 1.0)


static func edge_distance(angle: float, view: Vector2) -> float:
	return ray_to_rect(FIRE_ANCHOR * view, Vector2.from_angle(angle), Rect2(Vector2.ZERO, view).grow(-EDGE_INSET))


static func resolve(kind: Kind, target: Target, streak: int) -> Dictionary:
	var outcome: Dictionary = OUTCOMES[kind][target].duplicate()
	outcome["kind"] = kind
	outcome["target"] = target
	if outcome["catch"]:
		outcome["streak"] = streak + 1
		outcome["multiplier"] = multiplier(streak + 1)
		outcome["points"] = int(outcome["points"]) * int(outcome["multiplier"])
	else:
		outcome["streak"] = 0 if outcome["reset"] else streak
		outcome["multiplier"] = multiplier(outcome["streak"])
	return outcome
