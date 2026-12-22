extends RefCounted
## Shared styling for menu and restart buttons.


static func apply_group(container: Container, button_size: Vector2) -> void:
	for child in container.get_children():
		if child is Button:
			apply_button(child, button_size)


static func apply_button(button: Button, button_size: Vector2) -> void:
	button.custom_minimum_size = button_size
	button.add_theme_font_override("font", make_font())
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(0.38, 0.38, 0.4))
	button.add_theme_stylebox_override(
			"normal", _button_style(Color(0.04, 0.04, 0.05), Color(0.83, 0.83, 0.85))
	)
	button.add_theme_stylebox_override(
			"hover", _button_style(Color(0.45, 0.015, 0.025), Color.WHITE)
	)
	button.add_theme_stylebox_override(
			"pressed", _button_style(Color(0.7, 0.02, 0.03), Color.WHITE)
	)
	button.add_theme_stylebox_override(
			"disabled", _button_style(Color(0.025, 0.025, 0.03), Color(0.22, 0.22, 0.24))
	)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = Color(1.0, 0.2, 0.2)
	focus.set_border_width_all(2)
	focus.expand_margin_left = 4.0
	focus.expand_margin_top = 4.0
	focus.expand_margin_right = 4.0
	focus.expand_margin_bottom = 4.0
	button.add_theme_stylebox_override("focus", focus)


static func make_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Arial Black", "Arial", "sans-serif"])
	font.font_weight = 900
	return font


static func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(2)
	style.shadow_color = Color(0.8, 0.0, 0.02, 0.85)
	style.shadow_size = 2
	style.shadow_offset = Vector2(4, 4)
	return style
