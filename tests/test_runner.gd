extends Node

var failures := 0
var checks := 0
var started := false
const DT := 1.0 / 60.0


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + label)


func _process(_delta: float) -> void:
	if started:
		return
	started = true
	var save: Node = get_tree().root.get_node("SaveData")
	save.path = "user://emberguard_test.cfg"
	run_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.path))
	await finish()


func finish() -> void:
	get_tree().root.get_node("Audio").stop_all()
	await get_tree().create_timer(0.1).timeout
	get_tree().quit(1 if failures > 0 else 0)


func run_all() -> void:
	test_drain()
	test_multiplier()
	test_phases()
	test_fairness()
	test_spawn_distance()
	test_outcomes()
	test_entity_hits()
	test_shield_arc()
	test_lane_factor()
	test_edge_warnings()
	test_campfire_look()
	test_how_to_play()
	test_run_and_retry()
	test_pause_and_menu()
	test_bot_run()
	test_steering()
	test_save_data()
	print("checks=%d failures=%d" % [checks, failures])


func test_drain() -> void:
	check(is_equal_approx(Rules.fuel_drain(0.0), 3.0), "drain at 0s")
	check(is_equal_approx(Rules.fuel_drain(9.9), 3.0), "drain at 9.9s")
	check(is_equal_approx(Rules.fuel_drain(10.0), 3.4), "drain at 10s")
	check(is_equal_approx(Rules.fuel_drain(59.0), 5.0), "drain at 59s")
	check(is_equal_approx(Rules.fuel_drain(75.0), 5.8), "drain at 75s")
	check(is_equal_approx(Rules.fuel_drain(80.0), 6.0), "drain caps at 6.0")
	check(is_equal_approx(Rules.fuel_drain(500.0), 6.0), "drain stays capped")


func test_multiplier() -> void:
	check(Rules.multiplier(0) == 1 and Rules.multiplier(4) == 1, "multiplier tier 1")
	check(Rules.multiplier(5) == 2 and Rules.multiplier(9) == 2, "multiplier tier 2")
	check(Rules.multiplier(10) == 3 and Rules.multiplier(19) == 3, "multiplier tier 3")
	check(Rules.multiplier(20) == 5 and Rules.multiplier(99) == 5, "multiplier tier 5")


func test_phases() -> void:
	check(is_equal_approx(Rules.spawn_interval(0.0), 1.35), "interval phase 1")
	check(is_equal_approx(Rules.spawn_interval(14.9), 1.35), "interval phase 1 end")
	check(is_equal_approx(Rules.spawn_interval(15.0), 1.05), "interval phase 2")
	check(is_equal_approx(Rules.spawn_interval(35.0), 0.85), "interval phase 3")
	check(is_equal_approx(Rules.spawn_interval(60.0), 0.8), "interval phase 4 start")
	check(is_equal_approx(Rules.spawn_interval(90.0), 0.64), "interval phase 4 mid")
	check(is_equal_approx(Rules.spawn_interval(120.0), 0.48), "interval phase 4 floor")
	check(is_equal_approx(Rules.spawn_interval(999.0), 0.48), "interval floor holds")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var counts := {Rules.Kind.RAIN: 0, Rules.Kind.STORM: 0, Rules.Kind.MOTH: 0, Rules.Kind.FIREFLY: 0}
	for i in 20000:
		counts[Rules.pick_kind(5.0, rng)] += 1
	check(counts[Rules.Kind.STORM] == 0 and counts[Rules.Kind.MOTH] == 0, "phase 1 has no storm or moth")
	check(absf(float(counts[Rules.Kind.FIREFLY]) / 20000.0 - 0.35) < 0.02, "phase 1 firefly share ~35%")
	counts = {Rules.Kind.RAIN: 0, Rules.Kind.STORM: 0, Rules.Kind.MOTH: 0, Rules.Kind.FIREFLY: 0}
	for i in 20000:
		counts[Rules.pick_kind(100.0, rng)] += 1
	check(absf(float(counts[Rules.Kind.MOTH]) / 20000.0 - 0.2) < 0.02, "phase 4 moth share ~20%")
	check(absf(float(counts[Rules.Kind.STORM]) / 20000.0 - 0.25) < 0.02, "phase 4 storm share ~25%")


