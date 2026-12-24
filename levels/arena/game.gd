extends Node2D
# The Game scene runs the asteroid spawn loop for the current run.

signal gold_changed(total: int)
signal stage_progress_changed(current: int, target: int)
signal stage_completed(stage_number: int)
signal xp_changed(current: int, target: int)

const ASTEROID_SCRIPT = preload("res://entities/asteroid/asteroid.gd")
const SATELLITE_SCENE := preload("res://entities/satellite/satellite.tscn")
const HEALTH_PICKUP_SCENE := preload("res://entities/health_pickup/health_pickup.tscn")
const RETRO_VIEWPORT_SCRIPT = preload("res://levels/arena/retro_viewport.gd")
const MIN_ZOOM := 0.7
const MAX_ZOOM := 1.0
const ZOOM_STEP := 0.05
const ZOOM_SPEED := 1.5

# The Inspector supplies the asteroid scene and sets the timing and cap.
@export var asteroid_scene: PackedScene
@export var spawn_delay: float = 1.0
@export var max_asteroids: int = 5
@export var spawn_interval: float = 2.0
@export var halon_scene: PackedScene
@export var halon_spawn_delay: float = 4.0
@export var halon_spawn_interval: float = 8.0
@export var max_halons: int = 8
@export var cree_scene: PackedScene
@export var cree_spawn_delay: float = 15.0
@export var cree_spawn_interval: float = 12.0
@export var max_crees: int = 3
@export_range(0.1, 600.0, 0.1) var satellite_interval: float = 10.0
@export_range(0.1, 600.0, 0.1) var health_pickup_interval: float = 30.0
@export var pickup_speed: float = 150.0

var gold: int = 0
var asteroids_destroyed: int = 0
var xp: int = 0
var player_level: int = 1
var xp_to_next_level: int = 5
var pending_upgrades: int = 0
var elapsed_time: float = 0.0
var total_damage_dealt: int = 0
var total_xp_received: int = 0
var total_enemies_killed: int = 0
var run_finished: bool = false
var projectile_speed_upgrades: int = 0
var stamina_upgrades: int = 0
var world: Node2D
var _target_zoom := MAX_ZOOM

@onready var market = $Market
@onready var sound_effects = $SoundEffects


# Wait before the first spawn, then check at each spawn interval.
# Passing false to both timers freezes their countdowns during pause.
func _ready() -> void:
	_setup_retro_world()
	market.upgrade_requested.connect(_on_upgrade_requested)
	var player_ship = get_ship()
	player_ship.health_changed.connect(_on_player_health_changed)
	player_ship.dash_started.connect(sound_effects.play_dash)
	player_ship.shot_fired.connect(sound_effects.play_player_shot)
	player_ship.damage_received.connect(sound_effects.play_player_hit)
	player_ship.health_restored.connect(sound_effects.play_health_pickup)
	DebugSettings.changed.connect(_on_debug_setting_changed)
	player_ship.set_debug_god_mode(DebugSettings.god_mode)
	player_ship.set_debug_infinite_stamina(DebugSettings.infinite_stamina)
	_spawn_halons()
	_spawn_crees()
	_spawn_pickups(satellite_interval, spawn_satellite)
	_spawn_pickups(health_pickup_interval, spawn_health_pickup)
	await get_tree().create_timer(spawn_delay, false).timeout
	while is_inside_tree():
		var ship := get_ship()
		if ship == null or ship.is_queued_for_deletion():
			return

		var difficulty := get_difficulty()
		var asteroid_count := (
				get_tree().get_nodes_in_group("asteroids").size()
		)
		var asteroid_cap := int(difficulty["cap"])

		if asteroid_count < asteroid_cap:
			spawn_asteroid()

		var interval := (
				spawn_interval / float(difficulty["rate"])
		)

		await get_tree().create_timer(interval, false).timeout


