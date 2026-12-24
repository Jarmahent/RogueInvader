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
	shot("poison")._on_body_entered(body)
	var enemy = body.enemy
	enemy._process(4.5)
	assert_eq(enemy.health, 181)
	enemy._process(3.0)
	assert_eq(enemy.health, 180)
	assert_eq(enemy.health_bar.get_theme_stylebox("fill"), enemy.original_health_fill)


func test_critical_poison_doubles_direct_hit_and_tick() -> void:
	items.critical_chance = 1.0
	var body = target(Vector2(200, 0))
	shot("poison")._on_body_entered(body)
	assert_eq(body.enemy.health, 180)
	body.enemy._process(0.5)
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