func test_fairness() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var same := Rules.fair_angle(Rules.Kind.RAIN, 1.0, 10.0, Rules.Kind.STORM, 1.05, 10.2, rng)
	check(is_equal_approx(same, 1.05), "same category keeps angle")
	var late := Rules.fair_angle(Rules.Kind.RAIN, 1.0, 10.0, Rules.Kind.FIREFLY, 1.05, 10.6, rng)
	check(is_equal_approx(late, 1.05), "outside window keeps angle")
	var apart := Rules.fair_angle(Rules.Kind.RAIN, 1.0, 10.0, Rules.Kind.FIREFLY, 2.2, 10.3, rng)
	check(is_equal_approx(apart, 2.2), "already separated keeps angle")
	var pushed := Rules.fair_angle(Rules.Kind.RAIN, 1.0, 10.0, Rules.Kind.FIREFLY, 1.05, 10.3, rng)
	check(Rules.angular_distance(1.0, pushed) >= Rules.FAIRNESS_SEPARATION - 0.001, "unfair angle is pushed to 55deg")
	check(pushed >= 0.0 and pushed < TAU, "pushed angle stays wrapped")
	var none := Rules.fair_angle(-1, 1.0, 10.0, Rules.Kind.FIREFLY, 1.05, 10.3, rng)
	check(is_equal_approx(none, 1.05), "first spawn is unconstrained")


func test_spawn_distance() -> void:
	var view := Rules.VIEW_SIZE
	check(is_equal_approx(Rules.spawn_distance(0.0, view), 180.0 - Rules.SPAWN_INSET), "spawn right edge")
	check(is_equal_approx(Rules.spawn_distance(-PI / 2.0, view), 268.8 - Rules.SPAWN_INSET), "spawn top edge")
	check(is_equal_approx(Rules.spawn_distance(PI / 2.0, view), 371.2 - Rules.SPAWN_INSET), "spawn bottom edge")
	var diagonal := Rules.spawn_distance(-PI / 4.0, view)
	check(is_equal_approx(diagonal, 180.0 * sqrt(2.0) - Rules.SPAWN_INSET), "spawn toward top-right exits via right edge")
	var closest: float = Rules.spawn_distance(PI, view)
	var guard: float = Rules.SHIELD_RADIUS + Rules.SHIELD_REACH + Rules.KIND_INFO[Rules.Kind.STORM]["block"]
	check(closest > guard + Rules.STORM_CRAWL_SPEED * Rules.STORM_TELEGRAPH, "every spawn point stays outside the guard ring for the whole telegraph")
	var point := Rules.FIRE_ANCHOR * view + Vector2.from_angle(0.3) * Rules.edge_distance(0.3, view)
	check(Rect2(Vector2.ZERO, view).grow(-Rules.EDGE_INSET).grow(0.5).has_point(point), "edge distance lands on the inset screen rect")


func test_shield_arc() -> void:
	var sheet: Dictionary = Art.SHEETS["shield"]
	var image: Image = sheet["texture"].get_image()
	var half := 0.0
	var min_r := 1e9
	var max_r := 0.0
	var orbit: float = Rules.SHIELD_RADIUS / Art.SCALE
	for y in range(0, int(sheet["h"]), 3):
		for x in range(0, int(sheet["w"]), 3):
			if image.get_pixel(x, y).a > 0.2:
				var from_fire := Vector2(x - sheet["w"] * 0.5 + orbit, y - sheet["h"] * 0.5)
				half = maxf(half, absf(from_fire.angle()))
				min_r = minf(min_r, from_fire.length())
				max_r = maxf(max_r, from_fire.length())
	check(half <= Rules.SHIELD_HALF_ARC, "hit arc (%.1f deg) covers the shield art (%.1f deg)" % [rad_to_deg(Rules.SHIELD_HALF_ARC), rad_to_deg(half)])
	check(absf((min_r + max_r) * 0.5 * Art.SCALE - Rules.SHIELD_RADIUS) < 1.5, "shield art is centred on the orbit radius")
	check((max_r - min_r) * 0.5 * Art.SCALE <= Rules.SHIELD_REACH + 0.5, "shield reach covers the art's thickness")


