shader_type spatial;
// The pale light that you see in the air in front of a window. It has no edge.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 colour : source_color = vec3(0.45, 0.62, 0.85);
uniform float strong = 0.10;

void fragment() {
	float soft = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.6);
	float far = pow(clamp(1.0 - UV.y, 0.0, 1.0), 2.4) * smoothstep(0.0, 0.04, UV.y);
	ALBEDO = colour;
	ALPHA = strong * soft * far;
}
