extends "res://tests/support/arena_test.gd"


func test_empty_inventory_only_shows_on_pause() -> void:
	var menu = game.get_node("PauseMenu")
	var panel = menu.items_panel
	menu._set_paused(true)
	await ticks(4)
	assert_true(panel.is_visible_in_tree() and panel.empty.visible, "Missing empty state")
	assert_eq(panel.slots.get_child_count(), 0)
	menu._set_paused(false)
	assert_true(not panel.is_visible_in_tree() and not get_tree().paused, "Menu stayed open")


func test_inventory_groups_stacks_and_refreshes_on_reopen() -> void:
	var menu = game.get_node("PauseMenu")
	var slots = menu.items_panel.slots
	items.collect(ItemCatalog.REACTION)
	items.collect(ItemCatalog.PLASMA)
	items.collect(ItemCatalog.PLASMA)
	menu._set_paused(true)
	await ticks(4)
	assert_eq(slots.get_child_count(), 2)
	var original_slot: int = slots.get_child(0).get_instance_id()
	var icon = slots.get_child(0).get_node("Frame/Icon").texture
	assert_eq(icon, ItemCatalog.ITEMS[ItemCatalog.REACTION].icon)
	assert_eq(slots.get_child(0).get_node("Count").text, "")
	assert_eq(slots.get_child(1).get_node("Count").text, "2")
	assert_true("1.99%" in slots.get_child(1).tooltip_text, "Stale critical chance")
	menu._set_paused(false)
	items.collect(ItemCatalog.PLASMA)
	menu._set_paused(true)
	await ticks(4)
	assert_eq(slots.get_child(0).get_instance_id(), original_slot)
	assert_eq(slots.get_child(1).get_node("Count").text, "3")
	assert_eq(game.get_node("HUD/InfoPanel/Items").get_child_count(), 2)


func test_inventory_stays_beside_pause_buttons_on_resize() -> void:
	var menu = game.get_node("PauseMenu")
	menu._set_paused(true)
	for size in [Vector2i(1920, 1080), Vector2i(1024, 576), Vector2i(480, 860)]:
		get_tree().root.size = size
		await ticks(6)
		var panel: Rect2 = menu.items_panel.get_global_rect()
		assert_true(panel.end.x <= size.x, "Inventory clipped at %s" % size)
		assert_true(menu.main_buttons.get_global_rect().end.x < panel.position.x,
				"Inventory covered buttons at %s" % size)


func test_hud_overflow_keeps_recent_stacks_and_full_pause_inventory() -> void:
	var display = game.get_node("HUD/InfoPanel/Items")
	display.visible_limit = 2
	items.collect(ItemCatalog.BOOSTER)
	items.collect(ItemCatalog.REACTION)
	items.collect(ItemCatalog.PLASMA)
	items.collect(ItemCatalog.PENETRATION)
	items.collect(ItemCatalog.BOOSTER)
	assert_eq(display.get_child_count(), 3)
	assert_eq(display.get_child(-1).text, "+2 more")
	assert_eq(display.get_child(1).get_meta("item_id"), ItemCatalog.BOOSTER)
	assert_eq(display.get_child(1).get_child(1).text, "x2")
	var menu = game.get_node("PauseMenu")
	menu._set_paused(true)
	assert_eq(menu.items_panel.slots.get_child_count(), 4)
