extends Area2D
# A bullet moves itself and uses Area2D overlap signals to detect hits.

# Lifetime is in seconds. The ship supplies velocity when it fires.
@export var lifetime: float = 1.5
@export var damage: int = 10
@export var projectile_kind: String = "normal"

const IMPACT := preload("res://entities/projectiles/bullet/impact.tscn")
# Below the smallest enemy diameter, keep the inexpensive overlap path.
const SWEEP_DISTANCE := 16.0
const EXPLOSION_RADIUS := 115.0
const EXPLOSION_VISUAL_RADIUS := EXPLOSION_RADIUS * 1.5
const EXPLOSION_PARTICLE_LIFETIME := 0.35
const EXPLOSION_PARTICLE_MIN_RADIUS_RATIO := 0.2

var velocity: Vector2 = Vector2.ZERO
var time_alive: float = 0.0
var pierces_left: int = 0
# var poison_damage_per_second := 0.0
var _pierced: Dictionary[int, bool] = {}

var _sweep: ShapeCast2D


# Listen for bodies entering the bullet's collision shape.
func _ready() -> void:
	body_entered.connect(_on_body_entered)


# Convert velocity to distance for this tick, then remove expired bullets.
# Both movement and lifetime counting stop when gameplay is paused.
func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	var motion := velocity * delta
	if motion.length_squared() >= SWEEP_DISTANCE * SWEEP_DISTANCE:
		_sweep_motion(motion)
	else:
		position += motion

	time_alive += delta
	if time_alive >= lifetime:
		queue_free()


# Cast only fast rounds. Resolve spawn overlaps first, then each nearest contact
# along the original segment, excluding every visited RID to guarantee progress.
func _sweep_motion(motion: Vector2) -> void:
	if _sweep == null:
		_sweep = ShapeCast2D.new()
		_sweep.enabled = false
		_sweep.shape = $CollisionShape2D.shape
		_sweep.collision_mask = collision_mask
		_sweep.max_results = 1
		add_child(_sweep)

	var origin := global_position
	var destination := origin + motion
	# Area contacts handle subsequent initial overlaps.
	for phase in range(0 if time_alive == 0.0 else 1, 2):
		var offset := Vector2.ZERO if phase == 0 else motion
		global_position = origin
		_sweep.target_position = to_local(origin + offset)
		while true:
			_sweep.force_shapecast_update()
			if not _sweep.is_colliding():
				break
			var body := _sweep.get_collider(0) as PhysicsBody2D
			if body == null:
				break
			_sweep.add_exception(body)
			global_position = origin + offset * _sweep.get_closest_collision_safe_fraction()
			_on_body_entered(body)
			if is_queued_for_deletion():
				return
			global_position = origin
	global_position = destination


# Draw the bullet centered on its local origin.
func _draw() -> void:
	draw_rect(Rect2(Vector2(-3, -5), Vector2(6, 10)), Color.WHITE)


# Piercing spends one stack per distinct body and never resets the lifetime.
func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion() or body.is_queued_for_deletion():
		return
	if not body.has_method("take_damage"):
		return

	var id := body.get_instance_id()
	if _pierced.has(id):
		return
	if pierces_left > 0:
		_pierced[id] = true
		pierces_left -= 1
	else:
		queue_free()

	if projectile_kind == "explosive":
		_detonate(body)
		return
	_apply_damage(body, damage)
	# if projectile_kind == "poison":
		# var enemy: Enemy = body.enemy if body.is_in_group("enemies") else null
		# if enemy != null:
			# enemy.apply_poison(5.0, poison_damage_per_second)


func _apply_damage(body: Node, amount: int, source := Enemy.Source.PROJECTILE) -> void:
	if body.is_in_group("enemies"):
		body.enemy.take_damage(amount, source)
	elif body.has_method("take_projectile_damage"):
		body.take_projectile_damage(amount)
	elif body.has_method("take_damage"):
		body.take_damage(amount)


func _detonate(impact_body: Node2D) -> void:
	const SPLASH_DAMAGE_FACTOR := 0.6
	var splash := maxi(roundi(damage * SPLASH_DAMAGE_FACTOR), 1)
	var enemies := get_tree().get_nodes_in_group("enemies")
	for enemy_body in enemies:
		if not is_instance_valid(enemy_body) or enemy_body.is_queued_for_deletion():
			continue
		var distance := global_position.distance_squared_to(enemy_body.global_position)
		if distance > EXPLOSION_RADIUS * EXPLOSION_RADIUS:
			continue
		if enemy_body == impact_body:
			_apply_damage(enemy_body, damage)
		else:
			_apply_damage(enemy_body, splash, Enemy.Source.SPLASH)

	var burst := IMPACT.instantiate() as CPUParticles2D
	get_parent().add_child(burst)
	burst.global_position = global_position
	burst.scale = Vector2.ONE
	burst.direction = Vector2.RIGHT
	burst.spread = 180.0
	burst.lifetime = EXPLOSION_PARTICLE_LIFETIME
	burst.initial_velocity_min = (
			EXPLOSION_VISUAL_RADIUS * EXPLOSION_PARTICLE_MIN_RADIUS_RATIO
			/ EXPLOSION_PARTICLE_LIFETIME
	)
	burst.initial_velocity_max = (
			EXPLOSION_VISUAL_RADIUS / EXPLOSION_PARTICLE_LIFETIME
	)
	burst.finished.connect(burst.queue_free)
	burst.emitting = true
