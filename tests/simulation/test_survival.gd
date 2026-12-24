extends "res://tests/support/arena_test.gd"


func configure_spawns() -> void:
	# Keep the actual scene defaults for a full run.
	pass


func test_first_minute_with_live_spawning_fire_and_upgrades() -> void:
	ship.set_debug_god_mode(true)
	Input.action_press("fire")
	var seen := {}
	var started := Time.get_ticks_msec()
	for sample in 390:
		await ticks(10)
		if game.market.visible:
			game.market.upgrade_choices.get_child(0).pressed.emit()
		for group in ["asteroids", "halons", "crees", "satellites", "health_pickups"]:
			if first(group) != null:
				seen[group] = true
		if game.run_finished:
			break
	print("      Simulated %.1f s in %d ms" % [game.elapsed_time, Time.get_ticks_msec() - started])
	assert_true(not game.run_finished and game.elapsed_time >= 60, "Run ended or stalled")
	assert_true(game.get_difficulty().cap >= 40, "Difficulty never advanced")
	assert_eq(seen.size(), 5, "Observed groups %s" % str(seen.keys()))
	assert_true(game.total_damage_dealt > 0, "No combat recorded")


func test_pause_freezes_run_clock_and_independent_pickup_timers() -> void:
	ship.set_debug_god_mode(true)
	var arrivals := []
	game.world.child_entered_tree.connect(func(body: Node) -> void:
		if body is FloatingPickup:
			arrivals.append(body.scene_file_path)
	)
	get_tree().paused = true
	var elapsed: float = game.elapsed_time
	await ticks(800)
	assert_eq(game.elapsed_time, elapsed)
	assert_eq(arrivals.size(), 0)
	assert_eq(first("asteroids"), null)
	get_tree().paused = false
	await ticks(770)
	assert_eq(arrivals, [game.SATELLITE_SCENE.resource_path], "Pickup clocks after resume")
