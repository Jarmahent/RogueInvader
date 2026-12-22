shader_type canvas_item;

uniform float flash_strength : hint_range(0.0, 1.0) = 0.0;
uniform float danger_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 edge_distance = min(UV, vec2(1.0) - UV);
	float nearest_edge = min(edge_distance.x, edge_distance.y);
	float border = 1.0 - smoothstep(0.0, 0.18, nearest_edge);
	float opacity = clamp(flash_strength + border * danger_strength, 0.0, 1.0);
	COLOR = vec4(1.0, 0.04, 0.04, opacity);
}
