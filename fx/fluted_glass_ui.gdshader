shader_type canvas_item;
render_mode blend_mix;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 glass_tint : source_color = vec4(0.388, 0.533, 0.639, 1.0); // #6388A3 icy-slate
uniform vec4 crack_color : source_color = vec4(0.769, 0.047, 0.078, 1.0); // #C40C14 crimson
uniform float tint_strength : hint_range(0.0, 0.7) = 0.26;
uniform float crimson_lens_mix : hint_range(0.0, 1.0) = 0.0; // Case 2+ bait refraction lens tint
uniform float rib_count : hint_range(8.0, 96.0) = 40.0;
uniform float distortion : hint_range(0.0, 0.05) = 0.016;
uniform float blur_px : hint_range(0.0, 6.0) = 2.0;
uniform float optical_clarity : hint_range(0.0, 1.0) = 0.0;
uniform float crack_amount : hint_range(0.0, 1.0) = 0.0;
uniform float pane_alpha : hint_range(0.0, 1.0) = 0.92;

float segment_dist(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0);
	return length(pa - ba * h);
}

float corner_crack_mask(vec2 uv, float amount) {
	if (amount <= 0.001) {
		return 0.0;
	}
	float d = 10.0;
	d = min(d, segment_dist(uv, vec2(1.0, 0.0), vec2(0.86, 0.16)));
	d = min(d, segment_dist(uv, vec2(0.86, 0.16), vec2(0.78, 0.34)));
	d = min(d, segment_dist(uv, vec2(0.78, 0.34), vec2(0.64, 0.44)));
	d = min(d, segment_dist(uv, vec2(0.86, 0.16), vec2(0.74, 0.12)));
	d = min(d, segment_dist(uv, vec2(0.78, 0.34), vec2(0.88, 0.47)));

	float reach = clamp(distance(uv, vec2(1.0, 0.0)) / max(amount * 0.65, 0.001), 0.0, 1.0);
	float reveal = smoothstep(1.0, 0.65, reach);
	return (1.0 - smoothstep(0.0018, 0.0055, d)) * reveal * clamp(amount * 1.15, 0.0, 1.0);
}

void fragment() {
	float eff = 1.0 - optical_clarity * 0.85;
	float wave = sin(SCREEN_UV.x * rib_count * 6.2831853);
	vec2 uv_ref = clamp(
		SCREEN_UV + vec2(wave * distortion * eff, 0.0),
		vec2(0.001),
		vec2(0.999)
	);
	vec2 off = vec2(SCREEN_PIXEL_SIZE.x * blur_px * eff, 0.0);

	vec3 col = texture(screen_tex, uv_ref).rgb * 0.4;
	col += texture(screen_tex, clamp(uv_ref + off, vec2(0.001), vec2(0.999))).rgb * 0.3;
	col += texture(screen_tex, clamp(uv_ref - off, vec2(0.001), vec2(0.999))).rgb * 0.3;

	vec3 active_tint = mix(glass_tint.rgb, crack_color.rgb, crimson_lens_mix * 0.72);
	float rib_spec = smoothstep(0.78, 1.0, abs(cos(SCREEN_UV.x * rib_count * 3.1415926))) * 0.10 * eff;
	vec3 glass_rgb = mix(col, active_tint, tint_strength) + active_tint * rib_spec;

	float crack = corner_crack_mask(UV, crack_amount);
	COLOR = vec4(mix(glass_rgb, crack_color.rgb, crack * 0.92), pane_alpha);
}
