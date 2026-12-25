class_name ItemCatalog
extends RefCounted
## Satellite loot. Roll the tier first so adding an item never changes the tier odds.

enum Rarity { COMMON, RARE, ULTRA_RARE }

const PLASMA := &"uranium_tipped_plasma"
const BOOSTER := &"upgraded_booster"
const PENETRATION := &"penetrating_bullet"
const REACTION := &"evasive_reaction"

const SUPPORTED_STATS := [
	&"dash_distance", &"crit", &"pierce", &"reaction_damage", &"projectile_damage",
	&"projectile_speed", &"fire_interval", &"stamina_regen", &"max_speed",
	&"enemy_spawn_interval", &"xp_gain", &"healing", &"incoming_damage",
]

const TIERS := {
	Rarity.COMMON: {"name": "Common", "weight": 75, "color": Color("#e6edfa")},
	Rarity.RARE: {"name": "Rare", "weight": 20, "color": Color("#62daff")},
	Rarity.ULTRA_RARE: {"name": "Ultra Rare", "weight": 5, "color": Color("#ff86f0")},
}

const ITEMS := {
	BOOSTER: {
		"stat": &"dash_distance", "flat": 2, "cap": 50, "label": "dash distance",
		"name": "Upgraded Booster",
		"rarity": Rarity.COMMON,
		"icon": preload("res://common/items/icons/upgraded-booster.png"),
	},
	PLASMA: {
		"stat": &"crit", "flat": 0.01, "cap": 0.70, "diminishing": true,
		"name": "Uranium Tipped Plasma",
		"rarity": Rarity.COMMON,
		"icon": preload("res://common/items/icons/uranium-tipped-plasma.png"),
		"material": preload("res://common/items/icons/plasma_icon.tres"),
	},
	PENETRATION: {
		"stat": &"pierce", "flat": 1, "lifetime": 2.5,
		"name": "Penetrating Bullet",
		"rarity": Rarity.RARE,
		"icon": preload("res://common/items/icons/penetrating-bullet.png"),
	},
	REACTION: {
		"stat": &"reaction_damage", "flat": 1, "initial": 9, "cooldown": 15.0,
		"name": "Evasive Reaction",
		"rarity": Rarity.ULTRA_RARE,
		"icon": preload("res://common/items/icons/evasive-reaction.png"),
	},
}


static var _pools: Dictionary = {}
static var _weight_total := 0


static func _static_init() -> void:
	for tier in TIERS:
		_pools[tier] = []
		_weight_total += TIERS[tier].weight
	for id in ITEMS:
		var item: Dictionary = ITEMS[id]
		assert(item.icon != null and item.stat in SUPPORTED_STATS and _pools.has(item.rarity))
		_pools[item.rarity].append(id)
	for tier in TIERS:
		assert(not _pools[tier].is_empty() and TIERS[tier].weight > 0)


static func roll_item() -> StringName:
	var roll := randi_range(1, _weight_total)
	for tier in TIERS:
		roll -= TIERS[tier].weight
		if roll <= 0:
			return _pools[tier].pick_random()
	return PLASMA
