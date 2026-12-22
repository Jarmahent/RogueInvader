class_name Enemy
extends Node
## Shared health, rewards, and off-screen cleanup for an enemy body.

signal xp_awarded(amount: int)
signal destroyed
signal damage_taken(amount: int)

@export var max_health: int = 30
@export var xp_reward: int = 1
@export var offscreen_despawn_delay: float = 5.0

var health: int
var time_offscreen: float = 0.0

@onready var body: Node2D = get_parent()
@onready var health_bar: ProgressBar = $"../HealthBar"


func _ready() -> void:
	set_max_health(max_health)


func set_max_health(amount: int) -> void:
	max_health = amount
	health = max_health
	health_bar.max_value = max_health
	health_bar.value = health


func take_damage(amount: int) -> void:
	if health <= 0 or amount <= 0:
		return

	var previous_health := health
	health = maxi(health - amount, 0)
	health_bar.value = health
	damage_taken.emit(previous_health - health)

	if health == 0:
		destroyed.emit()
		xp_awarded.emit(xp_reward)
		body.queue_free()


# The margin accounts for the enemy's visible size outside the camera bounds.
func update_offscreen_time(delta: float, margin: float) -> bool:
	var screen_to_world := body.get_canvas_transform().affine_inverse()
	var visible_rect: Rect2 = screen_to_world * body.get_viewport_rect()

	if visible_rect.grow(margin).has_point(body.global_position):
		time_offscreen = 0.0
	else:
		time_offscreen += delta
		if time_offscreen >= offscreen_despawn_delay:
			body.queue_free()
			return true

	return false
