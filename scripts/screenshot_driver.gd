class_name ScreenshotDriver
extends Node

var main: Main
var out_dir := ""
var phase := 0
var timer := 0.0
var touch_tested := false
var touch_released := false
var restart_pending := false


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


func _process(delta: float) -> void:
	timer += delta
	match phase:
		0:
			if timer >= 0.4:
				snap("01_gameplay_start")
				next()
		1:
			Bot.drive(main)
			if timer >= 0.2 and not touch_tested:
				touch_tested = true
				send_touch(true, Vector2(90, 500))
				print("touch zones after press: ", main.touches)
			if timer >= 0.7 and not touch_released:
				touch_released = true
				send_touch(false, Vector2(90, 500))
				print("touch zones after release: ", main.touches)
			if timer >= 5.0:
				snap("02_gameplay")
				next()
		2:
			Bot.drive(main)
			main.fuel = 18.0
			if timer >= 0.5:
				snap("03_low_fuel")
				main.fuel = 0.01
				next()
		3:
			if main.dying and timer >= 0.35:
				snap("04_extinguish")
				next()
			if timer > 3.0:
				next()
		4:
			if main.state == Rules.GameState.GAME_OVER:
				snap("05_game_over")
				restart_pending = true
				next()
		5:
			if restart_pending:
				restart_pending = false
				main.start_game()
			Bot.drive(main)
			if timer >= 1.0:
				snap("06_retry")
				print("screenshots done")
				get_tree().quit()


func next() -> void:
	phase += 1
	timer = 0.0


func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	image.save_png(path)
	print("saved ", path)


func send_touch(pressed: bool, logical: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = pressed
	touch.position = get_window().get_final_transform() * logical
	Input.parse_input_event(touch)
