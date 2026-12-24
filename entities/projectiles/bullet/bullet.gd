extends Area2D
# A bullet moves itself and uses Area2D overlap signals to detect hits.

# Lifetime is in seconds. The ship supplies velocity when it fires.
@export var lifetime: float = 1.5
@export var damage: int = 10
@export var projectile_kind: String = "normal"

const EXPLOSION_RADIUS := 115.0
const EXPLOSION_VISUAL_RADIUS := EXPLOSION_RADIUS * 1.5
const EXPLOSION_PARTICLE_LIFETIME := 0.35
const EXPLOSION_PARTICLE_MIN_RADIUS_RATIO := 0.2

var velocity: Vector2 = Vector2.ZERO
var time_alive: float = 0.0
var pierces_left: int = 0
var poison_damage_per_second := 0.0
var _pierced: Dictionary[int, bool] = {}

@onready var impact_particles: CPUParticles2D = $ImpactParticles


# Listen for bodies entering the bullet's collision shape.
func _ready() -> void:
	body_entered.connect(_on_body_entered)


# Convert velocity to distance for this tick, then remove expired bullets.
# Both movement and lifetime counting stop when gameplay is paused.
func _physics_process(delta: float) -> void:
	position += velocity * delta

	time_alive += delta
	if time_alive >= lifetime:
		queue_free()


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
	if projectile_kind == "poison":
		var enemy: Enemy = body.get_node_or_null("Enemy")
		if enemy != null:
			enemy.apply_poison(5.0, poison_damage_per_second)


func _apply_damage(body: Node, amount: int) -> void:
	if body.has_method("take_projectile_damage"):
		body.take_projectile_damage(amount)
	elif body.has_method("take_damage"):
		body.take_damage(amount)


func _detonate(impact_body: Node2D) -> void:
	const SPLASH_DAMAGE_FACTOR := 0.6
	var enemies := get_tree().get_nodes_in_group("enemies")
	for enemy_body in enemies:
		if not is_instance_valid(enemy_body) or enemy_body.is_queued_for_deletion():
			continue
		var distance := global_position.distance_to(enemy_body.global_position)
		if distance > EXPLOSION_RADIUS:
			continue
		var hit_damage := damage if enemy_body == impact_body else maxi(
				roundi(damage * SPLASH_DAMAGE_FACTOR), 1
	)
		_apply_damage(enemy_body, hit_damage)

	# Leave a separate burst at each impact while the projectile continues.
	var burst := impact_particles
	if is_queued_for_deletion():
		burst.reparent(get_parent(), true)
	else:
		burst = impact_particles.duplicate() as CPUParticles2D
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
