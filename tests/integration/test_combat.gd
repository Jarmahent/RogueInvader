extends "res://tests/support/arena_test.gd"


func test_piercing_hits_three_distinct_bodies_in_flight() -> void:
	items.collect(ItemCatalog.PENETRATION)
	items.collect(ItemCatalog.PENETRATION)
	var a = target(Vector2(-350, 0))
	var b = target(Vector2(-220, 0))
	var c = target(Vector2(-90, 0))
	var bullet = shot()
	bullet.position = Vector2(-420, 0)
	bullet.velocity = Vector2(650, 0)
	await ticks(40)
	assert_eq([a.enemy.health, b.enemy.health, c.enemy.health], [190, 190, 190])
	assert_true(not is_instance_valid(bullet), "Round remained after its final hit")


func test_repeated_overlap_neither_spends_a_pierce_nor_resets_lifetime() -> void:
	items.collect(ItemCatalog.PENETRATION)
	var body = target(Vector2(200, 0))
	var bullet = shot()
	bullet._physics_process(2.49)
	bullet._on_body_entered(body)
	bullet._on_body_entered(body)
	assert_eq(body.enemy.health, 190)
	assert_true(not bullet.is_queued_for_deletion(), "Repeat hit consumed the round")
	bullet._physics_process(0.02)
	assert_true(bullet.is_queued_for_deletion(), "Pierce extended lifetime")


func test_poison_stops_after_five_seconds_and_restores_bar() -> void:
	var body = target(Vector2(200, 0))
	shot()._on_body_entered(body)
	body.enemy.apply_poison(5.0, 2.0)
	var enemy = body.enemy
	enemy._physics_process(4.5)
	assert_eq(enemy.health, 181)
	enemy._physics_process(3.0)
	assert_eq(enemy.health, 180)
	assert_eq(enemy.health_bar.get_theme_stylebox("fill"), enemy.original_health_fill)


func test_critical_poison_doubles_direct_hit_and_tick() -> void:
	items.critical_chance = 1.0
	var body = target(Vector2(200, 0))
	shot()._on_body_entered(body)
	body.enemy.apply_poison(5.0, 2.0)
	assert_eq(body.enemy.health, 180)
	body.enemy._physics_process(0.5)
	assert_eq(body.enemy.health, 178)


func test_critical_explosion_deals_full_hit_and_sixty_percent_splash() -> void:
	items.critical_chance = 1.0
	var direct = target(Vector2(200, 0))
	var edge = target(Vector2(315, 0))
	var outside = target(Vector2(316, 0))
	var bomb = shot("explosive")
	bomb.position = direct.position
	bomb._on_body_entered(direct)
	assert_eq([direct.enemy.health, edge.enemy.health, outside.enemy.health], [180, 188, 200])


func test_reaction_uses_cree_inner_circle_including_partial_hitboxes() -> void:
	items.collect(ItemCatalog.REACTION)
	var edge = target(Vector2(ship.cree_inner_range + 19, 0))
	var outside = target(Vector2(-ship.cree_inner_range - 21, 0))
	ship.take_damage(1)
	assert_eq([edge.enemy.health, outside.enemy.health], [190, 200])


func test_reaction_recharges_after_fifteen_unpaused_seconds() -> void:
	var enemy = target(Vector2(220, 0)).enemy
	items.collect(ItemCatalog.REACTION)
	ship.take_damage(1)
	assert_eq(enemy.health, 190)
	await ticks(120)
	items.collect(ItemCatalog.REACTION)
	ship.take_damage(1)
	assert_eq(ship.health, 8)
	assert_eq(enemy.health, 190)
	get_tree().paused = true
	await ticks(120)
	get_tree().paused = false
	await ticks(779)
	assert_true(items._reaction_cooldown.time_left > 0.0, "Recharged early during pause")
	await ticks(2)
	assert_eq(enemy.health, 190, "Recharge alone triggered damage")
	ship.take_damage(1)
	assert_eq(enemy.health, 179, "Extra stack should add one damage")


func test_protected_hit_does_not_trigger_reaction() -> void:
	var enemy = target(Vector2(220, 0)).enemy
	ship.take_damage(1)
	items.collect(ItemCatalog.REACTION)
	ship.take_damage(1)
	assert_eq(enemy.health, 200)
	assert_eq(items._reaction_cooldown, null)


func test_critical_shockwave_doubles_stacked_damage() -> void:
	items.critical_chance = 1.0
	items.collect(ItemCatalog.REACTION)
	items.collect(ItemCatalog.REACTION)
	var enemy = target(Vector2(220, 0)).enemy
	ship.take_damage(1)
	assert_eq(enemy.health, 178)


func test_lethal_crit_splits_into_two_smaller_half_health_fragments() -> void:
	game._create_asteroid(2, Vector2(300, 0))
	var rock = first("asteroids")
	rock.no_split_chance = 0.0
	items.critical_chance = 1.0
	rock.take_projectile_damage(23)
	await ticks(3)
	var fragments := get_tree().get_nodes_in_group("asteroids")
	assert_eq(fragments.size(), 2)
	for fragment in fragments:
		assert_eq([fragment.size_category, fragment.enemy.health], [1, 23])
	assert_eq(game.asteroids_destroyed, 1)


