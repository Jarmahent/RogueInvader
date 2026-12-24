extends Node
## Keeps volume percentages across scenes and preserves each effect's individual mix.

const CONFIG_PATH := "user://audio_settings.cfg"

var main_volume: int = 100
var effects_volume: int = 100


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) == OK:
		main_volume = _read_volume(config, "main")
		effects_volume = _read_volume(config, "effects")
	set_volumes(main_volume, effects_volume)


func set_volumes(main: int, effects: int) -> void:
	main_volume = clampi(main, 0, 100)
	effects_volume = clampi(effects, 0, 100)
	_apply_volume(&"Master", main_volume)
	_apply_volume(&"SFX", effects_volume)


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "main", main_volume)
	config.set_value("audio", "effects", effects_volume)
	var error := config.save(CONFIG_PATH)
	if error != OK:
		push_warning("Could not save audio settings (error %d)." % error)


func _read_volume(config: ConfigFile, key: String) -> int:
	var value: Variant = config.get_value("audio", key, 100)
	return value if value is int else 100


func _apply_volume(bus: StringName, percent: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, percent == 0)
	if percent > 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(percent / 100.0))
