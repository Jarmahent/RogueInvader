@abstract
class_name FloatingPickup
extends Area2D
## Shared drift, cleanup and ship-only contact for nonblocking supplies.

const RADIUS := 19.0

var ship: CharacterBody2D
var velocity := Vector2.ZERO
var _time_offscreen := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	_time_offscreen = Drift.offscreen_time(self, RADIUS, _time_offscreen, delta)
	if _time_offscreen >= Drift.DESPAWN_DELAY:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion() or body != ship or body.is_queued_for_deletion():
		return
	if ship.health > 0 and _try_collect():
		queue_free()


@abstract func _try_collect() -> bool
