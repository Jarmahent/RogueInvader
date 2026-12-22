extends Node
## Stores and applies desktop video settings across scenes.

signal settings_applied

const CONFIG_PATH := "user://video_settings.cfg"
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1024, 576),
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]
const PARTICLE_FACTORS: Array[float] = [0.25, 0.5, 1.0]

var applied: Dictionary = {}


func _ready() -> void:
	if OS.has_feature("web"):
		return

	get_tree().node_added.connect(_on_node_added)
	_load_settings()
	_apply_settings()


func available_resolutions() -> Array[Vector2i]:
	var screen_size := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	var choices: Array[Vector2i] = []
	for resolution in RESOLUTIONS:
		if resolution.x <= screen_size.x and resolution.y <= screen_size.y:
			choices.append(resolution)

	# Include the monitor's native desktop size, including ultrawide dimensions.
	if screen_size.x > 0 and screen_size.y > 0 and not choices.has(screen_size):
		choices.append(screen_size)
	return choices


func defaults() -> Dictionary:
	var choices := available_resolutions()
	var resolution := Vector2i(1280, 720)
	if not choices.has(resolution) and not choices.is_empty():
		resolution = choices[0]
	return {
		"resolution": resolution,
		"fullscreen": false,
		"vsync": true,
		"show_fps": false,
		"particles": 2,
	}


func apply_selection(selection: Dictionary) -> void:
	applied = _validated(selection)
	_apply_settings()
	_save_settings()
	settings_applied.emit()


func _validated(settings: Dictionary) -> Dictionary:
	var result := defaults()
	var resolution = settings.get("resolution")
	if resolution is Vector2i and available_resolutions().has(resolution):
		result["resolution"] = resolution
	for key in ["fullscreen", "vsync", "show_fps"]:
		if settings.get(key) is bool:
			result[key] = settings[key]
	var particles = settings.get("particles")
	if particles is int and particles >= 0 and particles < PARTICLE_FACTORS.size():
		result["particles"] = particles
	return result


func _load_settings() -> void:
	var config := ConfigFile.new()
	var settings := defaults()
	if config.load(CONFIG_PATH) == OK:
		for key in settings:
			settings[key] = config.get_value("video", key, settings[key])
	applied = _validated(settings)


func _save_settings() -> void:
	var config := ConfigFile.new()
	for key in applied:
		config.set_value("video", key, applied[key])
	var error := config.save(CONFIG_PATH)
	if error != OK:
		push_warning("Could not save video settings (error %d)." % error)


func _apply_settings() -> void:
	var screen := DisplayServer.window_get_current_screen()
	if applied["fullscreen"]:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var resolution: Vector2i = applied["resolution"]
		DisplayServer.window_set_size(resolution)
		var usable_rect := DisplayServer.screen_get_usable_rect(screen)
		DisplayServer.window_set_position(usable_rect.position + (usable_rect.size - resolution) / 2)

	var vsync_mode := DisplayServer.VSYNC_ENABLED if applied["vsync"] else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vsync_mode)
	_update_particles(get_tree().root)


func _update_particles(node: Node) -> void:
	if node is CPUParticles2D:
		_set_particle_amount(node)
	for child in node.get_children():
		_update_particles(child)


func _set_particle_amount(particles: CPUParticles2D) -> void:
	if not particles.has_meta("video_base_amount"):
		particles.set_meta("video_base_amount", particles.amount)
	var base_amount: int = particles.get_meta("video_base_amount")
	particles.amount = maxi(1, roundi(base_amount * PARTICLE_FACTORS[applied["particles"]]))


func _on_node_added(node: Node) -> void:
	if node is CPUParticles2D and not applied.is_empty():
		_set_particle_amount(node)
