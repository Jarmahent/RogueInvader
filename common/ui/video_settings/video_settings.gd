extends VBoxContainer
## Edits a pending copy until the player applies it.

signal back_requested

@onready var resolution: OptionButton = $Resolution/Choice
@onready var fullscreen: CheckButton = $Fullscreen/Choice
@onready var vsync: CheckButton = $VSync/Choice
@onready var show_fps: CheckButton = $ShowFPS/Choice
@onready var particles: OptionButton = $Particles/Choice


func _ready() -> void:
	particles.add_item("Low")
	particles.add_item("Medium")
	particles.add_item("High")


func open() -> void:
	_populate_resolutions()
	_display_settings(VideoSettings.applied)
	show()


func _populate_resolutions() -> void:
	resolution.clear()
	for size in VideoSettings.available_resolutions():
		resolution.add_item("%d x %d" % [size.x, size.y])
		resolution.set_item_metadata(resolution.item_count - 1, size)


func _display_settings(settings: Dictionary) -> void:
	var selected_size: Vector2i = settings["resolution"]
	var fallback: Vector2i = VideoSettings.defaults()["resolution"]
	var found := false
	for index in range(resolution.item_count):
		if resolution.get_item_metadata(index) == selected_size:
			resolution.select(index)
			found = true
			break
	if not found:
		for index in range(resolution.item_count):
			if resolution.get_item_metadata(index) == fallback:
				resolution.select(index)
				break
	fullscreen.button_pressed = settings["fullscreen"]
	vsync.button_pressed = settings["vsync"]
	show_fps.button_pressed = settings["show_fps"]
	particles.select(settings["particles"])


func _on_apply_pressed() -> void:
	if resolution.selected < 0:
		return
	VideoSettings.apply_selection({
		"resolution": resolution.get_selected_metadata(),
		"fullscreen": fullscreen.button_pressed,
		"vsync": vsync.button_pressed,
		"show_fps": show_fps.button_pressed,
		"particles": particles.selected,
	})
	_display_settings(VideoSettings.applied)


func _on_reset_pressed() -> void:
	_display_settings(VideoSettings.defaults())


func _on_back_pressed() -> void:
	hide()
	back_requested.emit()
