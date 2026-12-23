shader_type spatial;
render_mode blend_mix, cull_back, specular_schlick_ggx;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 glass_tint : source_color = vec4(0.388, 0.533, 0.639, 1.0); // #6388A3 icy-slate
uniform vec4 crack_color : source_color = vec4(0.769, 0.047, 0.078, 1.0); // #C40C14 crimson
uniform float tint_strength : hint_range(0.0, 0.7) = 0.24;
uniform float rib_count : hint_range(8.0, 96.0) = 36.0;
uniform float distortion : hint_range(0.0, 0.05) = 0.018;
uniform float blur_px : hint_range(0.0, 6.0) = 2.0;
uniform float optical_clarity : hint_range(0.0, 1.0) = 0.0;
uniform float crack_amount : hint_range(0.0, 1.0) = 0.0;

float segment_dist(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0);
	return length(pa - ba * h);
}

// Branching hairline stress cracks anchored cleanly to the top-right corner (1.0, 0.0)
float corner_crack_mask(vec2 uv, float amount) {
	if (amount <= 0.001) {
		return 0.0;
	}
	float d = 10.0;
	// Main diagonal fracture branches
	d = min(d, segment_dist(uv, vec2(1.0, 0.0), vec2(0.84, 0.14)));
	d = min(d, segment_dist(uv, vec2(0.84, 0.14), vec2(0.76, 0.30)));
	d = min(d, segment_dist(uv, vec2(0.76, 0.30), vec2(0.60, 0.39)));
	// Secondary splinters
	d = min(d, segment_dist(uv, vec2(0.84, 0.14), vec2(0.71, 0.11)));
	d = min(d, segment_dist(uv, vec2(0.71, 0.11), vec2(0.58, 0.17)));
	d = min(d, segment_dist(uv, vec2(0.76, 0.30), vec2(0.85, 0.44)));
	d = min(d, segment_dist(uv, vec2(0.92, 0.07), vec2(0.94, 0.24)));

	float reach = clamp(distance(uv, vec2(1.0, 0.0)) / max(amount * 0.65, 0.001), 0.0, 1.0);
	float reveal = smoothstep(1.0, 0.65, reach);
	float line_alpha = 1.0 - smoothstep(0.0016, 0.0052, d);
	return line_alpha * reveal * clamp(amount * 1.15, 0.0, 1.0);
}

void fragment() {
	float eff = 1.0 - optical_clarity * 0.85;
	// Ribs align to geometry UV.x so they stay physically pinned as the player walks
	float rib_phase = UV.x * rib_count * 6.2831853;
	float wave = sin(rib_phase);
	float ridge = pow(max(0.0, cos(rib_phase * 0.5)), 4.0);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	vec2 px = vec2(1.0 / max(VIEWPORT_SIZE.x, 1.0), 1.0 / max(VIEWPORT_SIZE.y, 1.0));
	vec2 uv_ref = clamp(
		SCREEN_UV + vec2(wave * distortion * eff, 0.0),
		vec2(0.001),
		vec2(0.999)
	);
	vec2 off = vec2(px.x * blur_px * eff, 0.0);

	vec3 col = texture(screen_tex, uv_ref).rgb * 0.4;
	col += texture(screen_tex, clamp(uv_ref + off, vec2(0.001), vec2(0.999))).rgb * 0.3;
	col += texture(screen_tex, clamp(uv_ref - off, vec2(0.001), vec2(0.999))).rgb * 0.3;
	col *= (0.92 + 0.14 * ridge);

	vec3 glass_rgb = mix(col, glass_tint.rgb, tint_strength * 0.85) + glass_tint.rgb * (ridge * 0.14 + fresnel * 0.22) * eff;

	float crack = corner_crack_mask(UV, crack_amount);
	ALBEDO = mix(glass_rgb, crack_color.rgb, crack * 0.85);
	ROUGHNESS = 0.10;
	METALLIC = 0.08;
	EMISSION = glass_tint.rgb * (ridge * 0.10 + fresnel * 0.14) * eff + crack_color.rgb * (crack * 1.4);
	ALPHA = 0.92;
}
