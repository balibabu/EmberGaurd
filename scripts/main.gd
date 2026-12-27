class_name Main
extends Node

const EntityScene := preload("res://scenes/entity.tscn")

@onready var world: Node2D = $World
@onready var background: Background = $World/Background
@onready var arena: Node2D = $World/Arena
@onready var campfire: Campfire = $World/Arena/Campfire
@onready var shield: ShieldPivot = $World/Arena/ShieldPivot
@onready var projectiles: Node2D = $World/Arena/Projectiles
@onready var hud: Hud = $HUD
@onready var menu: MainMenu = $MainMenu
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var game_over_ui: GameOverScreen = $GameOver
@onready var how_to: HowToPlay = $HowToPlay

var state: Rules.GameState = Rules.GameState.MENU
var score := 0
var streak := 0
var fuel := Rules.FUEL_MAX
var elapsed := 0.0
var spawn_timer := 0.0
var hint_time := 0.0
var freeze_timer := 0.0
var shake := 0.0
var die_timer := 0.0
var dying := false
var moved_left := false
var moved_right := false
var prev_kind := -1
var prev_angle := 0.0
var prev_time := -100.0
var touches := {}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	get_viewport().size_changed.connect(layout)
	layout()
	hud.set_muted(SaveData.muted)
	go_to_menu()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			add_child(ScreenshotDriver.new())
		elif arg == "--autotest":
			add_child(load("res://tests/test_runner.gd").new())


