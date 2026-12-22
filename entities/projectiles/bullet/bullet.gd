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
var has_hit: bool = false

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


# Only bodies with take_damage can consume a shot. Set has_hit before
# dealing damage to guard against another overlap before queue_free runs.
func _on_body_entered(body: Node2D) -> void:
	if has_hit:
		return

	if body.has_method("take_damage"):
		has_hit = true
		match projectile_kind:
			"explosive":
				_detonate(body)
			"poison":
				_apply_damage(body, damage)
				var enemy: Enemy = body.get_node_or_null("Enemy")
				if enemy != null:
					enemy.apply_poison(5.0, 2.0)
				queue_free()
			_:
				_apply_damage(body, damage)
				queue_free()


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

	impact_particles.reparent(get_parent(), true)
	impact_particles.global_position = global_position
	impact_particles.scale = Vector2.ONE
	impact_particles.direction = Vector2.RIGHT
	impact_particles.spread = 180.0
	impact_particles.lifetime = EXPLOSION_PARTICLE_LIFETIME
	impact_particles.initial_velocity_min = (
			EXPLOSION_VISUAL_RADIUS * EXPLOSION_PARTICLE_MIN_RADIUS_RATIO
			/ EXPLOSION_PARTICLE_LIFETIME
	)
	impact_particles.initial_velocity_max = (
			EXPLOSION_VISUAL_RADIUS / EXPLOSION_PARTICLE_LIFETIME
	)
	impact_particles.finished.connect(impact_particles.queue_free)
	impact_particles.emitting = true
	queue_free()