func test_lane_factor() -> void:
	var view := Rules.VIEW_SIZE
	var side: float = Rules.lane_factor(0.0, view, 24.0)
	check(is_equal_approx(side, Rules.LANE_MIN), "side lanes use the minimum speed factor")
	check(Rules.lane_factor(-PI / 2.0, view, 24.0) > side, "top lane faster than the sides")
	check(is_equal_approx(Rules.lane_factor(PI / 2.0, view, 24.0), 1.0), "bottom lanes at full speed")


func test_edge_warnings() -> void:
	var live := get_viewport().get_visible_rect().size
	var inset := Rect2(Vector2.ZERO, live).grow(-Rules.EDGE_INSET)
	for angle in [PI, 0.0, -PI / 2.0, PI / 2.0, PI * 0.75]:
		var entity := make_entity(Rules.Kind.STORM, angle, Rules.spawn_distance(angle, live))
		entity.step(DT, 0.0)
		check(entity.marker.visible, "edge marker shown at spawn (angle %.2f)" % angle)
		var marker_world: Vector2 = entity.position + entity.marker.position + Rules.FIRE_ANCHOR * live
		check(inset.grow(0.5).has_point(marker_world), "edge marker sits inside the inset rect (angle %.2f)" % angle)
		check(is_equal_approx(entity.marker.rotation, angle), "edge marker points at the fire")
		var elapsed := 0.0
		var hit := {}
		for i in 300:
			hit = entity.step(DT, angle + PI)
			elapsed += DT
			if not hit.is_empty():
				break
		check(not entity.marker.visible, "edge marker hidden once underway (angle %.2f)" % angle)
		check(hit.get("target") == Rules.Target.FIRE, "unblocked storm reaches the fire (angle %.2f)" % angle)
		entity.free()
	var view := Rules.VIEW_SIZE
	var side: float = Rules.spawn_distance(0.0, view)
	var guard: float = Rules.SHIELD_RADIUS + Rules.SHIELD_REACH + Rules.KIND_INFO[Rules.Kind.STORM]["block"]
	var launch_run: float = side - Rules.STORM_CRAWL_SPEED * Rules.STORM_TELEGRAPH - guard
	check(side > -Rules.KIND_INFO[Rules.Kind.STORM]["block"], "side storm telegraphs on screen")
	check(launch_run >= Rules.STORM_LAUNCH_SPEED * 0.15, "side storm still has a visible flight after the telegraph")


