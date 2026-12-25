extends RefCounted
## Per-run progression. Fractional XP bonuses carry into the next reward.

var xp := 0
var level := 1
var target := 5
var pending := 0
var total := 0
var _fraction := 0.0


func award(amount: float, level_on_kill: bool) -> bool:
	if amount < 0 or (amount == 0 and not level_on_kill):
		return false
	_fraction += amount
	var credit := floori(_fraction + 0.000001)
	_fraction -= credit
	total += credit
	if level_on_kill:
		_level_up()
	else:
		xp += credit
		while xp >= target:
			xp -= target
			_level_up()
	return credit > 0 or level_on_kill


func _level_up() -> void:
	level += 1
	pending += 1
	target += 5
