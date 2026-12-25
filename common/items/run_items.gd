class_name RunItems
extends Node2D
## A ship owns one inventory for its run. Item effects enter combat through these hooks.

signal collected(id: StringName, stacks: int)

const MODIFIERS := preload("res://common/items/run_modifiers.gd")
const REACTION_COOLDOWN: float = ItemCatalog.ITEMS[ItemCatalog.REACTION].cooldown
const PENETRATING_LIFETIME: float = ItemCatalog.ITEMS[ItemCatalog.PENETRATION].lifetime

var modifiers := MODIFIERS.new()
var critical_chance: float:
	get:
		return clampf(modifiers.value(&"crit"), 0.0, 1.0)
	set(value):
		modifiers.set_source(&"crit", ItemCatalog.PLASMA, value)
var _contributions: Dictionary[StringName, float] = {}
var _debug_bonus: Dictionary[StringName, float] = {}
var _stacks: Dictionary[StringName, int] = {}
var _reaction_cooldown: SceneTreeTimer
var _wave_visible := false

@onready var ship = get_parent()


func collect(id: StringName) -> void:
	if not ItemCatalog.ITEMS.has(id):
		push_error("Unknown satellite item: %s" % id)
		return
	_stacks[id] = count(id) + 1
	var rule: Dictionary = ItemCatalog.ITEMS[id]
	var stacks := count(id)
	var flat: float = rule.get("initial", 0.0) + stacks * rule.get("flat", 0.0)
	if rule.get("diminishing", false):
		flat = rule.cap * (1.0 - pow(1.0 - rule.flat / rule.cap, stacks))
	flat = minf(flat, rule.get("cap", INF))
	_contributions[id] = flat
	modifiers.set_source(
			rule.stat, id, flat, rule.get("percent", 0.0) * stacks,
			pow(rule.get("multiplier", 1.0), stacks)
	)
	if id == ItemCatalog.REACTION and stacks == 1:
		ship.damage_received.connect(_on_damage_received)
	collected.emit(id, count(id))


func adjust_debug_projectile(stat: StringName, direction: int) -> void:
	var speed := stat == &"projectile_speed"
	var current: float = ship.bullet_speed if speed else ship.bullet_damage
	var change := maxf(direction * (100.0 if speed else 4.0), 1.0 - current)
	_debug_bonus[stat] = _debug_bonus.get(stat, 0.0) + change
	modifiers.set_source(stat, &"debug", _debug_bonus[stat])


func count(id: StringName) -> int:
	return _stacks.get(id, 0)


func collected_ids() -> Array[StringName]:
	return _stacks.keys()


func dash_distance_bonus() -> int:
	return roundi(modifiers.value(&"dash_distance"))


func modify_damage(amount: int) -> int:
	var chance := critical_chance
	if chance > 0.0 and randf() < chance:
		return amount * 2
	return amount


func configure_bullet(bullet: Area2D) -> void:
	var pierces := roundi(modifiers.value(&"pierce"))
	if pierces > 0:
		bullet.pierces_left = pierces
		bullet.lifetime = PENETRATING_LIFETIME


func effect_text(id: StringName) -> String:
	match id:
		ItemCatalog.PLASMA:
			return "%.2f%% critical chance" % (critical_chance * 100.0)
		ItemCatalog.PENETRATION:
			return "+%d pierce  /  %.1fs lifetime" % [count(id), PENETRATING_LIFETIME]
		ItemCatalog.REACTION:
			return "%d damage  /  %d px shockwave  /  %ds cooldown" % [
				_reaction_damage(), ship.cree_inner_range, REACTION_COOLDOWN,
			]
	var rule: Dictionary = ItemCatalog.ITEMS[id]
	var parts := PackedStringArray()
	var flat: float = _contributions.get(id, 0.0)
	if flat != 0:
		var amount := str(int(flat)) if flat == int(flat) else str(flat)
		parts.append(("+" if flat > 0 else "") + amount)
	if rule.has("percent"):
		parts.append("%+.1f%%" % (rule.percent * count(id) * 100.0))
	if rule.has("multiplier"):
		parts.append("x%.2f" % pow(rule.multiplier, count(id)))
	return "%s %s" % [" / ".join(parts), rule.get("label", rule.stat)]


func _reaction_damage() -> int:
	return roundi(modifiers.value(&"reaction_damage"))


func _on_damage_received() -> void:
	if count(ItemCatalog.REACTION) == 0:
		return
	if _reaction_cooldown != null and _reaction_cooldown.time_left > 0.0:
		return

	# All stacks share one recharge, starting on impact and pausing with gameplay.
	_reaction_cooldown = get_tree().create_timer(REACTION_COOLDOWN, false, true)

	# Count enemies whose hitboxes overlap the Cree inner circle.
	var damage := _reaction_damage()
	var wave := CircleShape2D.new()
	wave.radius = ship.cree_inner_range
	for body in get_tree().get_nodes_in_group("enemies"):
		if body.is_queued_for_deletion():
			continue
		var hitbox := body.get_node("CollisionShape2D") as CollisionShape2D
		if hitbox.disabled:
			continue
		if wave.collide(global_transform, hitbox.shape, hitbox.global_transform):
			body.enemy.take_damage(damage, Enemy.Source.REACTION)

	_wave_visible = true
	queue_redraw()
	await get_tree().create_timer(0.15, false).timeout
	_wave_visible = false
	queue_redraw()


func _draw() -> void:
	if _wave_visible:
		draw_arc(Vector2.ZERO, ship.cree_inner_range, 0, TAU, 96, Color("#ff86f0"), 2.0, true)