func test_tiny_and_no_split_asteroids_leave_no_fragments() -> void:
	game._create_asteroid(0, Vector2(300, 0))
	game._create_asteroid(3, Vector2(-300, 0))
	for rock in get_tree().get_nodes_in_group("asteroids"):
		rock.no_split_chance = 0.0 if rock.size_category == 0 else 1.0
		rock.take_projectile_damage(100)
	await ticks(3)
	assert_eq(first("asteroids"), null)
	assert_eq(game.asteroids_destroyed, 2)


func test_overkill_and_duplicate_hits_do_not_inflate_run_stats() -> void:
	var body = target(Vector2(200, 0))
	body.take_damage(500)
	body.take_damage(500)
	assert_eq(game.total_damage_dealt, 200)
	assert_eq(game.total_enemies_killed, 1)


func test_fast_rounds_hit_tiny_asteroid_at_every_tick_offset() -> void:
	game._create_asteroid(0, Vector2(0, -200), 10000)
	var rock = first("asteroids")
	rock.freeze = true
	await ticks(3)
	for speed in [650, 2450, 3050, 4050]:
		var before: int = rock.enemy.health
		for phase in 40:
			var bullet = shot()
			bullet.position = Vector2(0, -24 - phase / 40.0 * speed / 60.0)
			bullet.velocity = Vector2.UP * speed
		await ticks(22)
		assert_eq(before - rock.enemy.health, 400, "Speed %d" % speed)


func test_fast_piercing_shot_resolves_nearest_first_including_spawn_overlap() -> void:
	var far = target(Vector2(320, 0))
	var near = target(Vector2(220, 0))
	var start = target(Vector2(120, 0))
	await ticks(2)
	items.collect(ItemCatalog.PENETRATION)
	var bullet = shot()
	bullet.position = start.position
	bullet.velocity = Vector2(18000, 0)
	await ticks(3)
	assert_eq([start.enemy.health, near.enemy.health, far.enemy.health], [190, 190, 200])


func test_poison_refresh_keeps_fraction_and_disables_idle_processing() -> void:
	var enemy: Enemy = target(Vector2(200, 0)).enemy
	assert_false(enemy.is_physics_processing())
	enemy.apply_poison(1.0, 2.0)
	assert_true(enemy.is_physics_processing())
	enemy._physics_process(0.25)
	enemy.apply_poison(1.0, 1.0)
	enemy._physics_process(0.75)
	assert_eq(enemy.health, 198)
	enemy._physics_process(0.25)
	assert_false(enemy.is_physics_processing())
	assert_eq(enemy.poison_damage_fraction, 0.0)


func test_secondary_damage_cannot_duplicate_kill_rewards() -> void:
	var enemy: Enemy = target(Vector2(200, 0)).enemy
	enemy.damage_taken.connect(func(_lost): enemy.take_damage(500), CONNECT_ONE_SHOT)
	enemy.take_damage(10)
	assert_eq([game.total_damage_dealt, game.total_enemies_killed, game.xp], [200, 1, 1])


func test_splash_splits_but_poison_and_reaction_do_not() -> void:
	for source in [Enemy.Source.POISON, Enemy.Source.REACTION, Enemy.Source.SPLASH]:
		game._create_asteroid(1, Vector2(100 * (source + 1), 0))
		var rock = game.world.get_child(-1)
		rock.no_split_chance = 0.0
		rock.enemy.take_damage(100, source)
	await ticks(3)
	assert_eq(get_tree().get_node_count_in_group("asteroids"), 2)
	assert_eq(game.total_enemies_killed, 3)


func test_fast_explosive_round_detonates_at_contact_and_releases_emitter() -> void:
	var body = target(Vector2(250, 0))
	var behind = target(Vector2(350, 0))
	await ticks(2)
	var bullet = shot("explosive")
	assert_false(bullet.has_node("ImpactParticles"))
	bullet.position = Vector2(120, 0)
	bullet.velocity = Vector2(15000, 0)
	await ticks(3)
	assert_eq([body.enemy.health, behind.enemy.health], [190, 200])
	assert_true(game.world.has_node("ImpactParticles"))
	await ticks(60)
	assert_false(game.world.has_node("ImpactParticles"))


func test_fast_round_grazes_a_moving_target_without_hitting_outside_lane() -> void:
	var moving = target(Vector2(225, 21))
	moving.speed = 60
	var outside = target(Vector2(330, -35))
	await ticks(2)
	items.collect(ItemCatalog.PENETRATION)
	var bullet = shot()
	bullet.position = Vector2(120, 0)
	bullet.velocity = Vector2(18000, 0)
	await ticks(3)
	assert_eq([moving.enemy.health, outside.enemy.health], [190, 200])
