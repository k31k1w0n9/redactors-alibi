shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Thin steam over a hot mug: two soft threads that rise and fade.

uniform float strength = 0.16;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// always turned to the eye, but standing upright
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - at));
	vec3 world = at + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	float up = 1.0 - UV.y;
	float t = TIME * 0.35;
	float bend = (noise(vec2(up * 3.0 - t * 1.6, t * 0.4)) - 0.5) * 0.55 * up;
	float a = 0.0;
	for (int i = 0; i < 2; i++) {
		float x = UV.x - 0.42 - 0.16 * float(i) - bend * (i == 0 ? 1.0 : -0.7);
		float wide = mix(0.05, 0.17, up);
		a += exp(-x * x / (wide * wide)) * (0.45 + 0.75 * noise(vec2(UV.x * 5.0 + float(i) * 9.0, up * 5.0 - t * 4.0)));
	}
	a *= smoothstep(0.0, 0.10, up) * (1.0 - smoothstep(0.35, 0.95, up));
	a *= smoothstep(0.0, 0.18, UV.x) * smoothstep(0.0, 0.18, 1.0 - UV.x);
	ALBEDO = vec3(0.86, 0.92, 0.97);
	ALPHA = a * strength;
}
