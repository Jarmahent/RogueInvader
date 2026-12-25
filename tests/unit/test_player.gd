extends "res://tests/support/ship_test.gd"


func test_new_ship_starts_full() -> void:
	assert_eq([ship.health, ship.max_health], [10, 10])
	assert_eq([ship.stamina, ship.max_stamina], [100.0, 100.0])


func test_protection_blocks_repeat_damage_for_three_quarters_of_a_second() -> void:
	ship.take_damage(3)
	await ticks(43)
	ship.take_damage(2)
	assert_eq(ship.health, 7)
	await ticks(5)
	ship.take_damage(2)
	assert_eq(ship.health, 5)


func test_healing_rejects_invalid_amounts_and_caps_at_max() -> void:
	ship.take_damage(3)
	assert_eq(ship.heal(-1), false)
	assert_eq(ship.heal(0), false)
	assert_eq(ship.heal(25), true)
	assert_eq(ship.health, 10)
	assert_eq(ship.heal(1), false)


func test_lethal_hit_cannot_be_reversed_by_healing() -> void:
	ship.take_damage(99)
	assert_eq(ship.health, 0)
	assert_eq(ship.heal(25), false)
	await ticks(3)
	assert_true(not is_instance_valid(ship), "Dead ship stayed in the scene")


func test_health_upgrade_preserves_missing_health() -> void:
	ship.take_damage(4)
	ship.upgrade_health(10)
	assert_eq([ship.health, ship.max_health], [16, 20])


func test_god_mode_preserves_upgrades_and_preexisting_damage() -> void:
	ship.take_damage(2)
	ship.set_debug_god_mode(true)
	ship.take_damage(100)
	assert_eq(ship.health, 999999)
	ship.upgrade_health(10)
	ship.set_debug_god_mode(false)
	assert_eq([ship.health, ship.max_health], [18, 20])


func test_dash_spends_once_then_restores_drift() -> void:
	Input.action_press("dash")
	await ticks(3)
	assert_eq(ship.stamina, 75.0)
	assert_true(ship.velocity.length() > ship.max_speed, "Missing dash boost")
	await ticks(12)
	assert_eq(ship.velocity, Vector2.ZERO)
	assert_true(ship.stamina > 75.0, "Stamina did not regenerate")


func _measure_dash() -> float:
	var start: Vector2 = ship.position
	Input.action_press("dash")
	await ticks(2)
	Input.action_release("dash")
	await ticks(12)
	return start.distance_to(ship.position)


func test_booster_caps_distance_but_keeps_stacking() -> void:
	var base := await _measure_dash()
	items.collect(ItemCatalog.BOOSTER)
	assert_almost_eq(await _measure_dash(), base + 2.0, 0.01)
	for stack in 24:
		items.collect(ItemCatalog.BOOSTER)
	assert_almost_eq(await _measure_dash(), base + 50.0, 0.01)
	items.collect(ItemCatalog.BOOSTER)
	assert_eq(items.count(ItemCatalog.BOOSTER), 26)
	assert_eq(items.effect_text(ItemCatalog.BOOSTER), "+50 dash distance")
	assert_almost_eq(await _measure_dash(), base + 50.0, 0.01)


func test_dash_requires_stamina() -> void:
	ship.stamina = 10.0
	Input.action_press("dash")
	await ticks(3)
	assert_eq(ship.dash_time_left, 0.0)
	assert_eq(ship.velocity, Vector2.ZERO)


func test_infinite_stamina_preserves_upgrades() -> void:
	ship.set_debug_infinite_stamina(true)
	Input.action_press("dash")
	await ticks(3)
	assert_eq(ship.stamina, 999999.0)
	ship.upgrade_stamina(10)
	ship.set_debug_infinite_stamina(false)
	assert_eq([ship.stamina, ship.max_stamina], [110.0, 110.0])


func test_stamina_regenerates_at_twenty_per_second_and_stops_at_max() -> void:
	ship.stamina = 70.0
	await ticks(61)
	assert_almost_eq(ship.stamina, 90.0, 0.4)
	await ticks(60)
	assert_eq(ship.stamina, 100.0)


func test_thrust_respects_speed_limit() -> void:
	await ticks(2)
	ship.velocity = Vector2.UP.rotated(ship.rotation) * 900.0
	Input.action_press("thrust")
	await ticks(1)
	assert_almost_eq(ship.velocity.length(), 450.0, 0.0001)


func test_temporary_weapon_replaces_previous_and_expires() -> void:
	ship.activate_temporary_weapon("explosive")
	assert_eq(ship.weapon_time_left, 30.0)
	ship.activate_temporary_weapon("shotgun", 0.2)
	assert_eq(ship.temporary_weapon, "shotgun")
	await ticks(15)
	assert_eq(ship.temporary_weapon, "normal")
	assert_eq(ship.weapon_time_left, 0.0)


func test_damage_reduction_and_healing_use_independent_stats() -> void:
	items.modifiers.set_source(&"incoming_damage", &"armor", 0, -0.5)
	ship.take_damage(8)
	assert_eq(ship.health, 6)
	items.modifiers.set_source(&"healing", &"repair", 0, 0.5)
	assert_true(ship.heal(2))
	assert_eq(ship.health, 9)
