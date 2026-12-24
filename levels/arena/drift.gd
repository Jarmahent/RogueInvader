class_name Drift
extends RefCounted
## Shared arena rules for freely drifting bodies and pickups.

const MIN_SPEED := 40.0
const MAX_SPEED := 300.0
const DESPAWN_DELAY := 5.0


static func velocity(min_speed: float, max_speed: float) -> Vector2:
	return Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(min_speed, max_speed)


static func offscreen_time(body: Node2D, margin: float, previous: float, delta: float) -> float:
	var screen_to_world := body.get_canvas_transform().affine_inverse()
	var visible_rect: Rect2 = screen_to_world * body.get_viewport_rect()
	if visible_rect.grow(margin).has_point(body.global_position):
		return 0.0
	return previous + delta