func view_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func layout() -> void:
	var view := view_size()
	arena.position = view * Rules.FIRE_ANCHOR
	background.configure(view, arena.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == Rules.GameState.PLAYING and not dying:
		pause_game()


func _process(delta: float) -> void:
	update_shake(delta)
	if freeze_timer > 0.0:
		freeze_timer -= delta
		return
	if dying:
		die_timer += delta
		if die_timer >= Rules.EXTINGUISH_TIME:
			dying = false
			state = Rules.GameState.GAME_OVER
			var is_best := SaveData.submit_score(score)
			game_over_ui.open(score, SaveData.best_score, is_best)
		return
	if state == Rules.GameState.PLAYING:
		step(delta)


func step(delta: float) -> void:
	elapsed += delta
	hint_time += delta
	fuel -= Rules.fuel_drain(elapsed) * delta
	var direction := steer_direction()
	if direction < 0:
		moved_left = true
	elif direction > 0:
		moved_right = true
	shield.turn(direction, delta)
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn()
		spawn_timer = Rules.spawn_interval(elapsed)
	for node in projectiles.get_children():
		var entity := node as Entity
		if entity == null:
			continue
		var hit: Dictionary = entity.step(delta, shield.arc_angle(), shield.arc_angle_prev())
		if not hit.is_empty():
			resolve_hit(entity, hit)
	campfire.set_fuel(fuel / Rules.FUEL_MAX)
	hud.update_run(score, streak, hint_time, moved_left and moved_right, fuel / Rules.FUEL_MAX)
	if fuel <= 0.0:
		begin_game_over()


func start_game() -> void:
	get_tree().paused = false
	state = Rules.GameState.PLAYING
	clear_projectiles()
	score = 0
	streak = 0
	fuel = Rules.FUEL_MAX
	elapsed = 0.0
	hint_time = 0.0
	spawn_timer = Rules.FIRST_SPAWN_DELAY
	freeze_timer = 0.0
	shake = 0.0
	die_timer = 0.0
	dying = false
	moved_left = false
	moved_right = false
	prev_kind = -1
	prev_time = -100.0
	touches.clear()
	shield.rotation = 0.0
	shield.show()
	campfire.reset()
	Audio.set_fire_lit(true)
	menu.hide()
	pause_menu.hide()
	game_over_ui.hide()
	hud.show_game(true)
	hud.update_run(score, streak, hint_time, false, 1.0)


func begin_game_over() -> void:
	fuel = 0.0
	campfire.set_fuel(0.0)
	dying = true
	die_timer = 0.0
	touches.clear()
	clear_projectiles()
	campfire.extinguish()
	Audio.play("extinguish")
	Audio.set_fire_lit(false)
	shield.hide()
	hud.update_run(score, streak, hint_time, true, 0.0)


func pause_game() -> void:
	if state != Rules.GameState.PLAYING or dying:
		return
	state = Rules.GameState.PAUSED
	touches.clear()
	get_tree().paused = true
	pause_menu.show()


func resume_game() -> void:
	if state != Rules.GameState.PAUSED:
		return
	state = Rules.GameState.PLAYING
	touches.clear()
	get_tree().paused = false
	pause_menu.hide()


func go_to_menu() -> void:
	get_tree().paused = false
	state = Rules.GameState.MENU
	clear_projectiles()
	touches.clear()
	freeze_timer = 0.0
	dying = false
	campfire.reset()
	Audio.set_fire_lit(true)
	shield.rotation = 0.0
	shield.show()
	pause_menu.hide()
	game_over_ui.hide()
	hud.show_game(false)
	menu.open(SaveData.best_score)


func show_how_to() -> void:
	if state == Rules.GameState.PAUSED:
		pause_menu.hide()
	elif state != Rules.GameState.MENU:
		return
	how_to.open()


func on_how_to_closed() -> void:
	if state == Rules.GameState.PAUSED:
		pause_menu.show()


func toggle_mute() -> void:
	SaveData.set_muted(not SaveData.muted)
	hud.set_muted(SaveData.muted)
	Audio.refresh_ambience()
	if not SaveData.muted:
		Audio.play("button", 1.0, -4.0)


func spawn() -> void:
	var kind := Rules.pick_kind(elapsed, rng)
	var angle := rng.randf() * TAU
	angle = Rules.fair_angle(prev_kind, prev_angle, prev_time, kind, angle, elapsed, rng)
	spawn_at(kind, angle)


func spawn_at(kind: Rules.Kind, angle: float) -> void:
	var distance := Rules.spawn_distance(angle, view_size())
	var lane := Rules.lane_factor(angle, view_size(), Rules.KIND_INFO[kind]["block"])
	var entity: Entity = EntityScene.instantiate()
	projectiles.add_child(entity)
	entity.setup(kind, angle, distance, Rules.speed_scale(elapsed) * lane, rng)
	prev_kind = kind
	prev_angle = angle
	prev_time = elapsed


func resolve_hit(entity: Entity, hit: Dictionary) -> void:
	var outcome := Rules.resolve(hit["kind"], hit["target"], streak)
	streak = outcome["streak"]
	score += outcome["points"]
	fuel = clampf(fuel + outcome["fuel"], 0.0, Rules.FUEL_MAX)
	freeze_timer = maxf(freeze_timer, outcome["freeze"])
	shake = maxf(shake, outcome["shake"])
	var impact := entity.position.normalized() * Rules.FIRE_RADIUS * 0.8
	if hit["target"] == Rules.Target.SHIELD:
		var edge := entity.position.normalized() * Rules.SHIELD_RADIUS
		match hit["kind"]:
			Rules.Kind.RAIN:
				shield.flash()
				Fx.spawn(arena, edge, "splash")
				Audio.play("block_rain", 1.0, -4.0)
			Rules.Kind.STORM:
				shield.flash()
				Fx.spawn(arena, edge, "stormSplash")
				Audio.play("block_heavy", 1.1)
			Rules.Kind.MOTH:
				shield.flash()
				Fx.spawn(arena, edge, "mothBurst")
				Audio.play("block_heavy", 0.9)
			_:
				pass
		if outcome["points"] > 0:
			ScorePopup.spawn(arena, edge * 1.25, "+%d" % outcome["points"])
	else:
		match hit["kind"]:
			Rules.Kind.RAIN:
				campfire.hit_flash(Color.WHITE, 0.12)
				Fx.spawn(arena, impact, "steam")
				Audio.play("fizzle", 1.0)
			Rules.Kind.STORM:
				campfire.hit_flash(Color.WHITE, 0.16)
				Fx.spawn(arena, impact, "stormSplash", 0.8)
				Audio.play("fizzle", 0.85)
			Rules.Kind.MOTH:
				campfire.flicker_rapidly()
				Fx.spawn(arena, impact, "mothBurst", 0.8)
				Audio.play("fizzle", 0.7)
			_:
				pass
	if outcome["catch"]:
		campfire.swell()
		Fx.spawn(arena, impact, "fireflyCatch")
		ScorePopup.spawn(arena, Vector2(0, -66), "+%d" % int(outcome["fuel"]), Rules.COLORS["firefly"])
		Audio.chime(streak)
	projectiles.remove_child(entity)
	entity.queue_free()


func clear_projectiles() -> void:
	for node in projectiles.get_children():
		projectiles.remove_child(node)
		node.queue_free()


func steer_direction() -> int:
	var left := Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)
	var right := Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
	for zone in touches.values():
		if zone == 0:
			left = true
		else:
			right = true
	if left == right:
		return 0
	return -1 if left else 1


func update_shake(delta: float) -> void:
	if shake > 0.0:
		shake = maxf(shake - 48.0 * delta, 0.0)
		world.position = Vector2(rng.randf_range(-shake, shake), rng.randf_range(-shake, shake))
	else:
		world.position = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if state == Rules.GameState.PLAYING:
			pause_game()
		elif state == Rules.GameState.PAUSED:
			resume_game()
		return
	var touch := event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed:
		touches[touch.index] = 0 if touch.position.x < view_size().x * 0.5 else 1
	else:
		touches.erase(touch.index)
