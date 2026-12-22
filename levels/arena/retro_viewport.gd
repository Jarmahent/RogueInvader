extends SubViewportContainer
## Renders the arena at 540 pixels high and scales it to the available display.

const RENDER_HEIGHT := 540

var world_viewport: SubViewport
var world: Node2D


func _init() -> void:
	stretch = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world_viewport = SubViewport.new()
	world_viewport.size_2d_override_stretch = true
	world_viewport.msaa_2d = Viewport.MSAA_DISABLED
	world_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	world_viewport.disable_3d = true
	add_child(world_viewport)
	world = Node2D.new()
	world.name = "World"
	world_viewport.add_child(world)


func _ready() -> void:
	get_viewport().size_changed.connect(_resize_render_target)
	_resize_render_target()


func _resize_render_target() -> void:
	var display_size := get_viewport().get_visible_rect().size
	if display_size.x < 2.0 or display_size.y < 2.0:
		return

	var render_width := maxi(2, roundi(RENDER_HEIGHT * display_size.x / display_size.y))
	var render_size := Vector2(render_width, RENDER_HEIGHT)
	# Stretch makes the child viewport match this control's unscaled size.
	# Its 2D override preserves the original world view and camera coordinates.
	size = render_size
	world_viewport.size_2d_override = Vector2i(display_size)
	scale = display_size / render_size