func test_outcomes() -> void:
	var o := Rules.resolve(Rules.Kind.RAIN, Rules.Target.SHIELD, 7)
	check(o["points"] == 2 and o["fuel"] == 0.0 and o["streak"] == 7, "rain blocked: +2, streak kept")
	o = Rules.resolve(Rules.Kind.STORM, Rules.Target.SHIELD, 0)
	check(o["points"] == 4 and is_equal_approx(o["freeze"], 0.04), "storm blocked: +4 with hit pause")
	o = Rules.resolve(Rules.Kind.MOTH, Rules.Target.SHIELD, 0)
	check(o["points"] == 8 and is_equal_approx(o["freeze"], 0.05), "moth blocked: +8 with hit pause")
	o = Rules.resolve(Rules.Kind.RAIN, Rules.Target.FIRE, 9)
	check(o["fuel"] == -22.0 and o["streak"] == 0 and o["points"] == 0, "rain hits fire: -22 fuel, streak reset")
	o = Rules.resolve(Rules.Kind.STORM, Rules.Target.FIRE, 9)
	check(o["fuel"] == -30.0 and o["streak"] == 0, "storm hits fire: -30 fuel, streak reset")
	o = Rules.resolve(Rules.Kind.MOTH, Rules.Target.FIRE, 9)
	check(o["fuel"] == -35.0 and o["streak"] == 0, "moth hits fire: -35 fuel, streak reset")
	o = Rules.resolve(Rules.Kind.FIREFLY, Rules.Target.SHIELD, 9)
	check(o["points"] == 0 and o["fuel"] == 0.0 and o["streak"] == 0, "firefly blocked: nothing gained, streak reset")
	o = Rules.resolve(Rules.Kind.FIREFLY, Rules.Target.FIRE, 4)
	check(o["fuel"] == 12.0 and o["streak"] == 5 and o["points"] == 20, "catch reaching streak 5 scores x2")
	o = Rules.resolve(Rules.Kind.FIREFLY, Rules.Target.FIRE, 9)
	check(o["streak"] == 10 and o["points"] == 30, "catch reaching streak 10 scores x3")
	o = Rules.resolve(Rules.Kind.FIREFLY, Rules.Target.FIRE, 19)
	check(o["streak"] == 20 and o["points"] == 50, "catch reaching streak 20 scores x5")


func make_entity(kind: Rules.Kind, p_angle: float, p_dist: float) -> Entity:
	var entity: Entity = load("res://scenes/entity.tscn").instantiate()
	get_tree().root.add_child(entity)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	entity.setup(kind, p_angle, p_dist, 1.0, rng)
	return entity


func test_entity_hits() -> void:
	var spawn: float = Rules.SHIELD_RADIUS + Rules.SHIELD_REACH + 30.0
	var entity := make_entity(Rules.Kind.RAIN, 0.0, spawn)
	var hit := {}
	for i in 40:
		hit = entity.step(DT, 0.0)
		if not hit.is_empty():
			break
	check(hit.get("target") == Rules.Target.SHIELD, "rain in front of shield is blocked")
	check(entity.dist > Rules.FIRE_RADIUS + entity.radius, "blocked rain stops before reaching the fire")
	check(entity.dist > Rules.SHIELD_RADIUS - Rules.SHIELD_REACH, "blocked rain stops at the shield arc")
	entity.free()
	entity = make_entity(Rules.Kind.RAIN, 0.0, spawn)
	hit = {}
	for i in 120:
		hit = entity.step(DT, PI)
		if not hit.is_empty():
			break
	check(hit.get("target") == Rules.Target.FIRE, "rain behind shield hits fire")
	entity.free()
	entity = make_entity(Rules.Kind.RAIN, 0.0, spawn)
	hit = {}
	var guard: float = Rules.SHIELD_RADIUS + Rules.SHIELD_REACH + entity.block_radius
	var edge: float = Rules.SHIELD_HALF_ARC + asin(entity.block_radius / guard) - 0.02
	for i in 120:
		hit = entity.step(DT, edge)
		if not hit.is_empty():
			break
	check(hit.get("target") == Rules.Target.SHIELD, "rain at shield edge still blocked")
	entity.free()
	entity = make_entity(Rules.Kind.RAIN, 0.0, spawn)
	hit = {}
	for i in 120:
		hit = entity.step(DT, edge + deg_to_rad(2.0))
		if not hit.is_empty():
			break
	check(hit.get("target") == Rules.Target.FIRE, "rain just past the art's end is not blocked")
	entity.free()
	entity = make_entity(Rules.Kind.RAIN, 0.0, spawn)
	hit = {}
	for i in 120:
		hit = entity.step(DT, edge + deg_to_rad(1.0), deg_to_rad(10.0))
		if not hit.is_empty():
			break
	check(hit.get("target") == Rules.Target.SHIELD, "shield that swept past the drop's angle this frame still blocks")
	entity.free()
	for late_frames in [1, 4, 8, 12]:
		entity = make_entity(Rules.Kind.RAIN, 0.0, spawn)
		hit = {}
		var frames := 0
		for i in 120:
			frames += 1
			var late := frames > 20 + late_frames
			hit = entity.step(DT, 0.0 if late else PI)
			if not hit.is_empty():
				break
		if late_frames < 12:
			check(hit.get("target") == Rules.Target.SHIELD, "shield arriving %d frames late still sweeps the drop (dist %.1f)" % [late_frames, entity.dist])
			check(entity.dist >= Rules.FIRE_RADIUS + entity.radius - 0.5, "late block resolves before the fire")
		else:
			check(hit.get("target") == Rules.Target.FIRE, "shield arriving far too late misses")
		entity.free()
	entity = make_entity(Rules.Kind.STORM, 0.0, spawn)
	hit = {}
	frames = 0
	for i in 120:
		frames += 1
		hit = entity.step(DT, 0.0 if frames > 20 + 6 else PI)
		if not hit.is_empty():
			break
	check(hit.get("target") == Rules.Target.SHIELD, "storm caught by a shield arriving 6 frames after its launch crosses")
	entity.free()
	entity = make_entity(Rules.Kind.STORM, 0.0, 240.0)
	var start_dist := entity.dist
	entity.step(DT, PI)
	check(is_equal_approx(start_dist - entity.dist, Rules.STORM_CRAWL_SPEED * DT), "storm crawls during telegraph")
	for i in 36:
		entity.step(DT, PI)
	var before := entity.dist
	entity.step(DT, PI)
	check(before - entity.dist > Rules.STORM_LAUNCH_SPEED * DT * 0.9, "storm launches fast after telegraph")
	check(entity.launched, "storm flagged as launched")
	entity.free()
	entity = make_entity(Rules.Kind.MOTH, 0.0, 120.0)
	var min_dist := 120.0
	for i in 60:
		entity.step(DT, PI)
		min_dist = minf(min_dist, entity.dist)
	check(entity.dist < 120.0 - 100.0, "moth closes in steadily")
	check(absf(entity.travel_angle() - 0.0) <= 0.2, "moth wobble stays within band")
	entity.free()


