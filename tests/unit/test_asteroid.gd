extends "res://tests/support/test_case.gd"


func rock(category: int = 3, inherited: int = 0):
	var body = load("res://entities/asteroid/asteroid.tscn").instantiate()
	body.size_category = category
	body.inherited_max_health = inherited
	add_child_autofree(body)
	return body


func test_size_controls_health_and_collision_radius() -> void:
	for category in 4:
		var body = rock(category)
		var expected := (category + 1) * 15
		assert_eq(body.enemy.max_health, expected)
		assert_eq(body.get_node("CollisionShape2D").shape.radius, float(expected))


func test_fragment_health_overrides_size_default() -> void:
	assert_eq(rock(1, 23).enemy.health, 23)


func test_slow_contact_deals_minimum_damage() -> void:
	var body = rock()
	assert_eq(body.get_impact_damage(body.linear_velocity), 5)


func test_impact_uses_relative_velocity() -> void:
	var body = rock()
	body.linear_velocity = Vector2(100, 0)
	assert_eq(body.get_impact_damage(Vector2(-150, 0)), 25)


func test_drift_spans_every_quadrant() -> void:
	var quadrants := {}
	for sample in 100:
		var velocity := Drift.velocity(40.0, 300.0)
		quadrants[velocity.sign()] = true
		assert_true(velocity.length() >= 40 and velocity.length() <= 300, "Bad drift speed")
	assert_eq(quadrants.size(), 4)
