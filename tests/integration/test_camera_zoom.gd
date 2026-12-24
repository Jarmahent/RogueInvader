extends "res://tests/support/arena_test.gd"


func scroll(button: MouseButton, count: int) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	for step in count:
		game.get_viewport().push_input(event)
	await ticks(20)


func test_wheel_limits_and_pause() -> void:
	var initial: Rect2 = game.get_camera_world_rect()
	await scroll(MOUSE_BUTTON_WHEEL_DOWN, 1)
	assert_almost_eq(ship.camera.zoom.x, 0.95, 0.001)
	await scroll(MOUSE_BUTTON_WHEEL_DOWN, 12)
	assert_almost_eq(ship.camera.zoom.x, 0.7, 0.001)
	assert_almost_eq(game.get_camera_world_rect().size.x, initial.size.x / 0.7, 0.1)
	get_tree().paused = true
	await scroll(MOUSE_BUTTON_WHEEL_UP, 1)
	get_tree().paused = false
	await ticks(10)
	assert_almost_eq(ship.camera.zoom.x, 0.7, 0.001)
	await scroll(MOUSE_BUTTON_WHEEL_UP, 12)
	assert_eq(ship.camera.zoom, Vector2.ONE)


func test_revealing_entities_resets_despawn_time() -> void:
	var initial: Rect2 = game.get_camera_world_rect()
	var edge := initial.get_center() + Vector2.RIGHT * initial.size.x * 0.6
	var enemy = target(edge)
	game.spawn_health_pickup()
	var pickup = first("health_pickups")
	pickup.position = edge
	pickup.velocity = Vector2.ZERO
	await ticks(240)
	await scroll(MOUSE_BUTTON_WHEEL_DOWN, 8)
	await ticks(90)
	assert_true(is_instance_valid(enemy))
	assert_true(is_instance_valid(pickup))
	await scroll(MOUSE_BUTTON_WHEEL_UP, 8)
	await ticks(240)
	assert_true(is_instance_valid(enemy))
	assert_true(is_instance_valid(pickup))
	await ticks(70)
	assert_false(is_instance_valid(enemy))
	assert_false(is_instance_valid(pickup))
