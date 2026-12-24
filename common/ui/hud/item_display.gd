extends HFlowContainer
## Keep one icon per collected item, in pickup order.

var _counts: Dictionary[StringName, Label] = {}


func show_stack(id: StringName, stacks: int, effect: String) -> void:
	var item: Dictionary = ItemCatalog.ITEMS[id]
	var tier: Dictionary = ItemCatalog.TIERS[item.rarity]
	if not _counts.has(id):
		var slot := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(32, 32)
		icon.texture = item.icon
		icon.material = item.get("material")
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := Label.new()
		label.modulate = tier.color
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		slot.add_child(label)
		add_child(slot)
		_counts[id] = label
	var count_label := _counts[id]
	count_label.text = "x%d" % stacks
	count_label.get_parent().tooltip_text = "%s  /  %s\n%s" % [tier.name, item.name, effect]
