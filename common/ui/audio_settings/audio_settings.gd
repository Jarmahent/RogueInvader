extends VBoxContainer
## Shared by the title screen and pause menu. Apply immediately and save on exit.

signal back_requested

const MENU_BUTTON_STYLE = preload("res://common/ui/menu_button_style.gd")

@onready var main_slider: HSlider = $Main/Slider
@onready var effects_slider: HSlider = $Effects/Slider


func _ready() -> void:
	$Title.add_theme_font_override("font", MENU_BUTTON_STYLE.make_font())
	MENU_BUTTON_STYLE.apply_button($Back, Vector2(300, 54))
	for slider in [main_slider, effects_slider]:
		slider.value_changed.connect(_on_volume_changed)
		slider.drag_ended.connect(_on_drag_ended)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func open() -> void:
	main_slider.set_value_no_signal(AudioSettings.main_volume)
	effects_slider.set_value_no_signal(AudioSettings.effects_volume)
	_update_labels()
	show()
	main_slider.grab_focus()


func _update_labels() -> void:
	$Main/Header/Value.text = "%d%%" % AudioSettings.main_volume
	$Effects/Header/Value.text = "%d%%" % AudioSettings.effects_volume


func _on_volume_changed(_value: float) -> void:
	AudioSettings.set_volumes(int(main_slider.value), int(effects_slider.value))
	_update_labels()


func _on_drag_ended(changed: bool) -> void:
	if changed:
		$Preview.play()


func _on_back_pressed() -> void:
	AudioSettings.save_settings()
	hide()
	back_requested.emit()
