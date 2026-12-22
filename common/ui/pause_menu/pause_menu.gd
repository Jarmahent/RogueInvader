extends CanvasLayer
# The scene sets this layer's process mode to Always so its input and buttons
# keep working while the rest of the game is paused.

const MENU_BUTTON_STYLE = preload("res://common/ui/menu_button_style.gd")

var market_open: bool = false
var stat_labels: Dictionary = {}
var stat_buttons: Array[Button] = []

# Both button groups are children of the overlay. Showing one group can
# therefore be done independently of the other.
@onready var overlay: CenterContainer = $CenterContainerOverlay
@onready var dimmer: ColorRect = $Dimmer
@onready var main_buttons: VBoxContainer = (
		$CenterContainerOverlay/MenuOverlay/MenuOverlay/MainButtons
)
@onready var options_buttons: VBoxContainer = (
		$CenterContainerOverlay/MenuOverlay/MenuOverlay/OptionsButtons
)
@onready var stats_container: VBoxContainer = (
		$CenterContainerOverlay/MenuOverlay/StatsOverlay/Margin/Stats
)
@onready var controls: VBoxContainer = (
		$CenterContainerOverlay/MenuOverlay/MenuOverlay/ControlsContainer
)
@onready var video_menu = (
		$CenterContainerOverlay/MenuOverlay/MenuOverlay/VideoSettingsMenu
)
@onready var debug_menu = (
		$CenterContainerOverlay/MenuOverlay/MenuOverlay/DebugSettingsMenu
)


# Start with the overlay hidden and the main buttons ready to show.
func _ready() -> void:
	overlay.hide()
	dimmer.hide()
	_show_main_menu()
	MENU_BUTTON_STYLE.apply_group(main_buttons, Vector2(300, 60))
	MENU_BUTTON_STYLE.apply_group(options_buttons, Vector2(300, 54))
	MENU_BUTTON_STYLE.apply_button(controls.get_node("Back") as Button, Vector2(300, 54))
	MENU_BUTTON_STYLE.apply_group(video_menu, Vector2(300, 44))
	var pause_title := main_buttons.get_node("Title") as Label
	var controls_title := controls.get_node("ControlsLabel") as Label
	pause_title.add_theme_font_override("font", MENU_BUTTON_STYLE.make_font())
	controls_title.add_theme_font_override("font", MENU_BUTTON_STYLE.make_font())
	_create_stat_rows()
	DebugSettings.changed.connect(_on_debug_setting_changed)

	# We dont need to show the exit to desktop button on the web
	if OS.has_feature("web"):
		main_buttons.get_node("ExitToDesktop").hide()
		$CenterContainerOverlay/MenuOverlay/MenuOverlay/OptionsButtons/GraphicalOptions.text = "Graphical Options"
	else:
		$CenterContainerOverlay/MenuOverlay/MenuOverlay/OptionsButtons/GraphicalOptions.disabled = false
	video_menu.back_requested.connect(_on_video_back_requested)
	debug_menu.back_requested.connect(_on_debug_back_requested)


# Handle Escape after the UI has had a chance to use the event.
func _unhandled_input(event: InputEvent) -> void:
	if market_open:
		return

	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()

		# Escape goes back from Options. On the main screen or during play,
		# it toggles pause.
		if debug_menu.visible and overlay.visible:
			debug_menu.hide()
			options_buttons.show()
		elif video_menu.visible and overlay.visible:
			video_menu.hide()
			options_buttons.show()
		elif options_buttons.visible and overlay.visible:
			_show_main_menu()
		else:
			_set_paused(not get_tree().paused)


func _create_stat_rows() -> void:
	var title := Label.new()
	title.text = "SHIP STATS"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_font_override("font", MENU_BUTTON_STYLE.make_font())
	stats_container.add_child(title)

	for stat in ["health", "projectile_speed", "projectile_damage", "stamina"]:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.custom_minimum_size.x = 215.0
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", 16)
		row.add_child(label)
		stat_labels[stat] = label
		for direction in [-1, 1]:
			var button := Button.new()
			button.text = "−" if direction < 0 else "+"
			button.tooltip_text = ("Decrease " if direction < 0 else "Increase ") + stat.replace("_", " ")
			MENU_BUTTON_STYLE.apply_button(button, Vector2(34, 34))
			button.add_theme_font_size_override("font_size", 20)
			button.pressed.connect(_on_stat_adjusted.bind(stat, direction))
			row.add_child(button)
			stat_buttons.append(button)
		stats_container.add_child(row)


func _update_stats() -> void:
	var game = get_parent()
	var ship = game.get_ship()
	var has_ship: bool = ship != null and not ship.is_queued_for_deletion()
	for button in stat_buttons:
		button.visible = DebugSettings.adjust_stats
		button.disabled = not has_ship
	if ship == null or ship.is_queued_for_deletion():
		for label in stat_labels.values():
			label.text = ""
		return

	stat_labels["health"].text = "Health: %d / %d" % [ship.health, ship.max_health]
	stat_labels["projectile_speed"].text = "Projectile speed: %d" % int(ship.bullet_speed)
	stat_labels["projectile_damage"].text = "Projectile damage: %d" % ship.bullet_damage
	stat_labels["stamina"].text = "Stamina: %d / %d" % [int(ship.stamina), int(ship.max_stamina)]


func _on_stat_adjusted(stat: String, direction: int) -> void:
	get_parent().adjust_debug_stat(stat, direction)
	_update_stats()


func _on_debug_setting_changed(_option: String, _enabled: bool) -> void:
	if overlay.visible:
		_update_stats.call_deferred()


# Pause the whole scene tree and keep the overlay visibility in sync.
# Reset to the main button group for the next time the menu opens.
func _set_paused(paused: bool) -> void:
	if paused:
		_update_stats()

	get_tree().paused = paused
	overlay.visible = paused
	dimmer.visible = paused
	_show_main_menu()


func _show_main_menu() -> void:
	main_buttons.show()
	controls.hide()
	options_buttons.hide()
	video_menu.hide()
	debug_menu.hide()

func _show_controls() -> void:
	options_buttons.hide()
	controls.show()

# The scene connects each working button's pressed signal to its handler.
func _on_resume_pressed() -> void:
	_set_paused(false)


# Switch groups while staying paused. The graphics and audio buttons are
# disabled placeholders in the scene.
func _on_options_pressed() -> void:
	main_buttons.hide()
	options_buttons.show()


func _on_back_pressed() -> void:
	_show_main_menu()

func _on_controls_pressed() -> void:
	var ship = get_parent().get_ship()
	if ship != null and ship.mobile_controls_enabled:
		controls.get_node("Shoot").text = "Drag left or right: rotate"
		controls.get_node("Dash").text = "Tap: dash | Fire: automatic"
	else:
		controls.get_node("Shoot").text = "Shoot: Mouse 1 ( Left click )"
		controls.get_node("Dash").text = "Dash: Spacebar"
	_show_controls()


func _on_graphical_options_pressed() -> void:
	options_buttons.hide()
	video_menu.open()


func _on_video_back_requested() -> void:
	options_buttons.show()


func _on_debug_pressed() -> void:
	options_buttons.hide()
	debug_menu.open()


func _on_debug_back_requested() -> void:
	options_buttons.show()


func _on_exit_to_desktop_pressed() -> void:
	get_tree().quit()
