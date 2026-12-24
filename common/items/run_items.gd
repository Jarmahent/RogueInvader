class_name RunItems
extends Node2D
## A ship owns one inventory for its run. Item effects enter combat through these hooks.

signal collected(id: StringName, stacks: int)

const CRIT_CAP := 0.70
const FIRST_CRIT_BONUS := 0.01
const PENETRATING_LIFETIME := 2.5
const REACTION_BASE_DAMAGE := 10
const REACTION_COOLDOWN := 15.0
const BOOSTER_DISTANCE := 2
const BOOSTER_CAP := 50

var critical_chance: float = 0.0
var _stacks: Dictionary[StringName, int] = {}
var _reaction_cooldown: SceneTreeTimer
var _wave_visible := false

@onready var ship = get_parent()


func _ready() -> void:
	ship.damage_received.connect(_on_damage_received)


func collect(id: StringName) -> void:
	if not ItemCatalog.ITEMS.has(id):
		push_error("Unknown satellite item: %s" % id)
		return
	_stacks[id] = count(id) + 1
	if id == ItemCatalog.PLASMA:
		# Each stack closes 1/70 of the gap remaining to the cap.
		critical_chance = CRIT_CAP * (1.0 - pow(1.0 - FIRST_CRIT_BONUS / CRIT_CAP, count(id)))
	collected.emit(id, count(id))


func count(id: StringName) -> int:
	return _stacks.get(id, 0)


func collected_ids() -> Array[StringName]:
	return _stacks.keys()


func dash_distance_bonus() -> int:
	return mini(count(ItemCatalog.BOOSTER) * BOOSTER_DISTANCE, BOOSTER_CAP)


func modify_damage(amount: int) -> int:
	if critical_chance > 0.0 and randf() < critical_chance:
		return amount * 2
	return amount


func configure_bullet(bullet: Area2D) -> void:
	var pierces := count(ItemCatalog.PENETRATION)
	if pierces > 0:
		bullet.pierces_left = pierces
		bullet.lifetime = PENETRATING_LIFETIME


func effect_text(id: StringName) -> String:
	match id:
		ItemCatalog.BOOSTER:
			return "+%d dash distance" % dash_distance_bonus()
		ItemCatalog.PLASMA:
			return "%.2f%% critical chance" % (critical_chance * 100.0)
		ItemCatalog.PENETRATION:
			return "+%d pierce  /  %.1fs lifetime" % [count(id), PENETRATING_LIFETIME]
		ItemCatalog.REACTION:
			return "%d damage  /  %d px shockwave  /  %ds cooldown" % [
				_reaction_damage(), ship.cree_inner_range, REACTION_COOLDOWN,
			]
	return ""


func _reaction_damage() -> int:
	return REACTION_BASE_DAMAGE + count(ItemCatalog.REACTION) - 1


func _on_damage_received() -> void:
	if count(ItemCatalog.REACTION) == 0:
		return
	if _reaction_cooldown != null and _reaction_cooldown.time_left > 0.0:
		return

	# All stacks share one recharge, starting on impact and pausing with gameplay.
	_reaction_cooldown = get_tree().create_timer(REACTION_COOLDOWN, false, true)

	# Count enemies whose hitboxes overlap the Cree inner circle.
	var wave := CircleShape2D.new()
	wave.radius = ship.cree_inner_range
	for body in get_tree().get_nodes_in_group("enemies"):
		if body.is_queued_for_deletion():
			continue
		var hitbox := body.get_node("CollisionShape2D") as CollisionShape2D
		if hitbox.disabled:
			continue
		if wave.collide(global_transform, hitbox.shape, hitbox.global_transform):
			body.take_damage(_reaction_damage())

	_wave_visible = true
	queue_redraw()
	await get_tree().create_timer(0.15, false).timeout
	_wave_visible = false
	queue_redraw()


func _draw() -> void:
	if _wave_visible:
		draw_arc(Vector2.ZERO, ship.cree_inner_range, 0, TAU, 96, Color("#ff86f0"), 2.0, true)