func test_campfire_look() -> void:
	var main := make_main()
	check(main.campfire.fire.anim == "blaze", "full fuel shows the blaze animation")
	main.campfire.set_fuel(0.5)
	check(main.campfire.fire.anim == "steady", "half fuel shows the steady flame")
	main.campfire.set_fuel(0.1)
	check(main.campfire.fire.anim == "low", "low fuel shows the low flame")
	main.campfire.hit_flash(Color.WHITE)
	check(main.campfire.fire.anim == "hurt", "a hit plays the hurt animation")
	main.campfire.set_fuel(0.5)
	check(main.campfire.fire.anim == "hurt", "fuel changes do not interrupt the hurt animation")
	main.campfire.extinguish_now()
	check(main.campfire.extinguished and main.campfire.fire.anim == "extinguish", "extinguishing plays the extinguish animation")
	check(main.campfire.logs.anim == "charredBack" and main.campfire.front.anim == "charredFront", "campfire shows charred logs")
	main.campfire.reset()
	check(not main.campfire.extinguished and main.campfire.fire.anim == "blaze" and main.campfire.logs.anim == "back", "reset relights the campfire")
	main.hud.update_run(10, 2, 0.0, true, 1.0)
	check(not main.hud.badge.visible, "no streak badge below a streak of 5")
	main.hud.update_run(10, 6, 0.0, true, 1.0)
	check(main.hud.badge.visible and main.hud.badge.texture == Art.badge(2), "streak badge shows x2")
	main.hud.update_run(10, 21, 0.0, true, 0.6)
	check(main.hud.badge.texture == Art.badge(5) and is_equal_approx(main.hud.fuel_fill.size.x, main.hud.FUEL_WIDTH * 0.6), "badge climbs to x5 and the fuel bar follows fuel")
	main.hud.update_run(10, 21, 0.0, true, 0.2)
	check(main.hud.fuel_fill.texture == main.hud.fill_low, "fuel below a quarter switches to the low fill")
	main.free()


