extends GutTest

var original_size: Vector2i


func before_each() -> void:
	original_size = get_tree().root.size
	get_tree().root.size = Vector2i(1280, 720)
	seed(443)


func after_each() -> void:
	get_tree().paused = false
	get_tree().root.size = original_size
	for action in ["fire", "dash", "thrust"]:
		Input.action_release(action)


func ticks(count: int) -> void:
	for tick in count:
		await get_tree().physics_frame
