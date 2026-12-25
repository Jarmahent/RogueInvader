extends "res://tests/support/ship_test.gd"


func test_new_inventory_has_no_modifiers() -> void:
	assert_eq(items.collected_ids().size(), 0)
	assert_eq(items.count(ItemCatalog.REACTION), 0)
	assert_eq(items.modify_damage(7), 7)
	assert_eq(items.critical_chance, 0.0)


func test_stacks_preserve_first_pickup_order() -> void:
	items.collect(ItemCatalog.REACTION)
	items.collect(ItemCatalog.PLASMA)
	items.collect(ItemCatalog.REACTION)
	assert_eq(items.collected_ids(), [ItemCatalog.REACTION, ItemCatalog.PLASMA])
	assert_eq(items.count(ItemCatalog.REACTION), 2)


func test_plasma_first_stack_adds_one_percent() -> void:
	items.collect(ItemCatalog.PLASMA)
	assert_almost_eq(items.critical_chance, 0.01, 0.0001)


func test_plasma_gains_diminish_exponentially() -> void:
	var gain := 0.01
	for stack in 100:
		var previous := items.critical_chance
		items.collect(ItemCatalog.PLASMA)
		assert_almost_eq(items.critical_chance - previous, gain, 0.0000001)
		gain *= 69.0 / 70.0


func test_ten_thousand_plasma_stacks_stay_at_cap() -> void:
	for stack in 10000:
		items.collect(ItemCatalog.PLASMA)
	assert_true(items.critical_chance <= 0.70, "Exceeded 70%")
	assert_almost_eq(items.critical_chance, 0.70, 0.0001)


func test_guaranteed_critical_doubles_damage() -> void:
	items.critical_chance = 1.0
	assert_eq(items.modify_damage(13), 26)


func test_seeded_drop_rates_match_rarity_weights() -> void:
	var counts := [0, 0, 0]
	for roll in 20000:
		counts[ItemCatalog.ITEMS[ItemCatalog.roll_item()].rarity] += 1
	for tier in 3:
		assert_almost_eq(counts[tier] / 20000.0, [0.75, 0.20, 0.05][tier], 0.015)


func test_source_replacement_percent_order_and_removal() -> void:
	var mods := items.modifiers
	mods.set_source(&"projectile_damage", &"market", 4)
	mods.set_source(&"projectile_damage", &"market", 8)
	mods.set_source(&"projectile_damage", &"buff", 0, 0.5, 2.0)
	assert_eq(ship.bullet_damage, 54)
	mods.remove_source(&"projectile_damage", &"buff")
	assert_eq(ship.bullet_damage, 18)
	mods.remove_source(&"projectile_damage", &"market")
	assert_eq(ship.bullet_damage, 10)


func test_fire_interval_applies_to_each_weapon_and_restores() -> void:
	items.modifiers.set_source(&"fire_interval", &"buff", 0, 0.0, 0.5)
	assert_eq(ship._get_current_fire_interval(), 0.1)
	for kind in ["explosive", "shotgun"]:
		ship.activate_temporary_weapon(kind)
		assert_eq(ship._get_current_fire_interval(), ship.WEAPONS.PROFILES[kind].interval / 2)
	items.modifiers.remove_source(&"fire_interval", &"buff")
	assert_eq(ship._get_current_fire_interval(), 0.14)


func test_stacks_register_only_one_reaction_handler() -> void:
	var before: int = ship.damage_received.get_connections().size()
	for stack in 100:
		items.collect(ItemCatalog.BOOSTER)
	assert_eq(ship.damage_received.get_connections().size(), before)
	for stack in 100:
		items.collect(ItemCatalog.REACTION)
	assert_eq(ship.damage_received.get_connections().size(), before + 1)


func test_many_sources_do_not_leak_into_other_stats_or_runs() -> void:
	for index in 500:
		items.modifiers.set_source(&"projectile_speed", StringName("source_%d" % index), 1)
	assert_eq(ship.bullet_speed, 1150.0)
	assert_eq(ship.bullet_damage, 10)
	var fresh := RunItems.MODIFIERS.new()
	assert_eq(fresh.value(&"projectile_speed", 650.0), 650.0)
