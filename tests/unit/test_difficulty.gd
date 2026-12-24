extends "res://tests/support/test_case.gd"

var game


func before_each() -> void:
	super.before_each()
	# Leave the arena outside the tree so its spawn loops never start.
	game = load("res://levels/arena/game.tscn").instantiate()


func after_each() -> void:
	super.after_each()
	game.free()


func test_first_minute_uses_base_difficulty() -> void:
	for seconds in [0.0, 30.0, 59.99]:
		game.elapsed_time = seconds
		assert_eq(game.get_difficulty(), {"rate": 1.0, "cap": 30})


func test_difficulty_advances_on_thirty_second_boundaries() -> void:
	for seconds in [60.0, 89.99, 90.0]:
		game.elapsed_time = seconds
		var difficulty: Dictionary = game.get_difficulty()
		assert_eq(difficulty.cap, 40 if seconds < 90 else 50)
		assert_almost_eq(difficulty.rate, 1.38 if seconds < 90 else 1.76, 0.0001)


func test_difficulty_continues_past_initial_stages() -> void:
	game.elapsed_time = 1200.0
	assert_eq(game.get_difficulty().cap, 420)
	assert_almost_eq(game.get_difficulty().rate, 15.82, 0.0001)


func test_pickups_have_separate_base_intervals() -> void:
	assert_eq(game.satellite_interval, 10.0)
	assert_eq(game.health_pickup_interval, 30.0)
