extends RefCounted
## Both the market panel and the run read the same offer definitions.

const WEAPONS := preload("res://entities/player/weapon_profiles.gd")
const PERMANENT := {
	"health": {"text": "+ MAXIMUM HEALTH", "amount": 10},
	"damage": {"text": "+ PROJECTILE DAMAGE", "stat": &"projectile_damage", "amount": 4},
	"speed": {"text": "+ PROJECTILE SPEED", "stat": &"projectile_speed", "amount": 100},
	"max_stamina": {"text": "+ MAX STAMINA", "amount": 10},
}
const WEAPON_DURATION := 30.0

var counts: Dictionary[String, int] = {}


static func choices(limit: int, temporary_chance: float) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var available := PERMANENT.keys()
	available.shuffle()
	if randf() < temporary_chance:
		var weapons := WEAPONS.PROFILES.keys()
		weapons.erase("normal")
		if not weapons.is_empty():
			var kind: String = weapons.pick_random()
			var text := "RARE: %s (%d SEC)" % [WEAPONS.PROFILES[kind].title, WEAPON_DURATION]
			offers.append({"id": "weapon_" + kind, "text": text})
	for id in available:
		if offers.size() >= limit:
			break
		offers.append({"id": id, "text": PERMANENT[id].text})
	return offers


func apply(ship: Node, id: String) -> bool:
	if id.begins_with("weapon_"):
		var kind := id.trim_prefix("weapon_")
		if kind == "normal" or not WEAPONS.PROFILES.has(kind):
			return false
		ship.activate_temporary_weapon(kind, WEAPON_DURATION)
		return true
	if not PERMANENT.has(id):
		return false

	var rule: Dictionary = PERMANENT[id]
	counts[id] = counts.get(id, 0) + 1
	match id:
		"health":
			ship.upgrade_health(rule.amount)
		"max_stamina":
			ship.upgrade_stamina(rule.amount)
		_:
			ship.items.modifiers.set_source(rule.stat, StringName("market/" + id),
					rule.amount * counts[id])
	return true
