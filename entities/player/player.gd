extends CharacterBody2D
# The player ship handles movement, shooting, and damage. The HUD listens
# for health changes so the ship can stay independent of the UI.

signal health_changed(current_health: int, maximum_health: int)
signal stamina_changed(current_stamina: float, max_stamina: float)
signal dash_started
signal shot_fired
signal damage_received
signal temporary_weapon_changed(weapon: String, time_left: float)

# Exported settings can be tuned in the Inspector. Speed is in pixels per
# second and acceleration is in pixels per second squared.
@export var acceleration: float = 300.0
@export var max_speed: float = 450.0
# Currently unused because the ship snaps directly to the mouse angle.
@export var turn_speed: float = 4.0
@export var damage_protection_duration: float = 0.75
@export var bullet_scene: PackedScene
@export var bullet_speed: float = 650.0
@export var fire_interval: float = 0.2
@export var max_health: int = 10
# Dash duration is in seconds. Boost is extra speed at the start of the dash.
@export var dash_duration: float = 0.15
@export var dash_boost: float = 1000.0
@export var bullet_damage: int = 10

# Cree uses these distances to choose when to retreat or approach.
@export var cree_inner_range: float = 250.0
@export var cree_outer_range: float = 800.0
@export var show_cree_range_debug: bool = true:
	set(value):
		show_cree_range_debug = value
		queue_redraw()

# Stamina
@export var max_stamina: float = 100.0
@export var dash_stamina_cost: float = 25.0
@export var stamina_regen_rate: float = 20.0

# The dash remembers its starting direction and the ship's previous drift.
var dash_time_left: float = 0.0
var dash_direction := Vector2.ZERO
var pre_dash_velocity := Vector2.ZERO
var health: int
var fire_cooldown: float = 0.0
var damage_protection_remaining = 0.0
var stamina: float
var god_mode_active: bool = false
var infinite_stamina_active: bool = false
var health_before_god: int = 0
var max_health_before_god: int = 0
var stamina_before_infinite: float = 0.0
var max_stamina_before_infinite: float = 0.0
var temporary_weapon: String = "normal"
var weapon_time_left: float = 0.0
var mobile_controls_enabled: bool = false
var mobile_touch_index: int = -1
var mobile_touch_start_position := Vector2.ZERO
var mobile_touch_moved: bool = false
var default_camera_zoom := Vector2.ONE

const EXPLOSIVE_FIRE_INTERVAL := 0.42
const POISON_FIRE_INTERVAL := 0.8
const SHOTGUN_FIRE_INTERVAL := 0.14
const MOBILE_TAP_DRAG_THRESHOLD := 18.0
const MOBILE_CAMERA_ZOOM_MULTIPLIER := 1.5

# The Muzzle child marks where bullets appear. @onready resolves it when
# the ship and its children are ready.
@onready var muzzle: Marker2D = $Muzzle
@onready var thruster: CPUParticles2D = $Thruster
@onready var explosion: CPUParticles2D = $Explosion
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	health = max_health
	stamina = max_stamina

	# Treat all collision surfaces as walls, with no floor.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	# Start in the middle of the game window.
	position = Vector2.ZERO
	default_camera_zoom = camera.zoom


func set_mobile_controls_enabled(enabled: bool) -> void:
	mobile_controls_enabled = enabled
	mobile_touch_index = -1
	mobile_touch_moved = false
	if is_node_ready():
		var zoom_multiplier := MOBILE_CAMERA_ZOOM_MULTIPLIER if enabled else 1.0
		camera.zoom = default_camera_zoom * zoom_multiplier


func _input(event: InputEvent) -> void:
	if not mobile_controls_enabled or health <= 0:
		return
	if get_tree().paused:
		mobile_touch_index = -1
		mobile_touch_moved = false
		return

	if event is InputEventScreenTouch:
		_handle_mobile_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_mobile_drag(event as InputEventScreenDrag)


func _handle_mobile_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		if mobile_touch_index != -1:
			return
		mobile_touch_index = touch.index
		mobile_touch_start_position = touch.position
		mobile_touch_moved = false
		return

	if touch.index != mobile_touch_index:
		return
	if not touch.canceled and not mobile_touch_moved:
		_start_dash()
	mobile_touch_index = -1
	mobile_touch_moved = false


func _handle_mobile_drag(drag: InputEventScreenDrag) -> void:
	if drag.index != mobile_touch_index:
		return
	if (
			not mobile_touch_moved
			and drag.position.distance_to(mobile_touch_start_position)
			>= MOBILE_TAP_DRAG_THRESHOLD
	):
		mobile_touch_moved = true

	var viewport_width := maxf(get_viewport_rect().size.x, 1.0)
	global_rotation += drag.relative.x * TAU / viewport_width