func test_how_to_play() -> void:
	var main: Main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	main.set_process(false)
	check(not main.how_to.visible, "how-to hidden at boot")
	main.show_how_to()
	check(main.how_to.visible and main.menu.visible, "how-to opens over the menu")
	main.how_to.close()
	check(not main.how_to.visible and main.menu.visible, "how-to closes back to the menu")
	main.start_game()
	main.show_how_to()
	check(not main.how_to.visible, "how-to ignored during play")
	main.pause_game()
	main.show_how_to()
	check(main.how_to.visible and not main.pause_menu.visible and main.get_tree().paused, "how-to opens over pause and keeps the game paused")
	main.how_to.close()
	check(not main.how_to.visible and main.pause_menu.visible, "closing how-to returns to the pause menu")
	main.resume_game()
	check(main.state == Rules.GameState.PLAYING and not main.get_tree().paused, "resume works after the how-to detour")
	main.free()


func make_main() -> Main:
	var main: Main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	main.set_process(false)
	main.rng.seed = 20241227
	main.start_game()
	return main


func test_pause_and_menu() -> void:
	var main: Main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	main.set_process(false)
	check(main.state == Rules.GameState.MENU, "boots into main menu")
	check(main.menu.visible and not main.game_over_ui.visible, "menu visible, game over hidden")
	main.pause_game()
	check(main.state == Rules.GameState.MENU, "pause ignored in menu")
	main.start_game()
	main.touches = {0: 1}
	main.step(DT)
	var view: Vector2 = main.view_size()
	check(main.hud.hint_left.position.y > view.y - 90.0 and main.hud.hint_right.position.y > view.y - 90.0, "hint arrows sit at the bottom corners")
	check(main.hud.hint_left.get_global_rect().end.x < view.x * 0.5 and main.hud.hint_right.position.x > view.x * 0.5, "hint arrows sit on their own halves")
	check(main.hud.hint_left.visible and main.hud.hint_right.visible, "hint arrows shown until both halves are used")
	main.pause_game()
	check(main.state == Rules.GameState.PAUSED, "pause enters paused state")
	check(main.get_tree().paused, "pause freezes the scene tree")
	check(main.pause_menu.visible, "pause overlay shown")
	var rotation_now: float = main.shield.rotation
	main.touches = {}
	main.step(DT)
	check(is_equal_approx(main.shield.rotation, rotation_now), "shield holds still while paused")
	main.resume_game()
	check(main.state == Rules.GameState.PLAYING and not main.get_tree().paused, "resume restores play")
	check(not main.pause_menu.visible, "pause overlay hidden on resume")
	main.go_to_menu()
	check(main.state == Rules.GameState.MENU and main.menu.visible, "menu button returns to menu")
	check(not main.hud.pause_button.visible, "hud hidden in menu")
	check(main.shield.visible and main.campfire.visible, "campfire and shield visible in menu")
	main.free()


func test_save_data() -> void:
	var save: Node = get_tree().root.get_node("SaveData")
	var previous_best: int = save.best_score
	var previous_muted: bool = save.muted
	check(save.submit_score(previous_best + 5), "beating best score is reported")
	check(save.best_score == previous_best + 5, "best score stored")
	check(not save.submit_score(0), "lower score does not replace best")
	var reloaded: Node = load("res://scripts/save_data.gd").new()
	reloaded.path = save.path
	reloaded.load_data()
	check(reloaded.best_score == previous_best + 5, "best score persisted to disk")
	save.set_muted(not previous_muted)
	var reloaded_muted: Node = load("res://scripts/save_data.gd").new()
	reloaded_muted.path = save.path
	reloaded_muted.load_data()
	check(reloaded_muted.muted == not previous_muted, "mute state persisted to disk")
	save.set_muted(previous_muted)
	save.best_score = previous_best
	save.save_data()
	reloaded.free()
	reloaded_muted.free()


