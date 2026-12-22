extends Control
## A scalable block logo with the same white and red treatment as the reference.

const TEXT := "ROGUE INVADER"
const GLYPH_WIDTH := 40.0
const GLYPH_HEIGHT := 54.0
const GAP := 5.0
const SPACE_WIDTH := 24.0

# Each glyph is built from block polygons in a 40-by-54 coordinate space.
var glyphs := {
	"R": [PackedVector2Array([Vector2(0, 0), Vector2(30, 0), Vector2(40, 9), Vector2(40, 25), Vector2(31, 32), Vector2(40, 54), Vector2(26, 54), Vector2(19, 35), Vector2(13, 35), Vector2(13, 54), Vector2(0, 54)]), PackedVector2Array([Vector2(13, 11), Vector2(27, 11), Vector2(27, 24), Vector2(13, 24)])],
	"O": [PackedVector2Array([Vector2(8, 0), Vector2(32, 0), Vector2(40, 8), Vector2(40, 46), Vector2(32, 54), Vector2(8, 54), Vector2(0, 46), Vector2(0, 8)]), PackedVector2Array([Vector2(13, 11), Vector2(27, 11), Vector2(27, 43), Vector2(13, 43)])],
	"G": [PackedVector2Array([Vector2(8, 0), Vector2(32, 0), Vector2(40, 8), Vector2(40, 19), Vector2(27, 19), Vector2(27, 11), Vector2(13, 11), Vector2(13, 43), Vector2(27, 43), Vector2(27, 35), Vector2(21, 35), Vector2(21, 25), Vector2(40, 25), Vector2(40, 46), Vector2(32, 54), Vector2(8, 54), Vector2(0, 46), Vector2(0, 8)])],
	"U": [PackedVector2Array([Vector2(0, 0), Vector2(13, 0), Vector2(13, 43), Vector2(27, 43), Vector2(27, 0), Vector2(40, 0), Vector2(40, 46), Vector2(32, 54), Vector2(8, 54), Vector2(0, 46)])],
	"E": [PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(40, 11), Vector2(13, 11), Vector2(13, 21), Vector2(34, 21), Vector2(34, 32), Vector2(13, 32), Vector2(13, 43), Vector2(40, 43), Vector2(40, 54), Vector2(0, 54)])],
	"I": [PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(40, 11), Vector2(27, 11), Vector2(27, 43), Vector2(40, 43), Vector2(40, 54), Vector2(0, 54), Vector2(0, 43), Vector2(13, 43), Vector2(13, 11), Vector2(0, 11)])],
	"N": [PackedVector2Array([Vector2(0, 0), Vector2(13, 0), Vector2(27, 29), Vector2(27, 0), Vector2(40, 0), Vector2(40, 54), Vector2(27, 54), Vector2(13, 25), Vector2(13, 54), Vector2(0, 54)])],
	"V": [PackedVector2Array([Vector2(0, 0), Vector2(13, 0), Vector2(20, 35), Vector2(27, 0), Vector2(40, 0), Vector2(29, 54), Vector2(11, 54)])],
	"A": [PackedVector2Array([Vector2(11, 0), Vector2(29, 0), Vector2(40, 54), Vector2(27, 54), Vector2(25, 43), Vector2(15, 43), Vector2(13, 54), Vector2(0, 54)]), PackedVector2Array([Vector2(18, 22), Vector2(22, 22), Vector2(24, 33), Vector2(16, 33)])],
	"D": [PackedVector2Array([Vector2(0, 0), Vector2(30, 0), Vector2(40, 10), Vector2(40, 44), Vector2(30, 54), Vector2(0, 54)]), PackedVector2Array([Vector2(13, 11), Vector2(25, 11), Vector2(27, 13), Vector2(27, 41), Vector2(25, 43), Vector2(13, 43)])],
}


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var total_width := 12.0 * (GLYPH_WIDTH + GAP) + SPACE_WIDTH - GAP
	var logo_scale := minf((size.x - 16.0) / (total_width + 6.0), (size.y - 12.0) / (GLYPH_HEIGHT + 6.0))
	if logo_scale <= 0.0:
		return

	var origin := Vector2((size.x - total_width * logo_scale) / 2.0, 4.0)
	var cursor := 0.0
	for character in TEXT:
		if character == " ":
			cursor += SPACE_WIDTH
			continue
		var shapes: Array = glyphs[character]
		var offset := origin + Vector2(cursor * logo_scale, 0.0)
		draw_set_transform(offset, 0.0, Vector2.ONE * logo_scale)
		var shadow := PackedVector2Array()
		for point in shapes[0]:
			shadow.append(point + Vector2(4, 5))
		draw_colored_polygon(shadow, Color(0.85, 0.0, 0.02))
		draw_colored_polygon(shapes[0], Color.WHITE)
		for index in range(1, shapes.size()):
			draw_colored_polygon(shapes[index], Color(0.015, 0.015, 0.02))
		cursor += GLYPH_WIDTH + GAP
	draw_set_transform(Vector2.ZERO)
