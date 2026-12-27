class_name ScreenshotDriver
extends Node

var main: Main
var out_dir := ""


func _ready() -> void:
	main = get_parent() as Main
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			out_dir = arg.trim_prefix("--shots=")
	if out_dir.is_empty():
		queue_free()
		return
	main.rng.seed = 2024
	DirAccess.make_dir_recursive_absolute(out_dir)
	run()


func run() -> void:
	await wait(0.9)
	await snap("01_menu")
	await press(main.menu.how_to_button)
	await wait(0.9)
	await snap("02_how_to")
	await press(main.how_to.close_button)
	await wait(0.3)
	await press(main.menu.play_button)
	await wait(0.5)
	await snap("03_gameplay_start")
	await play_bot(4.5)
	send_touch(true, Vector2(90, 500))
	await wait(0.2)
	print("touch zones after press: ", main.touches)
	send_touch(false, Vector2(90, 500))
	await wait(0.1)
	print("touch zones after release: ", main.touches)
	await play_bot(0.5)
	await snap("04_gameplay")
	main.spawn_at(Rules.Kind.STORM, PI)
	main.spawn_at(Rules.Kind.RAIN, 0.0)
	main.spawn_at(Rules.Kind.MOTH, -PI * 0.3)
	main.spawn_at(Rules.Kind.FIREFLY, PI * 0.8)
	await wait(0.15)
	await snap("04b_edge_warnings")
	await wait(0.42)
	await snap("04c_storm_launch")
	await press(main.hud.pause_button)
	await wait(0.3)
	print("state after pause press: ", main.state)
	await snap("05_pause")
	await press(main.pause_menu.how_to_button)
	await wait(0.9)
	await snap("06_how_to_pause")
	await press(main.how_to.close_button)
	await wait(0.3)
	print("pause visible after how-to close: ", main.pause_menu.visible)
	await press(main.pause_menu.resume_button)
	await wait(0.4)
	print("state after resume press: ", main.state)
	main.fuel = 18.0
	await play_bot(0.5)
	await snap("07_low_fuel")
	main.fuel = 0.01
	await wait_for(func() -> bool: return main.dying, 3.0)
	await wait(0.25)
	await snap("08_extinguish")
	await wait_for(func() -> bool: return main.state == Rules.GameState.GAME_OVER, 3.0)
	await wait(0.7)
	await snap("09_game_over")
	await press(main.game_over_ui.retry_button)
	await wait(0.3)
	print("state after retry press: ", main.state)
	await play_bot(1.0)
	await snap("10_retry")
	await press(main.hud.pause_button)
	await wait(0.3)
	await press(main.pause_menu.menu_button)
	await wait(0.6)
	print("state after menu press: ", main.state, " best ", SaveData.best_score)
	await snap("11_menu_best")
	await press(main.menu.play_button)
	await wait(0.2)
	var radius: float = Rules.SHIELD_RADIUS
	Fx.spawn(main.arena, Vector2(0, -radius), "splash")
	Fx.spawn(main.arena, Vector2(radius * 0.7, -radius * 0.7), "stormSplash")
	Fx.spawn(main.arena, Vector2(radius, 0), "mothBurst")
	Fx.spawn(main.arena, Vector2(radius * 0.5, radius * 0.85), "shieldSpark")
	Fx.spawn(main.arena, Vector2(0, -20), "fireflyCatch")
	Fx.spawn(main.arena, Vector2(-radius * 0.7, -radius * 0.3), "steam")
	ScorePopup.spawn(main.arena, Vector2(radius * 0.5, -radius), "+4", Color.WHITE)
	ScorePopup.spawn(main.arena, Vector2(0, -70), "+12", Rules.COLORS["firefly"])
	await wait(0.16)
	await snap("12_effects")
	print("screenshots done")
	Audio.stop_all()
	await wait(0.1)
	get_tree().quit()


func play_bot(seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds and main.state == Rules.GameState.PLAYING:
		Bot.drive(main)
		await get_tree().process_frame
		elapsed += get_process_delta_time()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func wait_for(predicate: Callable, timeout: float) -> void:
	var elapsed := 0.0
	while elapsed < timeout:
		if predicate.call():
			return
		await get_tree().process_frame
		elapsed += get_process_delta_time()


func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	image.save_png(path)
	print("saved ", path)


func press(button: Control) -> void:
	var center: Vector2 = button.get_global_rect().get_center()
	send_touch(true, center)
	await get_tree().process_frame
	send_touch(false, center)


func send_touch(pressed: bool, logical: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = pressed
	touch.position = get_window().get_final_transform() * logical
	Input.parse_input_event(touch)
