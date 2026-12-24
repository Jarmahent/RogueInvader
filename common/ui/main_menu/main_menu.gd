extends Control

const MENU_BUTTON_STYLE = preload("res://common/ui/menu_button_style.gd")

@onready var main_buttons: VBoxContainer = $MenuCenter/MainButtons
@onready var options_buttons: VBoxContainer = $MenuCenter/OptionsButtons
@onready var video_menu = $MenuCenter/VideoSettingsMenu
@onready var debug_menu = $MenuCenter/DebugSettingsMenu
@onready var audio_menu = $MenuCenter/AudioSettingsMenu


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	main_buttons.show()
	options_buttons.hide()
	MENU_BUTTON_STYLE.apply_group(main_buttons, Vector2(340, 70))
	MENU_BUTTON_STYLE.apply_group(options_buttons, Vector2(300, 56))

	if OS.has_feature("web"):
		$MenuCenter/MainButtons/ExitButton.hide()
		$MenuCenter/OptionsButtons/GraphicsButton.text = "Graphical Options"
	else:
		$MenuCenter/OptionsButtons/GraphicsButton.disabled = false
	video_menu.back_requested.connect(_on_video_back_requested)
	debug_menu.back_requested.connect(_on_debug_back_requested)
	audio_menu.back_requested.connect(_on_audio_back_requested)


func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file("res://levels/arena/game.tscn")


func _on_options_button_pressed() -> void:
	main_buttons.hide()
	options_buttons.show()


func _on_exit_button_pressed() -> void:
	get_tree().quit()


func _on_back_button_pressed() -> void:
	main_buttons.show()
	options_buttons.hide()


func _on_graphics_button_pressed() -> void:
	options_buttons.hide()
	video_menu.open()


func _on_video_back_requested() -> void:
	options_buttons.show()


func _on_debug_button_pressed() -> void:
	options_buttons.hide()
	debug_menu.open()


func _on_debug_back_requested() -> void:
	options_buttons.show()


func _on_audio_button_pressed() -> void:
	options_buttons.hide()
	audio_menu.open()


func _on_audio_back_requested() -> void:
	options_buttons.show()
	$MenuCenter/OptionsButtons/AudioButton.grab_focus()
