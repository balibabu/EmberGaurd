class_name Burst
extends CPUParticles2D

const PARTICLE := preload("res://assets/sprites/particle.png")

const PRESETS := {
	"rain": {"amount": 8, "lifetime": 0.35, "speed": [90.0, 170.0], "spread": 70.0, "gravity": Vector2(0, 70), "scale": [1.0, 2.0], "colors": ["7DE3F2", "FFFFFF"]},
	"storm": {"amount": 14, "lifetime": 0.45, "speed": [110.0, 210.0], "spread": 80.0, "gravity": Vector2(0, 100), "scale": [1.0, 2.5], "colors": ["6FB7FF", "E4EFFF"]},
	"moth": {"amount": 12, "lifetime": 0.5, "speed": [70.0, 150.0], "spread": 85.0, "gravity": Vector2(0, -30), "scale": [1.0, 2.0], "colors": ["C42D3D", "FF7A3D"]},
	"catch": {"amount": 14, "lifetime": 0.65, "speed": [26.0, 64.0], "spread": 180.0, "gravity": Vector2.ZERO, "scale": [1.0, 2.0], "colors": ["FFD74A", "FFF6D0"]},
	"fire": {"amount": 10, "lifetime": 0.6, "speed": [60.0, 130.0], "spread": 55.0, "gravity": Vector2(0, -80), "scale": [1.0, 2.5], "colors": ["FF7A3D", "FFC857"]},
}


static func spawn(parent: Node, position: Vector2, kind: String, direction := Vector2.UP) -> void:
	var cfg: Dictionary = PRESETS[kind]
	var burst := Burst.new()
	burst.texture = PARTICLE
	burst.position = position
	burst.emitting = false
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = int(cfg["amount"])
	burst.lifetime = cfg["lifetime"]
	burst.direction = direction
	burst.spread = cfg["spread"]
	burst.gravity = cfg["gravity"]
	burst.initial_velocity_min = cfg["speed"][0]
	burst.initial_velocity_max = cfg["speed"][1]
	burst.scale_amount_min = cfg["scale"][0]
	burst.scale_amount_max = cfg["scale"][1]
	burst.color_initial_ramp = tint_ramp(cfg["colors"])
	burst.color_ramp = fade_ramp()
	burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 4.0
	parent.add_child(burst)
	burst.emitting = true
	burst.get_tree().create_timer(cfg["lifetime"] + 0.2).timeout.connect(burst.queue_free)


static func tint_ramp(colors: Array) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color(colors[0]), Color(colors[1])])
	return gradient


static func fade_ramp() -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	return gradient
