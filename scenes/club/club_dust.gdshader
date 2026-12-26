shader_type spatial;
// White dust on the boards in front of the back door. It gets less with every step into the room.
render_mode blend_mix, depth_draw_never, shadows_disabled;

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rnd(i), rnd(i + vec2(1, 0)), f.x), mix(rnd(i + vec2(0, 1)), rnd(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - vec2(0.80, 0.5)) * vec2(1.9, 1.5);
	float near = 1.0 - smoothstep(0.10, 1.05, length(p * vec2(0.82, 1.35)));
	float spots = smoothstep(0.42, 0.85, soft(p * 9.0) * 0.6 + soft(p * 27.0) * 0.4) * (0.35 + 0.65 * smoothstep(0.45, 0.9, soft(p * 130.0)));
	ALBEDO = vec3(0.60, 0.64, 0.68);
	ALPHA = near * near * spots * 0.38;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
