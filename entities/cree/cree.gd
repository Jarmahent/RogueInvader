extends CharacterBody2D
## Keeps its distance from the ship and fires bursts when aimed at it.

signal shot_fired

@export var ship: CharacterBody2D
@export var bullet_scene: PackedScene
@export var move_speed: float = 180.0
@export var turn_speed: float = 4.0
@export var bullet_speed: float = 500.0
@export var bullet_lifetime: float = 2.5
@export var bullet_damage: int = 1
@export var fire_interval: float = 0.3
@export var burst_duration: float = 2.0
@export var burst_cooldown: float = 3.0

var burst_time_left: float = 0.0
var cooldown_left: float = 0.0
var shot_time_left: float = 0.0

@onready var enemy: Enemy = $Enemy
@onready var muzzle: Marker2D = $Muzzle
@onready var thruster: CPUParticles2D = $Thruster
@onready var explosion: CPUParticles2D = $Explosion
@onready var health_bar: ProgressBar = $HealthBar


func _ready() -> void:
	add_to_group("crees")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	enemy.destroyed.connect(_on_destroyed)


func _process(_delta: float) -> void:
	health_bar.rotation = -global_rotation
	health_bar.global_position = global_position + Vector2(-health_bar.size.x / 2.0, 28.0)


func _physics_process(delta: float) -> void:
	if enemy.update_offscreen_time(delta, 25.0):
		return

	if not is_instance_valid(ship) or ship.is_queued_for_deletion():
		velocity = Vector2.ZERO
		thruster.emitting = false
		return

	var direction_to_ship := global_position.direction_to(ship.global_position)
	var distance := global_position.distance_to(ship.global_position)

	cooldown_left = maxf(cooldown_left - delta, 0.0)
	shot_time_left = maxf(shot_time_left - delta, 0.0)

	var in_range: bool = distance >= ship.cree_inner_range and distance <= ship.cree_outer_range

	if distance < ship.cree_inner_range:
		# Choose a direction even if both ships occupy the same position.
		var away := -direction_to_ship if direction_to_ship != Vector2.ZERO else Vector2.UP
		velocity = away * move_speed
	elif distance > ship.cree_outer_range:
		velocity = direction_to_ship * move_speed
	else:
		velocity = Vector2.ZERO

	thruster.emitting = velocity != Vector2.ZERO
	if velocity != Vector2.ZERO:
		# The drawn ship points up at zero rotation.
		global_rotation = velocity.angle() + PI / 2.0
		if burst_time_left > 0.0:
			_end_burst()
	else:
		var aim := _intercept_offset(ship.global_position - global_position, ship.velocity)
		var target_angle := aim.angle() + PI / 2.0
		global_rotation = rotate_toward(global_rotation, target_angle, turn_speed * delta)
		var aimed := absf(angle_difference(global_rotation, target_angle)) <= 0.08
		if in_range and aimed and cooldown_left <= 0.0 and burst_time_left <= 0.0:
			burst_time_left = burst_duration
			shot_time_left = 0.0

		if burst_time_left > 0.0:
			if aimed and shot_time_left <= 0.0:
				# Finish the last few degrees so the muzzle and shot share the exact lead.
				global_rotation = target_angle
				shoot()
				shot_time_left = fire_interval
			burst_time_left = maxf(burst_time_left - delta, 0.0)
			if burst_time_left == 0.0:
				_end_burst()

	move_and_slide()


# Solve |offset + target_velocity * t| = muzzle_reach + bullet_speed * t.
# The earliest positive root in this form also works when both speeds are equal.
func _intercept_offset(offset: Vector2, target_velocity: Vector2) -> Vector2:
	var reach := -muzzle.position.y
	var a := target_velocity.length_squared() - bullet_speed * bullet_speed
	var b := offset.dot(target_velocity) - reach * bullet_speed
	var c := offset.length_squared() - reach * reach
	var discriminant := b * b - a * c
	if discriminant < 0.0 or c <= 0.0:
		return offset

	var divisor := sqrt(discriminant) - b
	if divisor <= 0.0:
		return offset
	var travel_time := c / divisor
	if travel_time > bullet_lifetime:
		return offset
	return offset + target_velocity * travel_time


func shoot() -> void:
	if bullet_scene == null:
		return

	var bullet = bullet_scene.instantiate()
	bullet.damage = bullet_damage
	bullet.lifetime = bullet_lifetime
	bullet.collision_mask = 1
	bullet.modulate = Color.RED
	bullet.add_to_group("cree_projectiles")
	get_parent().add_child(bullet)
	bullet.global_position = muzzle.global_position
	bullet.global_rotation = global_rotation
	bullet.velocity = Vector2.UP.rotated(global_rotation) * bullet_speed
	shot_fired.emit()


func take_damage(amount: int) -> void:
	enemy.take_damage(amount)


func _end_burst() -> void:
	burst_time_left = 0.0
	cooldown_left = burst_cooldown


func _on_destroyed() -> void:
	# Defer adding the effect because damage can arrive during physics callbacks.
	var effect := explosion.duplicate() as CPUParticles2D
	if explosion.has_meta("video_base_amount"):
		effect.set_meta("video_base_amount", explosion.get_meta("video_base_amount"))
	effect.position = get_parent().to_local(global_position)
	effect.finished.connect(effect.queue_free)
	get_parent().add_child.call_deferred(effect)
	effect.set_deferred("emitting", true)
