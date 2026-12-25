extends "res://tests/support/arena_test.gd"


func open_market(choices := 1) -> void:
	game.pending_upgrades = choices
	game._open_market()


func test_one_kill_awards_xp_once() -> void:
	var body = target(Vector2(300, 0))
	body.enemy.xp_reward = 1
	body.take_damage(200)
	var result := [game.xp, game.total_xp_received]
	assert_eq(result, [1, 1])


func test_level_up_opens_market_and_pauses_gameplay() -> void:
	game._on_xp_awarded(5)
	await ticks(3)
	assert_eq(game.player_level, 2)
	assert_eq(game.xp_to_next_level, 10)
	assert_eq(game.pending_upgrades, 1)
	assert_true(game.market.visible and get_tree().paused, "Market did not pause the arena")
	var elapsed: float = game.elapsed_time
	await ticks(30)
	assert_eq(game.elapsed_time, elapsed)


func test_debug_level_on_kill_advances_once_and_credits_actual_xp() -> void:
	DebugSettings.set_option("level_on_kill", true)
	target(Vector2(300, 0)).take_damage(200)
	await ticks(3)
	assert_eq([game.player_level, game.total_xp_received, game.pending_upgrades], [2, 1, 1])


func test_three_unique_choices_and_button_resumes_game() -> void:
	open_market()
	var ids := {}
	var buttons = game.market.upgrade_choices
	for button in buttons.get_children():
		ids[button.upgrade_id] = true
	assert_eq(buttons.get_child_count(), 3)
	assert_eq(ids.size(), 3)
	buttons.get_child(0).pressed.emit()
	assert_eq(game.pending_upgrades, 0)
	assert_true(not game.market.visible and not get_tree().paused, "Did not resume")


func test_queued_upgrades_stay_paused_until_last_choice() -> void:
	open_market(2)
	game.market.upgrade_requested.emit("damage")
	await ticks(3)
	assert_eq(ship.bullet_damage, 14)
	assert_true(get_tree().paused and game.market.visible, "Lost pending choice")
	game.market.upgrade_requested.emit("speed")
	assert_eq(ship.bullet_speed, 750.0)
	assert_eq(game.projectile_speed_upgrades, 1)
	assert_eq(get_tree().paused, false)


func test_invalid_or_unearned_choice_cannot_spend_upgrade() -> void:
	game.market.upgrade_requested.emit("health")
	assert_eq(ship.max_health, 10)
	open_market()
	game.market.upgrade_requested.emit("unknown")
	assert_eq(game.pending_upgrades, 1)
	game.market.upgrade_requested.emit("health")
	assert_eq(ship.max_health, 20)


func test_explosive_inherits_market_upgrades_before_and_during_effect() -> void:
	open_market(3)
	for choice in ["damage", "speed", "weapon_explosive"]:
		game.market.upgrade_requested.emit(choice)
		await ticks(3)
	ship.shoot()
	var bullet = game.world.get_child(-1)
	assert_almost_eq(bullet.velocity.length(), 750.0, 0.001)
	assert_eq(bullet.damage, 21)
	open_market(2)
	game.market.upgrade_requested.emit("damage")
	await ticks(3)
	game.market.upgrade_requested.emit("speed")
	ship.shoot()
	var upgraded = game.world.get_child(-1)
	assert_almost_eq(upgraded.velocity.length(), 850.0, 0.001)
	assert_eq(upgraded.damage, 27)


func test_temporary_upgrade_does_not_remove_inventory() -> void:
	items.collect(ItemCatalog.PENETRATION)
	open_market()
	game.market.upgrade_requested.emit("weapon_explosive")
	assert_eq(ship.temporary_weapon, "explosive")
	assert_eq(ship.weapon_time_left, 30.0)
	assert_eq(items.count(ItemCatalog.PENETRATION), 1)


func test_multi_level_reward_publishes_only_final_state() -> void:
	var events := []
	game.xp_changed.connect(func(current, goal): events.append([current, goal]))
	game._on_xp_awarded(-1)
	game._on_xp_awarded(0)
	game._on_xp_awarded(16)
	assert_eq(events, [[1, 15]])
	assert_eq([game.player_level, game.total_xp_received, game.pending_upgrades], [3, 16, 2])
	await ticks(3)
	assert_true(game.market.visible, "Missing multi-level choices")


func test_fractional_xp_and_spawn_interval_modifiers() -> void:
	items.modifiers.set_source(&"xp_gain", &"learning", 0, 0.25)
	for kill in 4:
		game._on_xp_awarded(1)
	assert_eq([game.total_xp_received, game.xp, game.player_level], [5, 0, 2])
	items.modifiers.set_source(&"enemy_spawn_interval", &"slow", 0, 0.5)
	assert_eq(game._enemy_interval(ship, 8.0), 12.0)
	await ticks(3)


func test_market_offer_catalog_excludes_invalid_weapons() -> void:
	open_market(2)
	for invalid in ["weapon_normal", "weapon_unknown", "weapon_"]:
		game.market.upgrade_requested.emit(invalid)
	assert_eq(game.pending_upgrades, 2)
	for index in 2:
		game.market.upgrade_requested.emit("damage")
		await ticks(3)
	assert_eq(ship.bullet_damage, 18)
	assert_eq(game.pending_upgrades, 0)


func test_poison_rounds_are_disabled() -> void:
	assert_false(ship.WEAPONS.PROFILES.has("poison"))
	open_market()
	game.market.upgrade_requested.emit("weapon_poison")
	assert_eq(game.pending_upgrades, 1)
	ship.activate_temporary_weapon("poison")
	assert_eq(ship.temporary_weapon, "normal")
