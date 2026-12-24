extends "res://tests/support/test_case.gd"

var game
var ship
var items: RunItems


func before_each() -> void:
	super.before_each()
	game = load("res://levels/arena/game.tscn").instantiate()
	configure_spawns()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child_autoqfree(game)
	ship = game.get_ship()
	items = ship.items
	# Let the retro viewport and camera settle before using world coordinates.
	await ticks(3)


func configure_spawns() -> void:
	# Most cases create only the objects under test. Simulations use the real timers.
	game.spawn_delay = 500.0
	game.halon_spawn_delay = 500.0
	game.cree_spawn_delay = 500.0
	game.satellite_interval = 500.0
	game.health_pickup_interval = 500.0


func after_each() -> void:
	super.after_each()
	DebugSettings.set_option("level_on_kill", false)


func target(at: Vector2):
	var body = game.halon_scene.instantiate()
	body.ship = ship
	body.position = at
	body.speed = 0.0
	game._register_enemy(body)
	game.world.add_child(body)
	body.enemy.set_max_health(200)
	return body


func shot(kind := "normal"):
	ship._fire_bullet(0.0, 0.0, 10, kind)
	return game.world.get_child(-1)


func first(group: StringName):
	return get_tree().get_first_node_in_group(group)
