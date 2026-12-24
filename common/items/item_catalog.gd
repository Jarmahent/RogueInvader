class_name ItemCatalog
extends RefCounted
## Satellite loot. Roll the tier first so adding an item never changes the tier odds.

enum Rarity { COMMON, RARE, ULTRA_RARE }

const PLASMA := &"uranium_tipped_plasma"
const BOOSTER := &"upgraded_booster"
const PENETRATION := &"penetrating_bullet"
const REACTION := &"evasive_reaction"

const TIERS := {
	Rarity.COMMON: {"name": "Common", "weight": 75, "color": Color("#e6edfa")},
	Rarity.RARE: {"name": "Rare", "weight": 20, "color": Color("#62daff")},
	Rarity.ULTRA_RARE: {"name": "Ultra Rare", "weight": 5, "color": Color("#ff86f0")},
}

const ITEMS := {
	BOOSTER: {
		"name": "Upgraded Booster",
		"rarity": Rarity.COMMON,
		"icon": preload("res://common/items/icons/upgraded-booster.png"),
	},
	PLASMA: {
		"name": "Uranium Tipped Plasma",
		"rarity": Rarity.COMMON,
		"icon": preload("res://common/items/icons/uranium-tipped-plasma.png"),
		"material": preload("res://common/items/icons/plasma_icon.tres"),
	},
	PENETRATION: {
		"name": "Penetrating Bullet",
		"rarity": Rarity.RARE,
		"icon": preload("res://common/items/icons/penetrating-bullet.png"),
	},
	REACTION: {
		"name": "Evasive Reaction",
		"rarity": Rarity.ULTRA_RARE,
		"icon": preload("res://common/items/icons/evasive-reaction.png"),
	},
}


static func roll_item() -> StringName:
	var roll := randi_range(1, 100)
	for tier in TIERS:
		roll -= TIERS[tier].weight
		if roll <= 0:
			var pool: Array[StringName] = []
			for id in ITEMS:
				if ITEMS[id].rarity == tier:
					pool.append(id)
			return pool.pick_random()
	push_error("Satellite rarity weights must add up to 100.")
	return PLASMA
