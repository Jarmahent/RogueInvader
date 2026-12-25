extends RigidBody2D
# The physics engine moves and rotates this body. This script handles its
# initial drift, offscreen cleanup, health, and contact damage.

signal split_requested(category: int, max_health: int, position: Vector2, velocity: Vector2)

enum SizeCategory { TINY, SMALL, MEDIUM, LARGE }

const SIZE_MULTIPLIERS: Array[float] = [0.5, 1.0, 1.5, 2.0]

@export var min_drift_speed: float = Drift.MIN_SPEED
@export var max_drift_speed: float = Drift.MAX_SPEED
@export var size_category: SizeCategory = SizeCategory.LARGE
@export_range(0.0, 1.0, 0.01) var no_split_chance: float = 0.2
@export var damage_per_speed: float = 0.1
@export var minimum_contact_damage: int = 5

var size_multiplier: float = 2.0
# Spawned fragments inherit half their parent's maximum health.
var inherited_max_health: int = 0

@onready var enemy: Enemy = $Enemy
@onready var health_bar: ProgressBar = $HealthBar
@onready var explosion: CPUParticles2D = $Explosion


func _ready() -> void:
	size_multiplier = SIZE_MULTIPLIERS[size_category]
	# Rigid bodies need contact monitoring to emit body_entered.
	contact_monitor = true
	max_contacts_reported = 8
	body_entered.connect(_on_body_entered)
	# Give each asteroid its own circle so its size matches its own scale.
	var shape := CircleShape2D.new()

	shape.radius = 30.0 * size_multiplier
	$CollisionShape2D.shape = shape

	# Larger asteroids start with more health, capped at 60.
	var starting_health := clampi(int(round(30.0 * size_multiplier)), 1, 60)
	if inherited_max_health > 0:
		starting_health = inherited_max_health
	enemy.set_max_health(starting_health)
	enemy.destroyed.connect(_on_destroyed)
	enemy.hit_resolved.connect(_on_hit_resolved)

	# Randomize both the initial direction and the initial speed.
	linear_velocity = Drift.velocity(min_drift_speed, max_drift_speed)


# Cancel the asteroid's rotation on the bar and keep it centered below
# the asteroid as it moves.
func _process(_delta: float) -> void:
	health_bar.rotation = -global_rotation
	health_bar.global_position = global_position + Vector2(
			-health_bar.size.x / 2.0,
			30.0 * size_multiplier + 8.0
	)


func _physics_process(delta: float) -> void:
	enemy.update_offscreen_time(delta, 30.0 * size_multiplier)


# Draw an irregular outline scaled to the same size as the collision circle.
func _draw() -> void:
	var points := PackedVector2Array([
		Vector2(0, -30),
		Vector2(22, -20),
		Vector2(30, 2),
		Vector2(18, 24),
		Vector2(-5, 30),
		Vector2(-25, 15),
		Vector2(-28, -12),
		Vector2(-12, -26),
		Vector2(0, -30),
	])

	for index in range(points.size()):
		points[index] *= size_multiplier

	draw_colored_polygon(points, Color.BLACK)
	draw_polyline(points, Color.WHITE, 2.0, true)


# Bullets and impacts call the body; the shared component handles health.
func take_damage(amount: int) -> void:
	enemy.take_damage(amount)


func take_projectile_damage(amount: int) -> void:
	enemy.take_damage(amount, Enemy.Source.PROJECTILE)


func _on_hit_resolved(source: Enemy.Source, _lost: int, lethal: bool) -> void:
	if not lethal or source not in [Enemy.Source.PROJECTILE, Enemy.Source.SPLASH]:
		return
	if size_category > SizeCategory.TINY and no_split_chance < 1.0 and randf() >= no_split_chance:
		var fragment_health := ceili(enemy.max_health / 2.0)
		split_requested.emit(size_category - 1, fragment_health, global_position, linear_velocity)


# Measure how fast the bodies move relative to each other. Opposing drift
# produces a harder impact, and even a slow contact deals the minimum damage.
func get_impact_damage(other_velocity: Vector2) -> int:
	var relative_speed := (linear_velocity - other_velocity).length()
	return maxi(
			minimum_contact_damage,
			int(round(relative_speed * damage_per_speed))
	)


func _play_explosion() -> void:
	explosion.reparent(get_parent(), true)
	explosion.scale *= size_multiplier
	explosion.finished.connect(explosion.queue_free)
	explosion.emitting = true


func _on_destroyed() -> void:
	_play_explosion.call_deferred()


# Apply contact damage to a character body that can take damage. The ship
# also checks its slide collisions and uses a brief window to reject repeat hits.
func _on_body_entered(body: Node) -> void:
	if body is CharacterBody2D and body.has_method("take_damage"):
		if (
				not body.is_in_group("asteroids")
				and not body.is_in_group("halons")
				and not body.is_in_group("crees")
		):
			var impact := get_impact_damage(body.velocity)
			enemy.take_damage(impact, Enemy.Source.CONTACT)
			body.take_damage(impact)
