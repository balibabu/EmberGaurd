class_name HowToPlay
extends CanvasLayer

signal closed

const THREATS := ["raindrop", "storm", "moth"]
const THREAT_FACES := ["raindropFace", "stormFace", ""]
const THREAT_X := [-30.0, 0.0, 30.0]
const THREAT_Y := [-8.0, -14.0, -8.0]
const FLY_START := Vector2(24, 34)
const FLY_END := Vector2(62, 38)
const FLY_PERIOD := 2.2
const FILL_WIDTH := 80.0

@onready var root: Control = $Root
@onready var close_button: Button = $Root/Panel/Close
@onready var spin_pivot: Node2D = $Root/Panel/Rows/Spin/Vignette/Pivot
@onready var spin_shield: SheetAnim = $Root/Panel/Rows/Spin/Vignette/Pivot/Shield
@onready var block_shield: SheetAnim = $Root/Panel/Rows/Block/Vignette/Shield
@onready var threats_root: Node2D = $Root/Panel/Rows/Block/Vignette/Threats
@onready var firefly: SheetAnim = $Root/Panel/Rows/Refuel/Vignette/Firefly
@onready var refuel_fire: SheetAnim = $Root/Panel/Rows/Refuel/Vignette/Fire
@onready var fuel_fill: TextureRect = $Root/Panel/Rows/Fuel/Vignette/FuelFill

var time := 0.0
var block_timer := 0.0
var fly_phase := 0.0
var threats: Array[SheetAnim] = []


func _ready() -> void:
	UiTheme.apply(root)
	Audio.attach_clicks(root)
	close_button.pressed.connect(close)
	UiTheme.icon($Root/Panel/Rows/Spin/Vignette/ArrowLeft, "ui", "left", Vector2(22, 22))
	UiTheme.icon($Root/Panel/Rows/Spin/Vignette/ArrowRight, "ui", "right", Vector2(22, 22))
	for fire in [$Root/Panel/Rows/Spin/Vignette/Fire, refuel_fire]:
		Art.apply(fire, "fire", "steady")
	Art.apply(spin_shield, "shield", "idle")
	Art.apply(block_shield, "shield", "idle")
	block_shield.finished.connect(func() -> void: Art.apply(block_shield, "shield", "idle"))
	Art.apply(firefly, "creatures", "firefly")
	var fill := AtlasTexture.new()
	fill.atlas = preload("res://assets/art/sheets/fuel_fill_low.png")
	fill.region = Rect2(0, 0, 500, 40)
	fuel_fill.texture = fill
	for i in THREATS.size():
		var threat := SheetAnim.new()
		Art.apply(threat, "creatures", THREATS[i])
		threat.scale = Vector2.ONE * Art.SCALE * 0.5
		threat.position = Vector2(THREAT_X[i], THREAT_Y[i])
		threats_root.add_child(threat)
		threats.append(threat)
		if THREAT_FACES[i] != "":
			var face := SheetAnim.new()
			Art.apply(face, "creatures", THREAT_FACES[i])
			face.scale = threat.scale
			threat.add_child(face)


func open() -> void:
	time = 0.0
	block_timer = 0.0
	fly_phase = 0.0
	show()


func close() -> void:
	hide()
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	time += delta
	spin_pivot.rotation += delta * 1.7
	block_timer += delta
	if block_timer >= 1.1:
		block_timer = 0.0
		Art.apply(block_shield, "shield", "block")
	for i in threats.size():
		threats[i].position.y = THREAT_Y[i] + sin(time * 3.0 + i * 1.3) * 2.0
	fly_phase += delta / FLY_PERIOD
	if fly_phase >= 1.0:
		fly_phase = 0.0
		Fx.spawn(refuel_fire.get_parent(), refuel_fire.position, "fireflyCatch", 0.14 / Art.SCALE)
	firefly.position = FLY_START.lerp(FLY_END, ease(fly_phase, 0.6)) + Vector2(0, sin(time * 5.0) * 2.0)
	firefly.visible = fly_phase < 0.9
	fuel_fill.size.x = FILL_WIDTH * (0.16 + 0.08 * sin(time * 3.0))
	fuel_fill.modulate.a = 0.6 + 0.4 * (0.5 + 0.5 * sin(time * 9.0))
