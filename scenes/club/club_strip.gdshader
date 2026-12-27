shader_type spatial;
// The metal strip: dull steel plates with old scratches from many shoes. The lines are painted.
uniform sampler2D dirt : filter_linear_mipmap, repeat_enable;
uniform vec3 steel : source_color = vec3(0.385, 0.405, 0.425);
uniform vec3 paint : source_color = vec3(0.80, 0.83, 0.86);
uniform float wide = 1.5;
varying vec3 place;
#include "res://scenes/club/club_patch.gdshaderinc"

float line(float at, float from, float to) {
	float px = fwidth(at);
	return smoothstep(from - px, from, at) * (1.0 - smoothstep(to, to + px, at));
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	float x = abs(place.x);
	float z = abs(place.z);
	float big = texture(dirt, place.xz * vec2(0.16, 0.19)).r;
	float fine = texture(dirt, place.xz * vec2(0.55, 0.75) + vec2(0.3, 0.1)).r;
	float worn = smoothstep(4.5, 1.0, x) * smoothstep(0.55, 0.1, z);
	vec3 c = steel * (0.80 + 0.34 * big) * (0.95 + 0.10 * fine);
	c *= mix(1.0, 1.10, worn);
	c = mix(c, c * vec3(0.55, 0.61, 0.70), line(x, 5.0, 7.0)); // the last two metres are clearly darker and bluer, so that a fencer sees the end coming (rule t.14)
	float seam = 0.0;
	float px = max(fwidth(place.x), 0.0004);
	float to_seam = abs(fract(place.x / 2.0 + 0.25) - 0.5) * 2.0;
	seam = (1.0 - smoothstep(0.0015, 0.0015 + px * 1.5, abs(to_seam - 1.0))) * clamp(0.004 / px, 0.1, 1.0);
	c *= 1.0 - 0.55 * seam;
	float l = max(line(x, 1.992, 2.008), line(x, 6.99, 7.01)); // thin painted lines, worn by many shoes
	l = max(l, line(x, -0.008, 0.008) * step(0.5, fract(place.z / 0.30 + 0.25)));
	l *= 0.72 + 0.28 * fine - 0.35 * worn * fine;
	c *= 1.0 - 0.72 * smoothstep(wide * 0.5 - 0.030, wide * 0.5 - 0.022, z); // the dark edge
	ALBEDO = mix(c, paint, l * 0.28);
	METALLIC = 0.35 * (1.0 - l);
	ROUGHNESS = mix(0.40 + 0.18 * big + 0.10 * worn, 0.60, l);
	SPECULAR = 0.5;
	EMISSION = ALBEDO * patch_light * patch_strong * patch_of(place + patch_from) * (0.85 + 0.3 * big);
}
