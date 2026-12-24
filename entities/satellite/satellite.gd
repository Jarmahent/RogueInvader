class_name Satellite
extends FloatingPickup
## Nonblocking supply satellite. Only the player body can claim its single item.

var item_id := ItemCatalog.roll_item()


func _try_collect() -> bool:
	ship.items.collect(item_id)
	return true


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