func _input(event: InputEvent) -> void:
	if run_finished or not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return

	var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
	var amount: float = event.factor if event.factor > 0.0 else 1.0
	_target_zoom = clampf(_target_zoom + direction * ZOOM_STEP * amount, MIN_ZOOM, MAX_ZOOM)
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if run_finished:
		return
	var ship := get_ship()
	if ship == null or ship.is_queued_for_deletion():
		return
	elapsed_time += delta
	var camera: Camera2D = ship.camera
	var target := Vector2.ONE * _target_zoom
	if camera.zoom != target:
		camera.zoom = Vector2.ONE * move_toward(camera.zoom.x, target.x, ZOOM_SPEED * delta)


func get_difficulty() -> Dictionary:
	var steps := maxi(floori(elapsed_time / 30.0) - 1, 0)

	return {
		"rate": 1.0 + steps * 0.38,
		"cap": 30 + steps * 10,
	}


func get_camera_world_rect() -> Rect2:
	return Drift.camera_world_rect(world)


func get_ship() -> Node:
	return world.get_node_or_null("Ship")


func adjust_debug_stat(stat: String, direction: int) -> void:
	if not DebugSettings.adjust_stats or direction not in [-1, 1]:
		return
	var ship = get_ship()
	if ship == null or ship.is_queued_for_deletion() or ship.health <= 0:
		return
	match stat:
		"health":
			ship.adjust_debug_health(direction * 10)
		"projectile_speed":
			ship.bullet_speed = maxf(ship.bullet_speed + direction * 100.0, 1.0)
		"projectile_damage":
			ship.bullet_damage = maxi(ship.bullet_damage + direction * 4, 1)
		"stamina":
			ship.adjust_debug_stamina(direction * 10.0)


func _on_debug_setting_changed(option: String, enabled: bool) -> void:
	var ship = get_ship()
	if ship == null or ship.is_queued_for_deletion():
		return
	match option:
		"god_mode":
			ship.set_debug_god_mode(enabled)
		"infinite_stamina":
			ship.set_debug_infinite_stamina(enabled)


func _setup_retro_world() -> void:
	var render_container := RETRO_VIEWPORT_SCRIPT.new()
	render_container.name = "RetroViewport"
	add_child(render_container)
	world = render_container.world
	$Ship.reparent(world)
	$Starfield.reparent(world)


func spawn_asteroid() -> void:
	var ship := get_ship()
	if ship == null or ship.is_queued_for_deletion():
		return

	var size_category := randi_range(
			ASTEROID_SCRIPT.SizeCategory.TINY,
			ASTEROID_SCRIPT.SizeCategory.LARGE
	)
	var size_multiplier: float = ASTEROID_SCRIPT.SIZE_MULTIPLIERS[size_category]
	var asteroid_radius := 30.0 * size_multiplier

	var spawn_position := _drift_spawn_position(ship.global_position, asteroid_radius)
	if spawn_position.is_finite():
		_create_asteroid(size_category, spawn_position)


func _drift_spawn_position(ship_position: Vector2, radius: float) -> Vector2:
	var spawn_rect := get_camera_world_rect().grow(-radius - 20.0)
	if spawn_rect.size.x <= 0.0 or spawn_rect.size.y <= 0.0:
		return Vector2.INF

	for attempt in range(20):
		var candidate := Vector2(
				randf_range(spawn_rect.position.x, spawn_rect.end.x),
				randf_range(spawn_rect.position.y, spawn_rect.end.y)
		)

		if candidate.distance_to(ship_position) >= 180.0 + radius:
			return candidate
	return Vector2.INF


# Each supply type has its own clock, independent of asteroid difficulty.
func _spawn_pickups(interval: float, spawn: Callable) -> void:
	while is_inside_tree() and not run_finished:
		var delay := interval * randf_range(0.75, 1.25)
		await get_tree().create_timer(delay, false).timeout
		spawn.call()


func spawn_satellite() -> void:
	_spawn_pickup(SATELLITE_SCENE)


func spawn_health_pickup() -> void:
	_spawn_pickup(HEALTH_PICKUP_SCENE)


