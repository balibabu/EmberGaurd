extends Node

const SOUNDS := {
	"block_rain": preload("res://assets/audio/block_rain.wav"),
	"block_heavy": preload("res://assets/audio/block_heavy.wav"),
	"chime": preload("res://assets/audio/chime.wav"),
	"button": preload("res://assets/audio/button.wav"),
	"fizzle": preload("res://assets/audio/fizzle.wav"),
	"extinguish": preload("res://assets/audio/extinguish.wav"),
}
const AMBIENCE := preload("res://assets/audio/ambience.wav")
const POOL_SIZE := 10
const CHIME_STEP := pow(2.0, 1.0 / 12.0)

var players: Array[AudioStreamPlayer] = []
var next_player := 0
var ambience: AudioStreamPlayer
var fire_lit := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		players.append(player)
	ambience = AudioStreamPlayer.new()
	ambience.stream = AMBIENCE
	ambience.volume_db = -12.0
	add_child(ambience)
	refresh_ambience()


func play(sound: String, pitch := 1.0, volume_db := 0.0) -> void:
	if SaveData.muted:
		return
	var player := players[next_player]
	next_player = (next_player + 1) % POOL_SIZE
	player.stream = SOUNDS[sound]
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()


func chime(streak: int) -> void:
	play("chime", pow(CHIME_STEP, minf(streak, 12)), -2.0)


func set_fire_lit(lit: bool) -> void:
	fire_lit = lit
	refresh_ambience()


func refresh_ambience() -> void:
	var should := fire_lit and not SaveData.muted
	if should and not ambience.playing:
		ambience.play()
	elif not should and ambience.playing:
		ambience.stop()


func stop_all() -> void:
	for player in players:
		player.stop()
	ambience.stop()


func attach_clicks(root: Node) -> void:
	for node in root.find_children("*", "BaseButton", true, false):
		node.pressed.connect(func() -> void: play("button", 1.0, -4.0))
