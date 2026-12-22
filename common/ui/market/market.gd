extends CanvasLayer

signal upgrade_requested(upgrade_id: String)

const MENU_BUTTON_STYLE = preload("res://common/ui/menu_button_style.gd")

@export_range(1, 20) var choice_count: int = 3

const TEMPORARY_CHANCE := 0.90

var upgrade_pool: Array[Dictionary] = [
	{ "id": "health", "text": "+ MAXIMUM HEALTH" },
	{ "id": "damage", "text": "+ PROJECTILE DAMAGE" },
	{ "id": "speed", "text": "+ PROJECTILE SPEED" },
	{ "id": "max_stamina", "text": "+ MAX STAMINA" },
]
var temporary_pool: Array[Dictionary] = [
	{ "id": "weapon_explosive", "text": "RARE: EXPLOSIVE ROUNDS (30 SEC)" },
	{ "id": "weapon_poison", "text": "RARE: POISON ROUNDS (30 SEC)" },
	{ "id": "weapon_shotgun", "text": "RARE: SHOTGUN (30 SEC)" },
]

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

	var choices: Array[Dictionary] = []
	var available: Array[Dictionary] = upgrade_pool.duplicate()
	available.shuffle()
	var include_temporary := randf() < TEMPORARY_CHANCE
	if include_temporary:
		var rare_choices: Array[Dictionary] = temporary_pool.duplicate()
		rare_choices.shuffle()
		choices.append(rare_choices[0])

	var permanent_count := mini(choice_count - choices.size(), available.size())
	for index in range(permanent_count):
		choices.append(available[index])

	for upgrade: Dictionary in choices:
		var button := UpgradeButton.new()

		button.configure(upgrade["id"], upgrade["text"])
		MENU_BUTTON_STYLE.apply_button(button, Vector2(500, 64))
		button.add_theme_font_size_override("font_size", 22)
		button.upgrade_selected.connect(_on_upgrade_selected)

		upgrade_choices.add_child(button)


func _on_upgrade_selected(upgrade_id: String) -> void:
	upgrade_requested.emit(upgrade_id)
