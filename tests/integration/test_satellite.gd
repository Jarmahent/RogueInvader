extends "res://tests/support/arena_test.gd"


func satellite():
	game.spawn_satellite()
	var pickup = first("satellites")
	pickup.velocity = Vector2.ZERO
	pickup.item_id = ItemCatalog.PLASMA
	return pickup


func heart(rare: bool):
	var pickup = game.HEALTH_PICKUP_SCENE.instantiate()
	pickup.ship = ship
	pickup.rare_chance = 1.0 if rare else 0.0
	pickup.position = ship.position
	game.world.add_child(pickup)
	return pickup


func test_panel_contact_grants_exactly_one_item_without_interrupting_play() -> void:
	ship.activate_temporary_weapon("shotgun")
	var pickup = satellite()
	pickup.position = ship.position + Vector2(39, 0)
	await ticks(5)
	assert_true(not is_instance_valid(pickup), "Satellite was not consumed")
	assert_eq(items.count(ItemCatalog.PLASMA), 1)
	assert_eq([game.xp, game.total_enemies_killed, ship.health], [0, 0, 10])
	assert_eq(ship.temporary_weapon, "shotgun")
	assert_eq(get_tree().paused, false)
	assert_true(game.get_node("HUD/Pickup").visible, "Missing pickup notification")


func test_projectile_cannot_collect_or_destroy_satellite() -> void:
	var pickup = satellite()
	var bullet = shot()
	bullet.position = pickup.position
	await ticks(5)
	assert_true(is_instance_valid(pickup) and is_instance_valid(bullet), "Bullet hit pickup")
	assert_eq(items.collected_ids().size(), 0)


func test_pickups_keep_safe_spawns_and_constant_speed_in_late_game() -> void:
	for seconds in [0, 1200]:
		game.elapsed_time = seconds
		for sample in 25:
			game.spawn_health_pickup()
			game.spawn_satellite()
			for pickup in [first("satellites"), first("health_pickups")]:
				assert_almost_eq(pickup.velocity.length(), 150.0, 0.0001)
				assert_true(game.get_camera_world_rect().grow(-39).has_point(pickup.position),
						"Pickup outside spawn area")
				assert_true(pickup.position.distance_to(ship.position) >= 199, "Unsafe spawn")
				pickup.free()


func test_full_health_leaves_heart_available() -> void:
	var pickup = heart(false)
	await ticks(4)
	assert_true(is_instance_valid(pickup), "Full health consumed heart")
	assert_eq(pickup.get_node("Sprite2D").texture, pickup.COMMON_ICON)


func test_common_heart_restores_ten_and_updates_hud_once() -> void:
	ship.upgrade_health(50)
	ship.take_damage(45)
	var pickup = heart(false)
	pickup.position = ship.position + Vector2(35, 0)
	await ticks(5)
	assert_true(not is_instance_valid(pickup), "Heart stayed after healing")
	assert_eq(ship.health, 25)
	assert_eq(game.get_node("HUD/InfoPanel/HealthBar").value, 25.0)
	assert_eq(items.collected_ids().size(), 0)
	assert_eq(game.total_xp_received, 0)


func test_rare_heart_restores_twenty_five_and_caps_at_max() -> void:
	ship.upgrade_health(50)
	ship.take_damage(45)
	var pickup = heart(true)
	assert_eq(pickup.get_node("Sprite2D").texture, pickup.RARE_ICON)
	await ticks(4)
	assert_eq(ship.health, 40)
	heart(true)
	await ticks(4)
	assert_eq(ship.health, 60)


func test_death_prevents_new_pickups_and_collection() -> void:
	var pickup = satellite()
	ship.take_damage(999)
	pickup._on_body_entered(ship)
	game.spawn_satellite()
	game.spawn_health_pickup()
	assert_eq(items.count(ItemCatalog.PLASMA), 0)
	assert_eq(get_tree().get_nodes_in_group("satellites").size(), 1)
	assert_eq(first("health_pickups"), null)
	assert_eq(game.run_finished, true)


func test_pickups_despawn_only_after_five_continuous_seconds_outside() -> void:
	game.spawn_health_pickup()
	for pickup in [satellite(), first("health_pickups")]:
		pickup.velocity = Vector2.ZERO
		pickup.position = Vector2(5000, 0)
		pickup._physics_process(4.9)
		pickup.position = Vector2(200, 0)
		pickup._physics_process(0.2)
		pickup.position = Vector2(5000, 0)
		pickup._physics_process(4.9)
		assert_true(not pickup.is_queued_for_deletion(), "Offscreen clock failed to reset")
		pickup._physics_process(0.11)
		assert_true(pickup.is_queued_for_deletion(), "Offscreen pickup survived")
