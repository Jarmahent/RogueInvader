extends FloatingPickup
## A heart heals on contact and stays available when the ship is at full health.

const COMMON_ICON := preload("res://entities/health_pickup/health_common.png")
const RARE_ICON := preload("res://entities/health_pickup/health_rare.png")
const COMMON_HEAL := 10
const RARE_HEAL := 25

@export_range(0.0, 1.0, 0.01) var rare_chance: float = 0.20

var heal_amount: int


func _ready() -> void:
	super._ready()
	var rare := randf() < rare_chance
	heal_amount = RARE_HEAL if rare else COMMON_HEAL
	$Sprite2D.texture = RARE_ICON if rare else COMMON_ICON


func _try_collect() -> bool:
	return ship.heal(heal_amount)
