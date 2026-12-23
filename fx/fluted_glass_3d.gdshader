shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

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

float rib_random(float n) {
	return fract(sin(n * 91.17) * 4373.5);
}

// Frosted ribbed glass. UV.x runs across the ribs, so they stay pinned to the pane as the player walks.
// Each pixel averages 4 points across a rib, so far ribs do not shimmer.
void fragment() {
	float eff = 1.0 - optical_clarity * 0.85;
	float p = UV.x * rib_count;
	float fw = clamp(fwidth(p), 0.001, 1.5);
	vec2 across = normalize(vec2(dFdx(UV.x), -dFdy(UV.x)) + vec2(0.000001));
	float lod = clamp(blur_px * 1.3, 0.0, 6.0) * eff;
	vec3 seen = vec3(0.0);
	float shade = 0.0;
	for (int i = 0; i < 4; i++) {
		float pp = p + (float(i) - 1.5) * 0.25 * fw;
		float q = fract(pp) * 2.0 - 1.0; // -1..1 over one rib
		vec2 uv = SCREEN_UV + across * q * abs(q) * distortion * eff;
		vec3 c = vec3(0.0);
		for (int k = -2; k <= 2; k++) {
			c += textureLod(screen_tex, clamp(uv + vec2(0.0, float(k) * 0.006 * eff), vec2(0.001), vec2(0.999)), lod).rgb;
		}
		float g = 1.0 - 0.60 * eff * smoothstep(0.55, 1.0, abs(q)); // dark line between two ribs
		g += 0.35 * eff * exp(-pow((q + 0.45) * 4.0, 2.0)); // light on one side of each rib
		g *= 0.85 + 0.30 * rib_random(floor(pp)); // pressed glass is never quite even
		seen += c * 0.2 * g;
		shade += g;
	}
	seen *= 0.25;
	shade *= 0.25;

	vec3 frost = mix(vec3(0.71), glass_tint.rgb, 0.45);
	float crack = corner_crack_mask(UV, crack_amount);
	ALBEDO = mix(frost * tint_strength * 0.42 * shade, crack_color.rgb, crack * 0.85);
	BACKLIGHT = frost * 0.35 * shade * eff; // corridor light glows through the pane
	EMISSION = seen * mix(vec3(0.90), glass_tint.rgb, 0.08) * (1.0 - crack) + crack_color.rgb * (crack * 0.9);
	ROUGHNESS = 0.35;
	SPECULAR = 0.35;
}
