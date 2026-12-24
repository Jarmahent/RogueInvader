class_name Drift
extends RefCounted
## Shared arena rules for freely drifting bodies and pickups.

const MIN_SPEED := 40.0
const MAX_SPEED := 300.0
const DESPAWN_DELAY := 5.0


static func velocity(min_speed: float, max_speed: float) -> Vector2:
	return Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(min_speed, max_speed)


# Use the actual camera transform even while zoom and position are changing.
static func camera_world_rect(node: Node2D) -> Rect2:
	return node.get_canvas_transform().affine_inverse() * node.get_viewport_rect()


static func offscreen_time(body: Node2D, margin: float, previous: float, delta: float) -> float:
	if camera_world_rect(body).grow(margin).has_point(body.global_position):
		return 0.0
	return previous + delta
