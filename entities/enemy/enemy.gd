class_name Enemy
extends Node
## Shared health, rewards, and off-screen cleanup for an enemy body.

signal xp_awarded(amount: int)
signal destroyed
signal damage_taken(amount: int)
signal hit_resolved(source: Source, lost: int, lethal: bool)

enum Source { GENERIC, PROJECTILE, SPLASH, POISON, REACTION, CONTACT }

@export var max_health: int = 30
@export var xp_reward: int = 1
@export var offscreen_despawn_delay: float = Drift.DESPAWN_DELAY

var health: int
var player_items: RunItems
var time_offscreen: float = 0.0
var poison_time_left: float = 0.0
var poison_damage_per_second: float = 0.0
var poison_damage_fraction: float = 0.0
var original_health_fill: StyleBox
var _poison_fill: StyleBox

@onready var body: Node2D = get_parent()
@onready var health_bar: ProgressBar = $"../HealthBar"


func _ready() -> void:
	set_physics_process(false)
	original_health_fill = health_bar.get_theme_stylebox("fill")
	set_max_health(max_health)


func _physics_process(delta: float) -> void:
	if poison_time_left <= 0.0:
		return
	var active_delta := minf(delta, poison_time_left)
	poison_time_left -= active_delta
	if is_zero_approx(poison_time_left):
		poison_time_left = 0.0
	poison_damage_fraction += poison_damage_per_second * active_delta
	# Avoid losing the last point to floating-point drift at expiry.
	var damage := floori(poison_damage_fraction + 0.000001)
	if damage > 0:
		poison_damage_fraction -= damage
		take_damage(damage, Source.POISON)
	if health <= 0:
		return
	if poison_time_left == 0.0:
		set_physics_process(false)
		poison_damage_per_second = 0.0
		poison_damage_fraction = 0.0
		health_bar.add_theme_stylebox_override("fill", original_health_fill)


func apply_poison(duration: float, damage_per_second: float) -> void:
	if health <= 0 or duration <= 0 or damage_per_second <= 0:
		return
	var active := poison_time_left > 0
	poison_time_left = maxf(poison_time_left, duration)
	poison_damage_per_second = maxf(poison_damage_per_second, damage_per_second)
	if active:
		return
	set_physics_process(true)
	if _poison_fill == null:
		_poison_fill = original_health_fill.duplicate()
		if _poison_fill is StyleBoxFlat:
			_poison_fill.bg_color = Color(0.35, 0.95, 0.12)
	health_bar.add_theme_stylebox_override("fill", _poison_fill)


func set_max_health(amount: int) -> void:
	max_health = amount
	health = max_health
	health_bar.max_value = max_health
	health_bar.value = health


# Report a kill after all modifiers so a critical projectile can split an asteroid.
func take_damage(amount: int, source: Source = Source.GENERIC) -> bool:
	if health <= 0 or amount <= 0:
		return false

	if is_instance_valid(player_items):
		amount = player_items.modify_damage(amount)
	var previous_health := health
	health = maxi(health - amount, 0)
	health_bar.value = health
	var lost := previous_health - health
	# Capture before callbacks so a secondary hit cannot award the same kill twice.
	var lethal := health == 0
	damage_taken.emit(lost)
	hit_resolved.emit(source, lost, lethal)

	if lethal:
		destroyed.emit()
		xp_awarded.emit(xp_reward)
		body.queue_free()
		return true
	return false


# The margin accounts for the enemy's visible size outside the camera bounds.
func update_offscreen_time(delta: float, margin: float) -> bool:
	time_offscreen = Drift.offscreen_time(body, margin, time_offscreen, delta)
	if time_offscreen >= offscreen_despawn_delay:
		body.queue_free()
		return true
	return false
