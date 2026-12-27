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
	await press(main.menu.play_button)
	await wait(0.5)
	await snap("02_gameplay_start")
	await play_bot(4.5)
	send_touch(true, Vector2(90, 500))
	await wait(0.2)
	print("touch zones after press: ", main.touches)
	send_touch(false, Vector2(90, 500))
	await wait(0.1)
	print("touch zones after release: ", main.touches)
	await play_bot(0.5)
	await snap("03_gameplay")
	await press(main.hud.pause_button)
	await wait(0.3)
	print("state after pause press: ", main.state)
	await snap("04_pause")
	await press(main.pause_menu.resume_button)
	await wait(0.4)
	print("state after resume press: ", main.state)
	main.fuel = 18.0
	await play_bot(0.5)
	await snap("05_low_fuel")
	main.fuel = 0.01
	await wait_for(func() -> bool: return main.dying, 3.0)
	await wait(0.25)
	await snap("06_extinguish")
	await wait_for(func() -> bool: return main.state == Rules.GameState.GAME_OVER, 3.0)
	await wait(0.7)
	await snap("07_game_over")
	await press(main.game_over_ui.retry_button)
	await wait(0.3)
	print("state after retry press: ", main.state)
	await play_bot(1.0)
	await snap("08_retry")
	await press(main.hud.pause_button)
	await wait(0.3)
	await press(main.pause_menu.menu_button)
	await wait(0.6)
	print("state after menu press: ", main.state, " best ", SaveData.best_score)
	await snap("09_menu_best")
	await press(main.menu.play_button)
	await wait(0.2)
	Burst.spawn(main.arena, Vector2(0, -44), "rain", Vector2.UP)
	Burst.spawn(main.arena, Vector2(0, 44), "storm", Vector2.DOWN)
	Burst.spawn(main.arena, Vector2(-44, 0), "moth", Vector2.LEFT)
	Burst.spawn(main.arena, Vector2(44, 0), "catch", Vector2.RIGHT)
	Burst.spawn(main.arena, Vector2(0, -8), "fire", Vector2.UP)
	await wait(0.14)
	await snap("10_effects")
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
