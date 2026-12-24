extends PanelContainer
## Show the run's items in pickup order with a single slot per stack.

const SLOT = preload("res://common/ui/pause_menu/item_slot.tscn")
const MENU_BUTTON_STYLE = preload("res://common/ui/menu_button_style.gd")

@onready var slots: HFlowContainer = $Margin/Content/Scroll/Slots
@onready var empty: Label = $Margin/Content/Empty
@onready var heading: Label = $Margin/Content/Title


func _ready() -> void:
	heading.add_theme_font_override("font", MENU_BUTTON_STYLE.make_font())


func refresh(items: RunItems) -> void:
	for slot in slots.get_children():
		slots.remove_child(slot)
		slot.queue_free()
	$Margin/Content/Scroll.scroll_vertical = 0
	empty.show()
	if not is_instance_valid(items):
		return

	for id in items.collected_ids():
		var item: Dictionary = ItemCatalog.ITEMS[id]
		var tier: Dictionary = ItemCatalog.TIERS[item.rarity]
		var count := items.count(id)
		var slot := SLOT.instantiate() as VBoxContainer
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
		slots.add_child(slot)
	empty.visible = slots.get_child_count() == 0
