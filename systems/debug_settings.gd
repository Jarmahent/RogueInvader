extends Node
## Debug options are kept for the current application session only.

signal changed(option: String, enabled: bool)

var adjust_stats: bool = false
var level_on_kill: bool = false
var god_mode: bool = false
var infinite_stamina: bool = false


func set_option(option: String, enabled: bool) -> void:
	if option not in ["adjust_stats", "level_on_kill", "god_mode", "infinite_stamina"]:
		return
	if get(option) == enabled:
		return
	set(option, enabled)
	changed.emit(option, enabled)
