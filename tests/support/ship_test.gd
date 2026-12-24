extends "res://tests/support/test_case.gd"

var world: Node2D
var ship
var items: RunItems


func before_each() -> void:
	super.before_each()
	ship = load("res://entities/player/player.tscn").instantiate()
	world = add_child_autofree(Node2D.new())
	world.add_child(ship)
	items = ship.items


func fire(kind := "normal"):
	ship.activate_temporary_weapon(kind)
	ship.shoot()
	return world.get_child(-1)
