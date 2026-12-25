extends RefCounted
## One instance per ship. Only mutations walk contributions to the affected stat.
## Sources replace their previous stack total. Percentages use 0.25 for +25%.

var _sources: Dictionary[StringName, Dictionary] = {}
var _flat: Dictionary[StringName, float] = {}
var _scale: Dictionary[StringName, float] = {}


func set_source(
		stat: StringName, source: StringName, flat: float,
		percent: float = 0.0, multiplier: float = 1.0
) -> void:
	if not _sources.has(stat):
		_sources[stat] = {}
	_sources[stat][source] = [flat, percent, multiplier]
	_rebuild(stat)


func remove_source(stat: StringName, source: StringName) -> void:
	if not _sources.has(stat) or not _sources[stat].erase(source):
		return
	if _sources[stat].is_empty():
		_sources.erase(stat)
		_flat.erase(stat)
		_scale.erase(stat)
	else:
		_rebuild(stat)


func value(stat: StringName, base: float = 0.0) -> float:
	return (base + _flat.get(stat, 0.0)) * _scale.get(stat, 1.0)


func _rebuild(stat: StringName) -> void:
	var flat := 0.0
	var percent := 0.0
	var multiplier := 1.0
	for source in _sources[stat]:
		var rule: Array = _sources[stat][source]
		flat += rule[0]
		percent += rule[1]
		multiplier *= rule[2]
	_flat[stat] = flat
	_scale[stat] = (1.0 + percent) * multiplier
