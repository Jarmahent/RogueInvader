class_name Satellite
extends Area2D
## Nonblocking supply satellite. Only the player body can claim its single item.

const RADIUS := 19.0

var ship: CharacterBody2D
var velocity := Vector2.ZERO
var item_id: StringName
var _time_offscreen := 0.0


func _ready() -> void:
	item_id = ItemCatalog.roll_item()
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	_time_offscreen = Drift.offscreen_time(self, RADIUS, _time_offscreen, delta)
	if _time_offscreen >= Drift.DESPAWN_DELAY:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion() or body != ship or body.is_queued_for_deletion():
		return
	if ship.health <= 0:
		return
	queue_free()
	ship.items.collect(item_id)


func _draw() -> void:
	# A 38 px silhouette with two blue solar arrays and a gold antenna.
	var frame := Color("#c2d1ee")
	var gold := Color("#ffca69")
	draw_rect(Rect2(-17, -1, 34, 3), gold)
	for x in [-19, 7]:
		draw_rect(Rect2(x, -5, 12, 11), frame)
		for col in 3:
			for row in 2:
				var cell := Rect2(x + 1 + col * 3.5, -4 + row * 5, 2.5, 4)
				draw_rect(cell, Color("#376bc4") if row == 0 else Color("#214590"))
	draw_rect(Rect2(-5, -7, 10, 15), frame)
	draw_rect(Rect2(-4, 3, 8, 4), Color("#7187ac"))
	draw_rect(Rect2(-6, -7, 12, 4), gold)
	draw_rect(Rect2(-4, -8, 8, 3), Color("#fff2bc"))
	draw_rect(Rect2(-1, -12, 2, 7), frame)
	draw_rect(Rect2(-2, -13, 4, 3), gold)
	draw_rect(Rect2(-2, -1, 4, 3), Color("#213152"))
	draw_rect(Rect2(-1, -1, 2, 2), Color("#83ffda"))
