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
uniform float crack_glow : hint_range(0.0, 2.0) = 0.55;
uniform float rib_edge : hint_range(0.0, 0.95) = 0.55; // where the dark line between two ribs starts
uniform float smear : hint_range(0.0, 0.02) = 0.006; // how far the view behind is drawn out up and down
uniform float rib_dark : hint_range(0.0, 1.0) = 0.60;
uniform float rib_light : hint_range(0.0, 1.0) = 0.35;
uniform float rib_uneven : hint_range(0.0, 0.6) = 0.30; // how much one rib differs from the next
uniform vec3 seen_tint = vec3(1.0); // colour of the view behind the pane
uniform sampler2D crack_map : hint_default_black, filter_linear_mipmap_anisotropic; // R crack line, G broken hole, B distance from the hole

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
			c += textureLod(screen_tex, clamp(uv + vec2(0.0, float(k) * smear * eff), vec2(0.001), vec2(0.999)), lod).rgb;
		}
		float g = 1.0 - rib_dark * eff * smoothstep(rib_edge, 1.0, abs(q)); // dark line between two ribs
		g += rib_light * eff * exp(-pow((q + 0.45) * 4.0, 2.0)); // light on one side of each rib
		g *= 1.0 - rib_uneven * 0.5 + rib_uneven * rib_random(floor(pp)); // pressed glass is never quite even
		seen += c * 0.2 * g;
		shade += g;
	}
	seen *= 0.25 * seen_tint;
	shade *= 0.25;

	// crack: grows outwards from the hole as crack_amount rises, inside the hole there is no glass
	vec3 cm = texture(crack_map, UV).rgb;
	float grown = smoothstep(crack_amount + 0.02, crack_amount - 0.10, cm.b) * step(0.001, crack_amount);
	float crack = cm.r * grown;
	float hole = cm.g * smoothstep(0.05, 0.25, crack_amount);
	seen = mix(seen, textureLod(screen_tex, SCREEN_UV, 0.0).rgb * 0.80, hole);

	vec3 frost = mix(vec3(0.71), glass_tint.rgb, 0.45);
	float glass = 1.0 - hole;
	ALBEDO = mix(frost * tint_strength * 0.42 * shade * glass, crack_color.rgb, crack * 0.75);
	BACKLIGHT = frost * 0.35 * shade * eff * glass; // light behind glows through the pane
	EMISSION = seen * mix(mix(vec3(0.90), glass_tint.rgb, 0.08), vec3(1.0), hole) * (1.0 - crack) + crack_color.rgb * (crack * crack_glow);
	ROUGHNESS = 0.35;
	SPECULAR = 0.35 * glass;
}
