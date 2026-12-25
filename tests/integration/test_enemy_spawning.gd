extends "res://tests/support/arena_test.gd"


func test_asteroid_spawns_are_safe_and_drift_both_toward_and_away() -> void:
	var outward := 0
	for sample in 80:
		game.spawn_asteroid()
		var rock = first("asteroids")
		var radius: float = rock.get_node("CollisionShape2D").shape.radius
		var offset: Vector2 = rock.position - ship.position
		assert_true(offset.length() >= 180 + radius, "Rock too close to ship")
		assert_true(game.get_camera_world_rect().grow(-radius - 20).has_point(rock.position),
				"Rock outside visible area")
		if rock.linear_velocity.dot(offset) > 0:
			outward += 1
		rock.free()
	assert_true(outward > 15 and outward < 65, "Biased drift, %d of 80 outward" % outward)


func test_late_game_asteroid_speed_range_stays_constant() -> void:
	for seconds in [0, 120, 1200]:
		game.elapsed_time = seconds
		for sample in 20:
			game.spawn_asteroid()
			var rock = first("asteroids")
			assert_eq([rock.min_drift_speed, rock.max_drift_speed], [40.0, 300.0])
			var speed: float = rock.linear_velocity.length()
			assert_true(speed >= 40 and speed <= 300, "Spawn velocity scaled over time")
			rock.free()


func test_halon_spawns_at_safe_distance_and_pursues() -> void:
	game.spawn_halon()
	var halon = first("halons")
	var initial: float = halon.position.distance_to(ship.position)
	assert_true(initial >= 200.0, "Halon spawned too close")
	await ticks(15)
	assert_true(halon.position.distance_to(ship.position) < initial, "Halon did not approach")


func test_halon_tracks_ship_with_jaws_only_even_at_attack_range() -> void:
	var halon = target(Vector2(200, 0))
	for step in 16:
		var direction := Vector2.RIGHT.rotated(step * TAU / 16.0)
		halon.position = ship.position - direction * 200.0
		await ticks(2)
		var facing := Vector2.DOWN.rotated(halon.sprite.global_rotation)
		assert_almost_eq(facing.dot(direction), 1.0, 0.0001)
		assert_eq(halon.rotation, 0.0)
	halon.position = ship.position + Vector2(33, 0)
	await ticks(4)
	assert_true(halon.attack_area.overlaps_body(ship))
	assert_eq(halon.velocity, Vector2.ZERO)
	assert_almost_eq(halon.sprite.global_rotation, PI / 2.0, 0.0001)


func test_halon_contact_attacks_once_per_second() -> void:
	target(Vector2(33, 0))
	await ticks(5)
	assert_eq(ship.health, 8)
	await ticks(48)
	assert_eq(ship.health, 8)
	await ticks(15)
	assert_eq(ship.health, 6)


func test_cree_approaches_from_beyond_outer_circle_then_retreats_inside_inner() -> void:
	game.spawn_cree()
	var cree = first("crees")
	assert_almost_eq(cree.position.distance_to(ship.position), ship.cree_outer_range + 60.0, 0.0001)
	await ticks(5)
	assert_true(cree.velocity.dot(cree.position) < 0, "Cree did not approach")
	cree.position = Vector2(100, 0)
	await ticks(5)
	assert_true(cree.velocity.x > 0, "Cree did not retreat")
	assert_eq(first("cree_projectiles"), null)


func test_cree_aims_before_firing_and_enters_cooldown() -> void:
	items.collect(ItemCatalog.PENETRATION)
	game.spawn_cree()
	var cree = first("crees")
	cree.position = Vector2(300, 0)
	cree.rotation = PI / 2.0
	await ticks(5)
	assert_eq(first("cree_projectiles"), null)
	cree.rotation = -PI / 2.0
	await ticks(3)
	var bullet = first("cree_projectiles")
	assert_eq([bullet.damage, bullet.lifetime, bullet.pierces_left], [1, 2.5, 0])
	await ticks(122)
	assert_true(cree.cooldown_left > 2.8 and cree.cooldown_left <= 3, "Expected burst cooldown")
	assert_eq(cree.burst_time_left, 0.0)


func test_cree_lead_accounts_for_muzzle_and_equal_speed_targets() -> void:
	game.spawn_cree()
	var cree = first("crees")
	# In one second the bullet covers 500 plus the muzzle's 24-unit head start.
	var offset := Vector2(424, 0)
	var aim: Vector2 = cree._intercept_offset(Vector2(419.2, 0), Vector2(0, 314.4))
	assert_almost_eq(aim.length(), 524.0, 0.001)
	var closing: Vector2 = cree._intercept_offset(offset, Vector2(-500, 0))
	assert_almost_eq(closing.x, 224.0, 0.001)
	for motion in [Vector2.ZERO, Vector2(500, 0), Vector2(450, 0), Vector2(0, 1000)]:
		assert_eq(cree._intercept_offset(offset, motion), offset)


func test_cree_hits_a_strafing_player_with_one_shot() -> void:
	game.spawn_cree()
	var cree = first("crees")
	cree.position = Vector2(-350, 0)
	cree.rotation = PI / 2.0
	cree.fire_interval = 3.0
	ship.velocity = Vector2(0, 200)
	await ticks(12)
	var bullet = first("cree_projectiles")
	assert_not_null(bullet)
	if bullet == null:
		return
	assert_true(bullet.velocity.y > 200.0, "Shot should lead the moving ship")
	assert_almost_eq(bullet.velocity.length(), cree.bullet_speed, 0.001)
	await ticks(55)
	assert_eq(ship.health, 9)


func test_enemies_despawn_after_five_continuous_offscreen_seconds_without_rewards() -> void:
	game.spawn_asteroid()
	game.spawn_halon()
	game.spawn_cree()
	for group in ["asteroids", "halons", "crees"]:
		var body = first(group)
		body.position = Vector2(5000, 0)
		body._physics_process(4.9)
		body.position = Vector2(200, 0)
		body._physics_process(0.2)
		body.position = Vector2(5000, 0)
		body._physics_process(4.9)
		assert_true(not body.is_queued_for_deletion(), group + " despawned early")
		body._physics_process(0.11)
		assert_true(body.is_queued_for_deletion(), group + " failed to despawn")
	await ticks(2)
	assert_eq([game.total_enemies_killed, game.total_xp_received], [0, 0])
