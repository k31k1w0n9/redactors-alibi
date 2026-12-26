shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

// Glass of a framed picture. It is clear until crack_amount rises: then red cracks grow outwards from the hole.
uniform vec4 crack_color : source_color = vec4(0.769, 0.047, 0.078, 1.0); // #C40C14 crimson, the same red as the warrant bar
uniform float crack_amount : hint_range(0.0, 1.0) = 0.0;
uniform float crack_glow : hint_range(0.0, 4.0) = 0.9;
uniform float sheen : hint_range(0.0, 0.5) = 0.07; // how milky the whole glass looks
uniform sampler2D crack_map : hint_default_black, filter_linear_mipmap_anisotropic; // R crack line, G broken hole, B distance from the hole

void fragment() {
	vec3 cm = texture(crack_map, UV).rgb;
	float on = step(0.001, crack_amount);
	float reach = crack_amount * 1.15;
	float grown = smoothstep(reach + 0.02, reach - 0.08, cm.b) * on;
	float crack = clamp(cm.r * 1.4, 0.0, 1.0) * grown;
	float hole = cm.g * smoothstep(0.05, 0.25, crack_amount);
	// a soft streak of window light over the glass
	float streak = smoothstep(0.10, 0.0, abs(UV.x + UV.y * 0.55 - 0.62)) * 0.8 + smoothstep(0.05, 0.0, abs(UV.x + UV.y * 0.55 - 0.86)) * 0.5;
	ALBEDO = mix(vec3(0.55, 0.68, 0.78), crack_color.rgb, crack);
	EMISSION = crack_color.rgb * crack * crack_glow;
	ALPHA = clamp(max(sheen * (1.0 + streak) * (1.0 - hole), max(crack, hole * 0.85)), 0.0, 1.0);
	ALBEDO *= 1.0 - hole * 0.95;
	ROUGHNESS = 0.25;
	SPECULAR = 0.4 * (1.0 - hole);
}