func finish_dying(main: Main) -> void:
	for i in 90:
		main._process(DT)


func test_run_and_retry() -> void:
	var main := make_main()
	check(main.state == Rules.GameState.PLAYING, "game starts in playing state")
	check(main.fuel == 100.0 and main.score == 0 and main.streak == 0, "run starts with full fuel and zero score")
	check(is_equal_approx(main.hud.fuel_fill.size.x, main.hud.FUEL_WIDTH), "fuel bar starts full")
	var frames := 0
	while main.state == Rules.GameState.PLAYING and not main.dying and frames < 60 * 120:
		main.step(DT)
		frames += 1
	check(main.state == Rules.GameState.PLAYING and main.dying, "idle shield eventually runs out of fuel")
	check(main.fuel == 0.0, "fuel clamps to zero on death")
	check(main.hud.fuel_fill.size.x == 0.0, "fuel bar empties on death")
	check(main.projectiles.get_child_count() == 0, "projectiles cleared on death")
	check(not main.shield.visible, "shield hidden on death")
	finish_dying(main)
	check(main.state == Rules.GameState.GAME_OVER, "state reaches game over")
	check(main.game_over_ui.visible, "game over panel shown")
	var survival := frames * DT
	var final_score := main.score
	main.start_game()
	check(main.state == Rules.GameState.PLAYING, "retry returns to playing")
	check(main.fuel == 100.0 and main.score == 0 and main.elapsed == 0.0, "retry resets run values")
	check(not main.game_over_ui.visible, "game over panel hidden on retry")
	check(main.campfire.visible and not main.campfire.extinguished, "campfire relit on retry")
	check(main.shield.visible, "shield back on retry")
	print("idle run survived %.1fs with score %d" % [survival, final_score])
	main.free()


func test_bot_run() -> void:
	var main := make_main()
	var frames := 0
	var max_streak := 0
	var blocked := 0
	while main.state == Rules.GameState.PLAYING and not main.dying and frames < 60 * 240:
		Bot.drive(main)
		var before := main.score
		main.step(DT)
		if main.score > before:
			blocked += 1
		max_streak = maxf(max_streak, main.streak)
		frames += 1
	var survived := frames * DT
	finish_dying(main)
	check(main.state == Rules.GameState.GAME_OVER, "bot run reaches game over")
	check(survived > 25.0, "bot survives longer than a passive run")
	check(max_streak >= 5, "bot builds a streak")
	print("bot run: %.1fs survived, score %d, best streak %d" % [survived, main.score, max_streak])
	main.free()


func test_steering() -> void:
	var main := make_main()
	var start := main.shield.rotation
	main.touches = {0: 0}
	main.step(DT)
	check(wrapf(main.shield.rotation - start, -PI, PI) < 0.0, "left zone rotates counter-clockwise")
	main.touches = {0: 1}
	main.shield.rotation = 0.0
	main.step(DT)
	check(main.shield.rotation > 0.0, "right zone rotates clockwise")
	main.touches = {0: 0, 1: 1}
	var both := main.shield.rotation
	main.step(DT)
	check(is_equal_approx(main.shield.rotation, both), "both zones held stops the shield")
	main.touches = {}
	main.step(DT)
	check(is_equal_approx(main.shield.rotation, both), "no touch stops the shield instantly")
	var half_turn := PI / (Rules.SHIELD_SPEED)
	check(half_turn > 0.35 and half_turn < 0.40, "180 degree turn takes 0.35 to 0.40 seconds")
	var t := 0.0
	main.shield.rotation = 0.0
	main.touches = {0: 1}
	while t < 1.0 and main.shield.rotation < PI:
		main.step(DT)
		t += DT
	check(absf(t - PI / Rules.SHIELD_SPEED) < 0.02, "measured half turn matches tuning target")
	main.free()