# delta is the time in seconds for one physics tick.
func _physics_process(delta: float) -> void:
	if weapon_time_left > 0.0:
		weapon_time_left = maxf(weapon_time_left - delta, 0.0)
		if weapon_time_left == 0.0:
			temporary_weapon = "normal"
			temporary_weapon_changed.emit(temporary_weapon, weapon_time_left)

	if dash_time_left <= 0.0:
		stamina = minf(
				stamina + stamina_regen_rate * delta,
				max_stamina
		)
		stamina_changed.emit(stamina, max_stamina)

	# Count down temporary damage protection without going below zero.
	damage_protection_remaining = maxf(
			damage_protection_remaining - delta,
			0.0
	)

	if not mobile_controls_enabled:
		# Subtract the ship position to get a direction in world space.
		var mouse_direction := get_global_mouse_position() - global_position

		# Keep the last aim when the cursor is on top of the ship. Add 90 degrees
		# because an angle of zero points right while the drawn nose points up.
		if mouse_direction.length_squared() > 0.001:
			global_rotation = mouse_direction.angle() + PI / 2.0

	# A fresh press starts one dash and locks its direction for the burst.
	if Input.is_action_just_pressed("dash"):
		_start_dash()

	var is_thrusting := (
			not mobile_controls_enabled
			and dash_time_left <= 0.0
			and Input.is_action_pressed("thrust")
	)
	thruster.emitting = is_thrusting

	# Add a boost that fades linearly as the timer runs down. The ordinary
	# thrust and speed cap apply only outside the dash.
	if dash_time_left > 0.0:
		var boost_fraction := dash_time_left / dash_duration
		velocity = pre_dash_velocity + dash_direction * dash_boost * boost_fraction
	else:
		if is_thrusting:
			var forward := Vector2.UP.rotated(rotation)
			velocity += forward * acceleration * delta

		velocity = velocity.limit_length(max_speed)

	# Move once using the chosen velocity, then inspect this tick's contacts.
	move_and_slide()

	for index in range(get_slide_collision_count()):
		var collision := get_slide_collision(index)
		var body := collision.get_collider()

		if body is Node and body.is_in_group("asteroids"):
			take_damage(body.get_impact_damage(velocity))
			if health == 0:
				return

	# After the last dash movement, restore the velocity saved at takeoff.
	if dash_time_left > 0.0:
		dash_time_left = maxf(dash_time_left - delta, 0.0)
		if dash_time_left == 0.0:
			velocity = pre_dash_velocity

	# Holding fire repeats shots at the configured interval.
	fire_cooldown = maxf(fire_cooldown - delta, 0.0)

	if (
			(mobile_controls_enabled or Input.is_action_pressed("fire"))
			and fire_cooldown <= 0.0
	):
		shoot()
		fire_cooldown = _get_current_fire_interval()


func _start_dash() -> void:
	if (
			health <= 0
			or dash_time_left > 0.0
			or (not infinite_stamina_active and stamina < dash_stamina_cost)
	):
		return
	if not infinite_stamina_active:
		stamina -= dash_stamina_cost
	stamina_changed.emit(stamina, max_stamina)
	dash_direction = Vector2.UP.rotated(global_rotation)
	pre_dash_velocity = velocity

	if pre_dash_velocity.dot(dash_direction) < 0.0:
		pre_dash_velocity = Vector2.ZERO

	dash_time_left = dash_duration
	dash_started.emit()


# Draw the triangle in local coordinates. Negative Y is the ship's nose.
func _draw() -> void:
	# Only show the ranges in debug builds when the testing option is enabled.
	if show_cree_range_debug and OS.is_debug_build():
		draw_arc(Vector2.ZERO, cree_inner_range, 0.0, TAU, 96, Color(1.0, 0.2, 0.2, 0.25), 1.0, true)
		draw_arc(Vector2.ZERO, cree_outer_range, 0.0, TAU, 128, Color(1.0, 0.2, 0.2, 0.15), 1.0, true)
	var points := PackedVector2Array([
		Vector2(0, -20),
		Vector2(-12, 14),
		Vector2(12, 14),
		Vector2(0, -20),
	])

	draw_colored_polygon(points, Color.BLACK)
	draw_polyline(points, Color.WHITE, 2.0, true)


# Add the bullet to the game scene so it can travel independently of the ship.
func shoot() -> void:
	if bullet_scene == null:
		return

	match temporary_weapon:
		"explosive":
			_fire_bullet(
					global_rotation,
					bullet_speed * 0.55,
					roundi(bullet_damage * 1.5),
					"explosive"
			)
		"poison":
			_fire_bullet(global_rotation, bullet_speed * 0.8, 2, "poison")
		"shotgun":
			for pellet in range(6):
				var spread := deg_to_rad(-22.5 + pellet * 9.0)
				_fire_bullet(
						global_rotation + spread,
						bullet_speed,
						maxi(roundi(bullet_damage * 0.35), 1),
						"shotgun"
				)
		_:
			_fire_bullet(global_rotation, bullet_speed, bullet_damage, "normal")
	shot_fired.emit()


