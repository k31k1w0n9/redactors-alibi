shader_type spatial;
// A thick dark door mat, grey-white from stone dust where people step.
uniform vec2 middle;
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
	place = VERTEX; // the hall may stand anywhere in the world
}

void fragment() {
	vec2 p = place.xz - middle;
	float hair = rnd(floor(place.xz * 420.0));
	float rib = 0.5 + 0.5 * sin(place.z * 210.0);
	float edge = max(abs(p.x) / half_size.x, abs(p.y) / half_size.y);
	vec3 c = vec3(0.045, 0.050, 0.060) * (0.7 + 0.5 * hair) * (0.75 + 0.35 * rib);
	float dust = smoothstep(0.30, 0.75, soft(p * 7.0) * 0.55 + soft(p * 19.0) * 0.30 + 0.32 * (1.0 - length(p / half_size) * 0.8));
	dust *= 0.45 + 0.55 * smoothstep(0.35, 0.8, soft(place.xz * 95.0));
	c = mix(c, vec3(0.50, 0.53, 0.56), dust * 0.62);
	ALBEDO = mix(c, vec3(0.03, 0.034, 0.042), smoothstep(0.93, 0.95, edge) * 0.8);
	ROUGHNESS = 0.98;
	SPECULAR = 0.1;
}
