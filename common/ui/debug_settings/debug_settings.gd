extends VBoxContainer
## Shared debug menu for the main and pause options screens.

signal back_requested

const MENU_BUTTON_STYLE = preload("res://common/ui/menu_button_style.gd")

@onready var choices: Dictionary = {
	"adjust_stats": $AdjustStats/Choice,
	"level_on_kill": $LevelOnKill/Choice,
	"god_mode": $GodMode/Choice,
	"infinite_stamina": $InfiniteStamina/Choice,
}


func _ready() -> void:
	for option in choices:
		var toggle: CheckButton = choices[option]
		toggle.toggled.connect(_on_toggled.bind(option))
	MENU_BUTTON_STYLE.apply_button($Back, Vector2(300, 54))
	$Title.add_theme_font_override("font", MENU_BUTTON_STYLE.make_font())


func open() -> void:
	for option in choices:
		var toggle: CheckButton = choices[option]
		var enabled: bool = DebugSettings.get(option)
		toggle.set_pressed_no_signal(enabled)
		toggle.text = "ON" if enabled else "OFF"
	show()


func _on_toggled(enabled: bool, option: String) -> void:
	choices[option].text = "ON" if enabled else "OFF"
	DebugSettings.set_option(option, enabled)


func _on_back_pressed() -> void:
	hide()
	back_requested.emit()
