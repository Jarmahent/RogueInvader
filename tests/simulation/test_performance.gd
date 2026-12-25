extends "res://tests/support/arena_test.gd"
## Check live object bounds, independent of the developer machine's frame rate.


func test_sustained_shotgun_fire_releases_all_expired_pellets() -> void:
	var baseline: int = game.world.get_child_count()
	items.collect(ItemCatalog.PENETRATION)
	ship.activate_temporary_weapon("shotgun")
	Input.action_press("fire")
	var peak := 0
	for sample in 60:
		await ticks(10)
		peak = maxi(peak, game.world.get_child_count() - baseline)
	Input.action_release("fire")
	# 2.5 second lifetime at 0.14 seconds per six-pellet volley, plus one tick of slack.
	var limit := (ceili(2.5 / 0.14) + 1) * 6
	assert_true(peak >= 6 and peak <= limit, "Unexpected peak of %d projectiles" % peak)
	await ticks(160)
	assert_eq(game.world.get_child_count(), baseline, "Expired projectiles accumulated")


func test_offscreen_wave_frees_bodies_and_group_memberships() -> void:
	var baseline: int = game.world.get_child_count()
	for index in 30:
		var point := Vector2(5000 + index * 200, 0)
		target(point)
		game._create_asteroid(1, point + Vector2(0, 200))
		game.spawn_satellite()
		game.world.get_child(-1).position = point + Vector2(0, 400)
	await ticks(290)
	assert_eq(game.world.get_child_count(), baseline + 90)
	await ticks(20)
	assert_eq(game.world.get_child_count(), baseline)
	for group in ["enemies", "halons", "asteroids", "satellites"]:
		assert_eq(get_tree().get_nodes_in_group(group).size(), 0, group)


func test_ordinary_pellets_have_no_particle_or_sweep_children() -> void:
	ship.activate_temporary_weapon("shotgun")
	ship.shoot()
	await ticks(2)
	for index in 6:
		var pellet = game.world.get_child(-1 - index)
		assert_eq(pellet.get_child_count(), 1)
		assert_true(pellet.get_child(0) is CollisionShape2D)
