extends Node2D
# The Game scene runs the asteroid spawn loop for the current run.

signal gold_changed(total: int)
signal stage_progress_changed(current: int, target: int)
signal stage_completed(stage_number: int)
signal xp_changed(current: int, target: int)

# The Inspector supplies the asteroid scene and sets the timing and cap.
@export var asteroid_scene: PackedScene
@export var spawn_delay: float = 1.0
@export var max_asteroids: int = 5
@export var spawn_interval: float = 2.0
@export var halon_scene: PackedScene
@export var halon_spawn_delay: float = 4.0
@export var halon_spawn_interval: float = 8.0
@export var max_halons: int = 8

var gold: int = 0
var asteroids_destroyed: int = 0
var xp: int = 0
var player_level: int = 1
var xp_to_next_level: int = 5
var pending_upgrades: int = 0
var elapsed_time: float = 0.0

@onready var market = $Market


# Wait before the first spawn, then check at each spawn interval.
# Passing false to both timers freezes their countdowns during pause.
func _ready() -> void:
	market.upgrade_requested.connect(_on_upgrade_requested)
	_spawn_halons()
	await get_tree().create_timer(spawn_delay, false).timeout
	while is_inside_tree():
		var ship := get_node_or_null("Ship")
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


func _process(delta: float) -> void:
	var ship := get_node_or_null("Ship")
	if ship == null or ship.is_queued_for_deletion():
		return
	elapsed_time += delta


func get_difficulty() -> Dictionary:
	var steps := maxi(floori(elapsed_time / 30.0) - 1, 0)

	return {
		"rate": 1.0 + steps * 0.38,
		"velocity": 1.0 + steps * 0.27,
		"cap": 30 + steps * 10,
	}


func get_camera_world_rect() -> Rect2:
	var screen_to_world := get_canvas_transform().affine_inverse()
	return screen_to_world * get_viewport_rect()


# Choose a point in the opposite screen quadrant based on the ship's position.
func spawn_asteroid() -> void:
	var ship := get_node_or_null("Ship")
	if ship == null or ship.is_queued_for_deletion():
		return

	var size_multiplier := randf_range(0.5, 2.0)
	var asteroid_radius := 30.0 * size_multiplier

	var spawn_rect := get_camera_world_rect().grow(
			-asteroid_radius - 20.0
	)


	if spawn_rect.size.x <= 0.0 or spawn_rect.size.y <= 0.0:
		return

	var spawn_position := Vector2.ZERO
	var found_position := false

	for attempt in range(20):
		var candidate := Vector2(
				randf_range(spawn_rect.position.x, spawn_rect.end.x),
				randf_range(spawn_rect.position.y, spawn_rect.end.y)
		)

		if candidate.distance_to(ship.global_position) >= (
				180.0 + asteroid_radius
		):
			spawn_position = candidate
			found_position = true
			break

	if not found_position:
		return
		
	var asteroid = asteroid_scene.instantiate()
	asteroid.size_multiplier = size_multiplier

	var difficulty := get_difficulty()
	var velocity_multiplier := float(difficulty["velocity"])

	asteroid.min_drift_speed *= velocity_multiplier
	asteroid.max_drift_speed *= velocity_multiplier

	asteroid.position = to_local(spawn_position)
	asteroid.collision_layer = 2
	asteroid.collision_mask = 3
	asteroid.add_to_group("asteroids")
	asteroid.ship_position = ship.global_position

	asteroid.get_node("Enemy").xp_awarded.connect(_on_xp_awarded)
	asteroid.get_node("Enemy").destroyed.connect(_on_asteroid_destroyed)

	add_child(asteroid)


func spawn_halon() -> void:
	var ship := get_node_or_null("Ship")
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
		halon.get_node("Enemy").xp_awarded.connect(_on_xp_awarded)
		add_child(halon)
		return


func _spawn_halons() -> void:
	await get_tree().create_timer(halon_spawn_delay, false).timeout
	while is_inside_tree():
		var ship := get_node_or_null("Ship")
		if ship == null or ship.is_queued_for_deletion():
			return

		if get_tree().get_nodes_in_group("halons").size() < max_halons:
			spawn_halon()

		# Scale both spawn intervals by the same difficulty multiplier.
		var interval := halon_spawn_interval / float(get_difficulty()["rate"])
		await get_tree().create_timer(interval, false).timeout


func _open_market() -> void:
	if pending_upgrades <= 0 or market.visible:
		return

	var ship := get_node_or_null("Ship")
	if ship == null or ship.is_queued_for_deletion():
		return

	$PauseMenu.market_open = true
	get_tree().paused = true
	market.refresh_choices()
	market.show()


func _on_xp_awarded(amount: int) -> void:
	var ship := get_node_or_null("Ship")
	if ship == null or ship.is_queued_for_deletion():
		return
	xp += amount
	xp_changed.emit(xp, xp_to_next_level)

	if amount <= 0:
		return

	xp += amount

	while xp >= xp_to_next_level:
		xp -= xp_to_next_level
		player_level += 1
		pending_upgrades += 1
		xp_to_next_level += 5

		print("Reached level %d!" % player_level)
	xp_changed.emit(xp, xp_to_next_level)
	if pending_upgrades > 0:
		_open_market.call_deferred()


func _on_asteroid_destroyed() -> void:
	asteroids_destroyed += 1


func _on_upgrade_requested(upgrade_id: String) -> void:
	if pending_upgrades <= 0 or not market.visible:
		return

	var ship := get_node_or_null("Ship")
	if ship == null or ship.is_queued_for_deletion():
		return

	match upgrade_id:
		"health":
			ship.upgrade_health(10)
		"damage":
			ship.bullet_damage += 4
		"speed":
			ship.bullet_speed += 100
		"max_stamina":
			ship.upgrade_stamina(10)
		_:
			return

	pending_upgrades -= 1
	market.hide()

	if pending_upgrades > 0:
		_open_market.call_deferred()
	else:
		$PauseMenu.market_open = false
		get_tree().paused = false
