shader_type spatial;
// A thick dark door mat, grey-white from stone dust where people step.
uniform vec2 half_size = vec2(0.34, 0.45);
varying vec3 place;

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rnd(i), rnd(i + vec2(1, 0)), f.x), mix(rnd(i + vec2(0, 1)), rnd(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 p = place.xz; // the mat is its own thing: its middle is 0
	float hair = rnd(floor(place.xz * 420.0));
	float rib = 0.5 + 0.5 * sin(place.z * 210.0);
	float edge = max(abs(p.x) / half_size.x, abs(p.y) / half_size.y);
	vec3 c = vec3(0.060, 0.056, 0.053) * (0.7 + 0.5 * hair) * (0.75 + 0.35 * rib);
	float near = 1.0 - smoothstep(0.35, 1.05, length(p / half_size * vec2(0.85, 1.0))); // most of it in the middle, where everybody steps
	float dust = near * (0.55 + 0.45 * soft(p * vec2(9.0, 16.0))) * (0.75 + 0.25 * soft(p * 41.0));
	dust *= mix(0.55, 1.0, hair * rib); // it lies on the tips of the hairs
	c = mix(c, vec3(0.50, 0.505, 0.50), dust * 0.55);
	ALBEDO = mix(c, vec3(0.034, 0.032, 0.031), smoothstep(0.93, 0.95, edge) * 0.8);
	ROUGHNESS = 0.98;
	SPECULAR = 0.1;
}
