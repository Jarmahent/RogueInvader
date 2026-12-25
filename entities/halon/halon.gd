extends CharacterBody2D
## Pursues the ship and attacks while it overlaps the surrounding range.

@export var ship: Node2D
@export var speed: float = 150.0
@export var attack_damage: int = 2
@export var attack_interval: float = 1.0

var attack_cooldown: float = 0.0

@onready var enemy: Enemy = $Enemy
@onready var attack_area: Area2D = $AttackArea
@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("halons")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if is_instance_valid(ship):
		_face_ship(global_position.direction_to(ship.global_position))


func _physics_process(delta: float) -> void:
	if enemy.update_offscreen_time(delta, 25.0):
		return

	if not is_instance_valid(ship) or ship.is_queued_for_deletion():
		velocity = Vector2.ZERO
		return

	var direction := global_position.direction_to(ship.global_position)
	_face_ship(direction)
	attack_cooldown = maxf(attack_cooldown - delta, 0.0)

	if attack_area.overlaps_body(ship):
		velocity = Vector2.ZERO
		if attack_cooldown <= 0.0:
			ship.take_damage(attack_damage)
			attack_cooldown = attack_interval
	else:
		velocity = direction * speed

	move_and_slide()


func _face_ship(direction: Vector2) -> void:
	# The jaws point down in the texture. Keep both collision boxes axis-aligned.
	if direction != Vector2.ZERO:
		sprite.global_rotation = Vector2.DOWN.angle_to(direction)


func take_damage(amount: int) -> void:
	enemy.take_damage(amount)
