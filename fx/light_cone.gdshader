shader_type spatial;
// The dusty air under the desk lamp: a faint cone, clear near the shade, gone before it reaches the desk.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, ambient_light_disabled;

uniform vec3 tint : source_color = vec3(0.70, 0.82, 0.90);
uniform float strength = 0.10;
uniform float edge = 2.0;

void fragment() {
	float way = clamp(UV.y * 2.0, 0.0, 1.0); // Godot's cylinder uses the upper half of the picture for its side
	float across = pow(clamp(dot(normalize(NORMAL), VIEW), 0.0001, 1.0), edge); // soft where the cone turns away from the eye
	float down = pow(1.0 - way + 0.0001, 1.25) * smoothstep(0.0, 0.05, way);
	ALBEDO = tint * strength * across * down;
	ALPHA = 1.0;
}
