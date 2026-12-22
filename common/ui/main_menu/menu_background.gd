extends Control
## Draws decorative asteroids without gameplay physics or health bars.

const ASTEROID_COUNT := 18
var shape := PackedVector2Array([
	Vector2(0.0, -1.0),
	Vector2(0.73, -0.67),
	Vector2(1.0, 0.07),
	Vector2(0.6, 0.8),
	Vector2(-0.17, 1.0),
	Vector2(-0.83, 0.5),
	Vector2(-0.93, -0.4),
	Vector2(-0.4, -0.87),
])

var asteroids: Array[Dictionary] = []


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.randomize()
	var bounds := get_viewport_rect().size
	for index in range(ASTEROID_COUNT):
		var angle := random.randf_range(0.0, TAU)
		asteroids.append({
			"position": Vector2(random.randf_range(0.0, bounds.x), random.randf_range(0.0, bounds.y)),
			"velocity": Vector2.from_angle(angle) * random.randf_range(8.0, 24.0),
			"radius": random.randf_range(18.0, 57.0),
			"rotation": random.randf_range(0.0, TAU),
			"spin": random.randf_range(-0.13, 0.13),
			"brightness": random.randf_range(0.2, 0.42),
		})


func _process(delta: float) -> void:
	for asteroid in asteroids:
		var point: Vector2 = asteroid["position"] + asteroid["velocity"] * delta
		var margin: float = asteroid["radius"] + 5.0
		if point.x < -margin:
			point.x = size.x + margin
		elif point.x > size.x + margin:
			point.x = -margin
		if point.y < -margin:
			point.y = size.y + margin
		elif point.y > size.y + margin:
			point.y = -margin
		asteroid["position"] = point
		asteroid["rotation"] += asteroid["spin"] * delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.015, 0.02))
	for asteroid in asteroids:
		var radius: float = asteroid["radius"]
		var points := PackedVector2Array()
		for point in shape:
			points.append(point * radius)
		draw_set_transform(asteroid["position"], asteroid["rotation"])
		draw_colored_polygon(points, Color(0.025, 0.027, 0.035))
		points.append(points[0])
		var brightness: float = asteroid["brightness"]
		draw_polyline(points, Color(brightness, brightness, brightness + 0.02), 2.0, true)
	draw_set_transform(Vector2.ZERO)