func _spawn_pickup(scene: PackedScene) -> void:
	var ship := get_ship()
	if run_finished or ship == null or ship.is_queued_for_deletion() or ship.health <= 0:
		return
	var spawn_position := _drift_spawn_position(ship.global_position, FloatingPickup.RADIUS)
	if not spawn_position.is_finite():
		return
	var pickup := scene.instantiate() as FloatingPickup
	pickup.ship = ship
	pickup.position = world.to_local(spawn_position)
	pickup.velocity = Vector2.from_angle(randf_range(0.0, TAU)) * pickup_speed
	world.add_child(pickup)


func _create_asteroid(
		size_category: int,
		spawn_position: Vector2,
		inherited_max_health: int = 0,
		fragment_velocity: Vector2 = Vector2.ZERO
) -> void:
	var asteroid = asteroid_scene.instantiate()
	asteroid.size_category = size_category
	asteroid.inherited_max_health = inherited_max_health

	asteroid.position = to_local(spawn_position)
	asteroid.collision_layer = 2
	asteroid.collision_mask = 3
	asteroid.add_to_group("asteroids")

	_register_enemy(asteroid)
	asteroid.get_node("Enemy").destroyed.connect(_on_asteroid_destroyed)
	asteroid.split_requested.connect(_on_asteroid_split_requested)

	world.add_child(asteroid)
	if fragment_velocity != Vector2.ZERO:
		asteroid.linear_velocity = fragment_velocity


func _on_asteroid_split_requested(
		category: int,
		max_health: int,
		world_position: Vector2,
		parent_velocity: Vector2
) -> void:
	# Physics callbacks cannot safely add collision bodies while the world is locked.
	_spawn_asteroid_fragments.call_deferred(category, max_health, world_position, parent_velocity)


func _spawn_asteroid_fragments(
		category: int,
		max_health: int,
		world_position: Vector2,
		parent_velocity: Vector2
) -> void:
	var direction := parent_velocity.normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT.rotated(randf_range(0.0, TAU))

	var separation := direction.rotated(PI / 2.0)
	var radius: float = 30.0 * ASTEROID_SCRIPT.SIZE_MULTIPLIERS[category]
	var separation_speed := maxf(parent_velocity.length() * 0.5, 80.0)

	for side in [-1.0, 1.0]:
		var offset: Vector2 = separation * side
		var fragment_position := world_position + offset * (radius + 2.0)
		var fragment_velocity := parent_velocity + offset * separation_speed
		_create_asteroid(category, fragment_position, max_health, fragment_velocity)


func spawn_halon() -> void:
	var ship := get_ship()
	if halon_scene == null or ship == null or ship.is_queued_for_deletion():
		return

	# Keep the whole 40-pixel body on screen and away from the ship.
	var spawn_rect := get_camera_world_rect().grow(-40.0)
	if spawn_rect.size.x <= 0.0 or spawn_rect.size.y <= 0.0:
		return

	for attempt in range(20):
		var candidate := Vector2(
				randf_range(spawn_rect.position.x, spawn_rect.end.x),
				randf_range(spawn_rect.position.y, spawn_rect.end.y)
		)
		if candidate.distance_to(ship.global_position) < 200.0:
			continue

		var halon = halon_scene.instantiate()
		halon.position = to_local(candidate)
		halon.ship = ship
		_register_enemy(halon)
		world.add_child(halon)
		return


func _spawn_halons() -> void:
	await get_tree().create_timer(halon_spawn_delay, false).timeout
	while is_inside_tree():
		var ship := get_ship()
		if ship == null or ship.is_queued_for_deletion():
			return

		if get_tree().get_nodes_in_group("halons").size() < max_halons:
			spawn_halon()

		# Scale both spawn intervals by the same difficulty multiplier.
		var interval := halon_spawn_interval / float(get_difficulty()["rate"])
		await get_tree().create_timer(interval, false).timeout


