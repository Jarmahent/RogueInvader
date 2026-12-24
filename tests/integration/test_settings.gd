extends "res://tests/support/test_case.gd"

var main_volume: int
var effects_volume: int


func before_each() -> void:
	super.before_each()
	main_volume = AudioSettings.main_volume
	effects_volume = AudioSettings.effects_volume


func after_each() -> void:
	super.after_each()
	AudioSettings.set_volumes(main_volume, effects_volume)


func test_volume_sliders_control_independent_buses_and_music_is_disabled() -> void:
	var menu = load("res://common/ui/audio_settings/audio_settings.tscn").instantiate()
	add_child_autofree(menu)
	menu.open()
	menu.main_slider.value = 50
	menu.effects_slider.value = 0
	assert_eq(menu.get_node("Music/Slider").editable, false)
	assert_eq(menu.get_node("Main/Header/Value").text, "50%")
	assert_eq(menu.get_node("Effects/Header/Value").text, "0%")
	var master := AudioServer.get_bus_index("Master")
	assert_eq(AudioServer.is_bus_mute(master), false)
	assert_almost_eq(AudioServer.get_bus_volume_db(master), linear_to_db(0.5), 0.0001)
	assert_eq(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), true)


func test_volume_limits_and_unmute() -> void:
	AudioSettings.set_volumes(-1, 105)
	assert_eq([AudioSettings.main_volume, AudioSettings.effects_volume], [0, 100])
	var master := AudioServer.get_bus_index("Master")
	assert_eq(AudioServer.is_bus_mute(master), true)
	AudioSettings.set_volumes(100, 100)
	assert_eq(AudioServer.is_bus_mute(master), false)


func test_video_validation_preserves_valid_options_and_rejects_bad_values() -> void:
	var settings := VideoSettings._validated({
		"resolution": Vector2i(-1, 0), "fullscreen": "yes", "particles": 99,
		"vsync": false, "show_fps": true,
	})
	var expected := VideoSettings.defaults()
	expected.vsync = false
	expected.show_fps = true
	assert_eq(settings, expected)
