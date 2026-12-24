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