func spawn_cree() -> void:
	var ship := get_ship()
	if cree_scene == null or ship == null or ship.is_queued_for_deletion() or ship.health <= 0:
		return

	var direction := Vector2.RIGHT.rotated(randf_range(0.0, TAU))
	var spawn_position: Vector2 = ship.global_position + direction * (ship.cree_outer_range + 60.0)
	var cree = cree_scene.instantiate()
	cree.position = to_local(spawn_position)
	cree.ship = ship
	cree.shot_fired.connect(sound_effects.play_enemy_shot)
	_register_enemy(cree)
	world.add_child(cree)


func _spawn_crees() -> void:
	# Gameplay timers stop while paused; the first-spawn delay is shorter for testing.
	await get_tree().create_timer(cree_spawn_delay, false).timeout
	while is_inside_tree():
		var ship := get_ship()
		if ship == null or ship.is_queued_for_deletion() or ship.health <= 0:
			return

		if get_tree().get_nodes_in_group("crees").size() < max_crees:
			spawn_cree()

		await get_tree().create_timer(cree_spawn_interval, false).timeout


func _register_enemy(body: Node) -> void:
	body.add_to_group("enemies")
	var enemy: Enemy = body.get_node("Enemy")
	var ship := get_ship()
	if ship != null:
		enemy.player_items = ship.items
	enemy.damage_taken.connect(_on_enemy_damaged)
	enemy.destroyed.connect(_on_enemy_destroyed)
	enemy.xp_awarded.connect(_on_xp_awarded)


func _open_market() -> void:
	if run_finished or pending_upgrades <= 0 or market.visible:
		return

	var ship := get_ship()
	if ship == null or ship.is_queued_for_deletion():
		return

	$PauseMenu.market_open = true
	get_tree().paused = true
	market.refresh_choices()
	market.show()


func _on_xp_awarded(amount: int) -> void:
	var ship := get_ship()
	if run_finished or ship == null or ship.is_queued_for_deletion():
		return
	if DebugSettings.level_on_kill:
		total_xp_received += maxi(amount, 0)
		player_level += 1
		pending_upgrades += 1
		xp_to_next_level += 5
		xp_changed.emit(xp, xp_to_next_level)
		_open_market.call_deferred()
		return
	xp += amount
	total_xp_received += amount
	xp_changed.emit(xp, xp_to_next_level)

	if amount <= 0:
		return

	xp += amount
	total_xp_received += amount

	while xp >= xp_to_next_level:
		xp -= xp_to_next_level
		player_level += 1
		pending_upgrades += 1
		xp_to_next_level += 5

		print("Reached level %d!" % player_level)
	xp_changed.emit(xp, xp_to_next_level)
	if pending_upgrades > 0:
		_open_market.call_deferred()


func _on_player_health_changed(current_health: int, _maximum_health: int) -> void:
	if current_health <= 0:
		run_finished = true
		sound_effects.play_explosion()


func _on_enemy_damaged(amount: int) -> void:
	if not run_finished:
		total_damage_dealt += amount


func _on_enemy_destroyed() -> void:
	sound_effects.play_explosion()
	if not run_finished:
		total_enemies_killed += 1


func _on_asteroid_destroyed() -> void:
	asteroids_destroyed += 1


func _on_upgrade_requested(upgrade_id: String) -> void:
	if pending_upgrades <= 0 or not market.visible:
		return

	var ship := get_ship()
	if ship == null or ship.is_queued_for_deletion():
		return

	match upgrade_id:
		"health":
			ship.upgrade_health(10)
		"damage":
			ship.bullet_damage += 4
		"speed":
			ship.bullet_speed += 100
			projectile_speed_upgrades += 1
		"max_stamina":
			ship.upgrade_stamina(10)
			stamina_upgrades += 1
		"weapon_explosive":
			ship.activate_temporary_weapon("explosive")
		"weapon_poison":
			ship.activate_temporary_weapon("poison")
		"weapon_shotgun":
			ship.activate_temporary_weapon("shotgun")
		_:
			return

	sound_effects.play_upgrade()
	pending_upgrades -= 1
	market.hide()

	if pending_upgrades > 0:
		_open_market.call_deferred()
	else:
		$PauseMenu.market_open = false
		get_tree().paused = false
