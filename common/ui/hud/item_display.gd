extends HFlowContainer
## Keep the most recently collected stacks visible. Pause shows the full inventory.

@export_range(1, 32) var visible_limit := 8

var _seen: Dictionary[StringName, bool] = {}
var _overflow: Label

var _counts: Dictionary[StringName, Label] = {}


func show_stack(id: StringName, stacks: int, effect: String) -> void:
	var item: Dictionary = ItemCatalog.ITEMS[id]
	var tier: Dictionary = ItemCatalog.TIERS[item.rarity]
	_seen[id] = true
	if not _counts.has(id):
		if _counts.size() >= visible_limit:
			var oldest := get_child(0)
			_counts.erase(oldest.get_meta("item_id"))
			remove_child(oldest)
			oldest.queue_free()
		var slot := HBoxContainer.new()
		slot.set_meta("item_id", id)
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
	move_child(count_label.get_parent(), -1)
	if _seen.size() > visible_limit:
		if _overflow == null:
			_overflow = Label.new()
			add_child(_overflow)
		_overflow.text = "+%d more" % (_seen.size() - _counts.size())
		move_child(_overflow, -1)
	count_label.text = "x%d" % stacks
	count_label.get_parent().tooltip_text = "%s  /  %s\n%s" % [tier.name, item.name, effect]
