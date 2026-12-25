extends PanelContainer
## Show the run's items in pickup order with a single slot per stack.

const SLOT = preload("res://common/ui/pause_menu/item_slot.tscn")
const MENU_BUTTON_STYLE = preload("res://common/ui/menu_button_style.gd")

var _slots_by_id: Dictionary[StringName, VBoxContainer] = {}
var _counts: Dictionary[StringName, int] = {}
var _owner_id := 0

@onready var slots: HFlowContainer = $Margin/Content/Scroll/Slots
@onready var empty: Label = $Margin/Content/Empty
@onready var heading: Label = $Margin/Content/Title


func _ready() -> void:
	heading.add_theme_font_override("font", MENU_BUTTON_STYLE.make_font())


func refresh(items: RunItems) -> void:
	var owner_id := items.get_instance_id() if is_instance_valid(items) else 0
	if _owner_id != owner_id:
		for slot in _slots_by_id.values():
			slots.remove_child(slot)
			slot.queue_free()
		_slots_by_id.clear()
		_counts.clear()
		_owner_id = owner_id
	$Margin/Content/Scroll.scroll_vertical = 0
	empty.show()
	if not is_instance_valid(items):
		return

	for id in items.collected_ids():
		var count := items.count(id)
		if _counts.get(id, 0) == count:
			continue
		_counts[id] = count
		var item: Dictionary = ItemCatalog.ITEMS[id]
		var tier: Dictionary = ItemCatalog.TIERS[item.rarity]
		if not _slots_by_id.has(id):
			_slots_by_id[id] = SLOT.instantiate()
			slots.add_child(_slots_by_id[id])
		var slot := _slots_by_id[id]
		var label := slot.get_node("Count") as Label
		var icon := slot.get_node("Frame/Icon") as TextureRect
		# An empty label reserves the same space for single items as for stacks.
		label.text = str(count) if count > 1 else ""
		label.add_theme_font_override("font", heading.get_theme_font("font"))
		if count >= 1000:
			label.add_theme_font_size_override("font_size", 15)
		icon.texture = item.icon
		icon.material = item.get("material")
		slot.tooltip_text = "%s  /  %s\n%s" % [tier.name, item.name, items.effect_text(id)]
	empty.visible = slots.get_child_count() == 0
