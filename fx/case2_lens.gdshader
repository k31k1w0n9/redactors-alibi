shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;
// Glass of the redaction lenses (Case 2). Shows what lies below it, and mirrors the round opening of the real lamp,
// worked out from the lamp's place, so the bright spot moves correctly when the camera moves.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.80, 0.90, 0.96, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.25; // 1 = everything below becomes shades of the tint
uniform float ribs : hint_range(0.0, 90.0) = 0.0;
uniform vec4 side_tint : source_color = vec4(0.42, 0.58, 0.66, 1.0);
uniform float rib_shift = 0.010;
uniform float rib_arch = 0.0035;
uniform float rib_gap : hint_range(0.0, 1.0) = 0.85;
uniform float rib_dark : hint_range(0.0, 1.0) = 0.35;
uniform float rib_light : hint_range(0.0, 1.0) = 0.25;
uniform vec4 haze : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec3 lamp_center = vec3(0.0, 0.42, -1.2);
uniform float lamp_radius = 0.149;
uniform float disc_strength = 0.25;
uniform float bulb_strength = 0.8;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float shade = 1.0;
	float q = 0.0;
	float edge = 0.0;
	if (ribs > 0.5) {
		float p = UV.x * ribs;
		float n = floor(p);
		q = fract(p) * 2.0 - 1.0;
		uv.x += q * abs(q) * rib_shift;
		float inner = smoothstep(0.0, 0.14, UV.y) * smoothstep(1.0, 0.86, UV.y);
		uv.y -= (q * q - 0.3) * rib_arch * inner; // round ribs bend every line into a small arch
		edge = smoothstep(0.76, 0.94, abs(q)) * inner;
		shade += rib_light * exp(-pow((q + 0.45) * 5.0, 2.0)) - rib_dark * smoothstep(0.90, 1.0, abs(q)) * step(0.0, q);
	}
	vec3 below = textureLod(screen_tex, uv, 0.0).rgb;
	if (ribs > 0.5) {
		below = mix(below, textureLod(screen_tex, uv, 5.0).rgb * 1.12, edge * rib_gap); // the seam between two ribs smears what lies below it
	}
	float light = dot(below, vec3(0.30, 0.55, 0.15));
	if (ribs > 0.5) {
		below *= mix(side_tint.rgb, vec3(1.0), smoothstep(0.0, 0.075, min(UV.x, 1.0 - UV.x))); // thick glass at both ends
	}
	vec3 seen = mix(below * tint.rgb, tint.rgb * light, tint_amount) * shade + haze.rgb;

	vec3 dir = normalize(world_pos - CAMERA_POSITION_WORLD);
	vec3 up = reflect(dir, normalize(vec3(q * 0.05, 1.0, 0.0)));
	float t = (lamp_center.y - world_pos.y) / max(up.y, 0.001);
	float d = distance((world_pos + up * t).xz, lamp_center.xz) / lamp_radius;
	float facing = 0.35 + 0.65 * pow(1.0 - max(-dir.y, 0.0), 2.0);
	float inside = smoothstep(1.02, 0.98, d);
	seen += vec3(1.0, 0.98, 0.96) * inside * (disc_strength + bulb_strength * exp(-d * d * 7.0)) * facing;
	ALBEDO = seen;
}
