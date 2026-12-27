shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// The coloured plastic cap of a lamp on the hit machine. Small diamonds are pressed into the plastic, and a bulb stands behind it.
// Off: dull and dark. On: the middle is bright, the edge keeps the colour.
uniform vec3 plastic : source_color = vec3(0.60, 0.05, 0.05);
uniform float lit = 0.0;
varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 p = vec2(place.x + place.z, place.x - place.z) / 0.0042;
	float fine = clamp(1.4 - 1.2 * max(fwidth(p.x), fwidth(p.y)), 0.0, 1.0);
	vec2 c = cos(p * 6.2832);
	vec2 slope = sin(p * 6.2832) * fine * 0.30;
	vec3 bump = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * vec3(slope.x + slope.y, 0.0, slope.x - slope.y);
	vec3 n = normalize(NORMAL);
	NORMAL = normalize(n + bump * 0.55);
	float to_eye = clamp(dot(n, VIEW), 0.0, 1.0);
	float cell = 1.0 - 0.16 * fine * (0.5 + 0.25 * (c.x + c.y));
	ALBEDO = plastic * mix(0.07, 0.15, to_eye) * cell * (1.0 - 0.6 * lit);
	ROUGHNESS = 0.22;
	SPECULAR = 0.55;
	float bulb = pow(to_eye, 3.0);
	vec3 hot = mix(plastic * plastic, vec3(1.0), 0.22);
	EMISSION = (plastic * (0.55 + 0.75 * to_eye) + hot * bulb * 0.95) * cell * lit * 1.35;
}
