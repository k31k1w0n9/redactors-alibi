shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// The cloth and the leather of the fencers. The folds are in the shape. The seams come from here: every point knows how far it is to eight seams.
uniform vec3 tint : source_color = vec3(0.95);
uniform sampler2D crease : filter_linear_mipmap, repeat_enable;
uniform float bumps = 1.0;
uniform float threads = 1.0; // 1 = cotton, 0 = smooth leather
uniform float ribs = 0.0; // long socks have thin ribs
uniform float knitted = 0.0; // thick ribs, 9 mm apart
uniform float skin = 0.0;
uniform float rough = 0.9;
uniform float gloss = 0.18;
varying vec4 near_a;
varying vec4 near_b;

void vertex() {
	near_a = CUSTOM0;
	near_b = CUSTOM1;
}

// x = how dark, y = how deep. A jump from "far on this side" to "far on the other side" is no seam.
vec2 seam(float f, float metre) {
	float px = length(vec2(dFdx(f), dFdy(f))) + 1e-6;
	float real = 1.0 - smoothstep(1.8, 3.2, px / metre); // a thin line keeps its strength a little longer when it is far away
	float dark = (1.0 - smoothstep(0.0009, 0.0009 + px * 1.2, abs(f))) * clamp(0.0036 / px, 0.0, 1.0);
	float deep = exp(-f * f / 0.0000085) * clamp(0.004 / px, 0.0, 1.0);
	return vec2(dark, deep) * real;
}

void fragment() {
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	float metre = 0.5 * (length(px) + length(py)) + 1e-6;
	vec2 s = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		s = max(s, seam(near_a[i], metre));
		s = max(s, seam(near_b[i], metre));
	}
	float far = clamp(0.0012 / metre, 0.0, 1.0);
	float h = (texture(crease, UV * 1.7).r * 0.00022 + texture(crease, UV * 11.0).r * 0.00003 * far) * threads;
	h += sin(UV.x * 1900.0) * 0.00016 * ribs * far;
	float rib = UV.x / 0.009;
	float rib_far = clamp(1.0 - fwidth(rib) * 1.4, 0.0, 1.0);
	float wool = 0.5 + 0.5 * cos(rib * 6.2832);
	h += knitted * rib_far * (wool * 0.0012 + 0.00035 * sin(UV.y / 0.0042 * 6.2832 + rib * 3.1416));
	h -= s.y * 0.0011;
	float hx = dFdx(h);
	float hy = dFdy(h);
	vec3 n = normalize(NORMAL);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (hx * r1 + hy * r2);
	NORMAL = normalize(abs(det) * n - bumps * grad);
	float shade = COLOR.a;
	ALBEDO = tint * COLOR.rgb * mix(vec3(0.60, 0.65, 0.73), vec3(1.0), smoothstep(0.05, 0.75, shade)) * (1.0 - 0.42 * s.x);
	ALBEDO *= mix(1.0, mix(0.55, 1.12, wool), knitted * rib_far);
	ALBEDO += skin * vec3(0.045, 0.012, 0.006) * (1.0 - shade); // light goes a little through skin
	// what looks up and to the windows is light, what looks down is dark: so that a white body stays round
	vec3 way = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float lit = clamp(0.62 + 0.52 * dot(way, normalize(vec3(-0.30, 0.80, -0.30))), 0.0, 1.0); // slow, so that small folds make no spots
	ALBEDO *= mix(mix(vec3(0.44, 0.49, 0.575), vec3(0.62, 0.50, 0.46), skin), vec3(1.0), lit);
	AO = mix(0.55, 1.0, shade);
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = rough;
	SPECULAR = gloss;
}