func _fire_bullet(direction: float, speed: float, damage: int, kind: String) -> void:
	var bullet = bullet_scene.instantiate()
	bullet.damage = damage
	bullet.projectile_kind = kind
	if kind == "explosive":
		bullet.scale = Vector2(1.8, 1.8)
		bullet.modulate = Color(1.0, 0.5, 0.12)
	elif kind == "poison":
		bullet.scale = Vector2(1.2, 1.2)
		bullet.modulate = Color(0.32, 0.95, 0.18)
	get_parent().add_child(bullet)
	bullet.global_position = muzzle.global_position
	bullet.global_rotation = direction
	var forward := Vector2.UP.rotated(direction)
	bullet.velocity = velocity + forward * speed


func _get_current_fire_interval() -> float:
	match temporary_weapon:
		"explosive":
			return EXPLOSIVE_FIRE_INTERVAL
		"poison":
			return POISON_FIRE_INTERVAL
		"shotgun":
			return SHOTGUN_FIRE_INTERVAL
		_:
			return fire_interval


func activate_temporary_weapon(weapon: String, duration: float = 30.0) -> void:
	if weapon not in ["explosive", "poison", "shotgun"]:
		return
	temporary_weapon = weapon
	weapon_time_left = duration
	temporary_weapon_changed.emit(temporary_weapon, weapon_time_left)


func upgrade_health(amount: int) -> void:
	if god_mode_active:
		max_health_before_god += amount
		health_before_god += amount
	max_health += amount
	health += amount
	health_changed.emit(health, max_health)


func upgrade_stamina(amount: int) -> void:
	if infinite_stamina_active:
		max_stamina_before_infinite += amount
		stamina_before_infinite = max_stamina_before_infinite
	max_stamina += amount
	stamina = max_stamina
	stamina_changed.emit(stamina, max_stamina)


func set_debug_god_mode(enabled: bool) -> void:
	if god_mode_active == enabled or health <= 0:
		return
	if enabled:
		health_before_god = health
		max_health_before_god = max_health
		max_health = 999999
		health = max_health
	else:
		max_health = max_health_before_god
		health = clampi(health_before_god, 1, max_health)
	god_mode_active = enabled
	health_changed.emit(health, max_health)


func set_debug_infinite_stamina(enabled: bool) -> void:
	if infinite_stamina_active == enabled:
		return
	if enabled:
		stamina_before_infinite = stamina
		max_stamina_before_infinite = max_stamina
		max_stamina = 999999.0
		stamina = max_stamina
	else:
		max_stamina = max_stamina_before_infinite
		stamina = clampf(stamina_before_infinite, 0.0, max_stamina)
	infinite_stamina_active = enabled
	stamina_changed.emit(stamina, max_stamina)


func adjust_debug_health(amount: int) -> void:
	var previous_max := max_health
	max_health = maxi(max_health + amount, 1)
	health = clampi(health + max_health - previous_max, 1, max_health)
	if god_mode_active:
		var previous_normal_max := max_health_before_god
		max_health_before_god = maxi(max_health_before_god + amount, 1)
		health_before_god = clampi(
				health_before_god + max_health_before_god - previous_normal_max,
				1, max_health_before_god
		)
	health_changed.emit(health, max_health)


func adjust_debug_stamina(amount: float) -> void:
	var previous_max := max_stamina
	max_stamina = maxf(max_stamina + amount, 1.0)
	stamina = clampf(stamina + max_stamina - previous_max, 0.0, max_stamina)
	if infinite_stamina_active:
		var previous_normal_max := max_stamina_before_infinite
		max_stamina_before_infinite = maxf(max_stamina_before_infinite + amount, 1.0)
		stamina_before_infinite = clampf(
				stamina_before_infinite + max_stamina_before_infinite - previous_normal_max,
				0.0, max_stamina_before_infinite
		)
	stamina_changed.emit(stamina, max_stamina)


# Ignore hits while protected or dead. The HUD starts its restart delay when
# it receives the final health change.
func take_damage(amount: int) -> void:
	if god_mode_active or health == 0 or damage_protection_remaining > 0.0:
		return
	var previous_health := health
	health = maxi(health - amount, 0)
	damage_protection_remaining = damage_protection_duration
	if health < previous_health:
		damage_received.emit()
	health_changed.emit(health, max_health)

	if health == 0:
		_play_death_animation.call_deferred(camera.get_screen_center_position())


func _play_death_animation(camera_position: Vector2) -> void:
	# Keep the camera and particles alive after the ship is removed.
	explosion.reparent(get_parent(), true)
	camera.reparent(get_parent(), true)
	# The visible camera can lag behind the ship while smoothing is enabled.
	camera.position_smoothing_enabled = false
	camera.global_position = camera_position
	explosion.finished.connect(explosion.queue_free)
	explosion.emitting = true
	queue_free()
