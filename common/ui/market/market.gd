extends CanvasLayer

signal upgrade_requested(upgrade_id: String)

const MENU_BUTTON_STYLE = preload("res://common/ui/menu_button_style.gd")

const CATALOG := preload("res://common/items/market_catalog.gd")

@export_range(1, 20) var choice_count: int = 3
@export_range(0.0, 1.0, 0.01) var temporary_chance := 0.90

@onready var panel: PanelContainer = $MarketCenter/MarketPanel
@onready var content = $MarketCenter/MarketPanel/MarketContent
@onready var upgrade_choices = content.get_node("UpgradeChoices")
@onready var title_label: Label = content.get_node("TitleLabel")


func _ready() -> void:
	hide()

	_apply_market_theme()
	title_label.text = "CHOOSE AN UPGRADE"
	content.get_node("GoldLabel").hide()
	content.get_node("ContinueButton").hide()


func _apply_market_theme() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.04, 0.05, 0.96)
	panel_style.border_color = Color(0.83, 0.83, 0.85)
	panel_style.set_border_width_all(2)
	panel_style.shadow_color = Color(0.8, 0.0, 0.02, 0.85)
	panel_style.shadow_size = 2
	panel_style.shadow_offset = Vector2(4, 4)
	panel_style.content_margin_left = 28.0
	panel_style.content_margin_top = 24.0
	panel_style.content_margin_right = 28.0
	panel_style.content_margin_bottom = 28.0
	panel.add_theme_stylebox_override("panel", panel_style)
	content.add_theme_constant_override("separation", 18)
	upgrade_choices.add_theme_constant_override("separation", 12)

	title_label.add_theme_font_override("font", MENU_BUTTON_STYLE.make_font())
	title_label.add_theme_font_size_override("font_size", 32)
	title_label.add_theme_color_override("font_color", Color.WHITE)
	title_label.add_theme_color_override("font_shadow_color", Color(0.85, 0.0, 0.02))
	title_label.add_theme_constant_override("shadow_offset_x", 3)
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var continue_button := content.get_node("ContinueButton") as Button
	MENU_BUTTON_STYLE.apply_button(continue_button, Vector2(500, 64))
	continue_button.add_theme_font_size_override("font_size", 22)


func refresh_choices() -> void:
	for child in upgrade_choices.get_children():
		upgrade_choices.remove_child(child)
		child.queue_free()

	for upgrade in CATALOG.choices(choice_count, temporary_chance):
		var button := UpgradeButton.new()

		button.configure(upgrade["id"], upgrade["text"])
		MENU_BUTTON_STYLE.apply_button(button, Vector2(500, 64))
		button.add_theme_font_size_override("font_size", 22)
		button.upgrade_selected.connect(_on_upgrade_selected)

		upgrade_choices.add_child(button)


func _on_upgrade_selected(upgrade_id: String) -> void:
	upgrade_requested.emit(upgrade_id)
