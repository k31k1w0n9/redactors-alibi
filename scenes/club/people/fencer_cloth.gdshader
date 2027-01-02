shader_type spatial;
#ifdef PERSON
render_mode cull_disabled, unshaded;
#include "res://scenes/club/people/person_light.gdshaderinc"
#else
render_mode cull_disabled, diffuse_lambert_wrap;
#endif
// The cloth and the leather of the fencers. The folds are in the shape. The seams come from here: every point knows how far it is to eight seams.
uniform vec3 tint : source_color = vec3(0.95);
uniform sampler2D crease : filter_linear_mipmap, repeat_enable;
uniform float bumps = 1.0;
uniform float threads = 1.0; // 1 = cotton, 0 = smooth leather
uniform float ribs = 0.0; // long socks have thin ribs
uniform float knitted = 0.0; // a few broad, flat ribs from top to bottom
uniform float skin = 0.0;
uniform float metal = 0.0; // the guard and the blade of a sword
uniform float bowl = 0.0; // the guard of a sword: a dark steel bowl, with one small light spot and a dark edge
uniform float rough = 0.9;
uniform float gloss = 0.18;
uniform float shoe = 0.0; // 1 = the points know where the leather guards of a shoe are: seams 0 to 2, and seam 3 is the small piece at the heel
uniform vec3 guard : source_color = vec3(0.7);
uniform vec3 heel : source_color = vec3(0.7);
uniform float ribbed = 0.0; // 1 = the piece of seam 3 is a pad with ribs across (the back of a fencing glove). Number 7 counts the way over the ribs
uniform float fill = 0.0; // a little light from everywhere: the faces and the eyes of our people are never dark on the side
#if defined(PATCH) || defined(PAINTED)
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
#endif
varying vec4 near_a;
varying vec4 near_b;

void vertex() {
	near_a = CUSTOM0;
	near_b = CUSTOM1;
#ifdef PERSON
	open_to = opening(CUSTOM2, CUSTOM3, COLOR.a);
#endif
}

// x = how dark, y = how deep. A jump from "far on this side" to "far on the other side" is no seam.
vec2 seam(float f, float metre) {
	float px = length(vec2(dFdx(f), dFdy(f))) + 1e-6;
	float real = 1.0 - smoothstep(1.8, 3.2, px / metre); // a thin line keeps its strength a little longer when it is far away
	float dark = (1.0 - smoothstep(0.0005, 0.0005 + px * 1.5, abs(f))) * clamp(0.0036 / px, 0.0, 1.0);
	float deep = exp(-f * f / 0.0000085) * clamp(0.004 / px, 0.0, 1.0);
	return vec2(dark, deep * (1.0 - smoothstep(0.0006, 0.0014, metre))) * real;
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
	h += sin(UV.x * 1500.0) * 0.00014 * ribs * smoothstep(0.0011, 0.0004, metre);
	float rib_a = UV.x / 0.02618; // 30 ribs go once around him
	float rib_b = (near_b.w - 0.2) / 0.02618; // the same, but it starts again in front and not at the back
	bool back = fwidth(rib_a) > fwidth(rib_b);
	float rib = back ? rib_b : rib_a;
	float rib_far = clamp(1.0 - min(fwidth(rib_a), fwidth(rib_b)) * 1.5, 0.0, 1.0);
	float wool = 1.0 - smoothstep(0.58, 1.0, abs(fract(rib) - 0.5) * 2.0);
	h += knitted * rib_far * wool * 0.0016;
	h -= s.y * 0.0011;
	float pad_soft = fwidth(near_a.w) * 0.7 + 1e-5;
	float on_pad = smoothstep(-pad_soft, pad_soft, near_a.w) * ribbed;
	float row = near_b.w / 0.0055;
	float row_far = clamp(1.0 - fwidth(row) * 1.4, 0.0, 1.0);
	float rows = 1.0 - smoothstep(0.30, 1.0, abs(fract(row) - 0.5) * 2.0);
	h += on_pad * row_far * rows * 0.0011;
	float pores = texture(crease, UV * 31.0).r - 0.5; // skin is never quite even
	h += skin * (pores * 0.00016 * far + (texture(crease, UV * 9.0).r - 0.5) * 0.00030);
	float hx = dFdx(h);
	float hy = dFdy(h);
	vec3 n = normalize(NORMAL);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (hx * r1 + hy * r2);
	vec3 fine = normalize(max(abs(det), 1e-12) * n - bumps * grad);
	NORMAL = fine;
	vec3 colour = tint * COLOR.rgb * (1.0 - 0.46 * s.x);
	colour *= mix(1.0, mix(0.62, 1.06, wool), knitted * rib_far);
	float on_guard = max(near_a.x, max(near_a.y, near_a.z));
	vec2 soft = vec2(fwidth(on_guard), fwidth(near_a.w)) * 0.7 + 1e-5;
	vec3 parts = mix(tint, guard, smoothstep(-soft.x, soft.x, on_guard));
	parts = mix(parts, heel, smoothstep(-soft.y, soft.y, near_a.w));
	colour *= mix(vec3(1.0), parts / max(tint, vec3(0.02)), shoe);
	colour *= mix(1.0, mix(0.45, 1.22, rows), on_pad * row_far);
#ifdef PAINTED
	colour *= texture(picture, UV).rgb; // a painted face
#endif
#ifdef PATCH
	vec4 print = texture(picture, UV);
	colour = print.rgb;
	ALPHA = print.a;
#endif
#ifdef PERSON
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(fine, 0.0)).xyz);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 shine;
	vec3 e = person_light(way, eye, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, MODEL_MATRIX, mix(rough, clamp(rough + pores * 0.25, 0.3, 1.0), skin), gloss, shine);
	e = mix(e, e * vec3(1.06, 0.91, 0.86) + vec3(0.020, 0.011, 0.008), skin); // light goes a little through skin, and skin stays warm in a blue room
	e += vec3(0.89, 0.92, 1.0) * fill * mix(0.35, 1.0, clamp(open_to.x, 0.0, 1.0));
	vec3 look = reflect(-eye, way);
	vec3 room = mix(vec3(0.050, 0.046, 0.050), vec3(0.17, 0.24, 0.34), smoothstep(-0.35, 0.35, look.y));
	room += vec3(0.62, 0.62, 0.60) * smoothstep(0.55, 1.0, look.y) + vec3(0.16, 0.24, 0.36) * smoothstep(0.55, 0.95, dot(look, normalize(TO_WINDOW)));
	ALBEDO = mix(colour * e + shine, colour * (room * 0.75 + e * 0.35), metal);
	if (bowl > 0.5) {
		float up = smoothstep(-0.75, 0.85, fine.y * 0.80 - fine.x * 0.45); // on the screen: light at the top left, dark at the bottom right
		float front = clamp(dot(fine, VIEW), 0.0, 1.0);
		vec3 steel = mix(vec3(0.012, 0.015, 0.022), vec3(0.098, 0.116, 0.148), up);
		steel += vec3(0.020, 0.030, 0.048) * smoothstep(0.35, 0.95, dot(look, normalize(TO_WINDOW)));
		steel *= mix(0.42, 1.0, smoothstep(0.10, 0.55, front));
		float at = dot(fine, normalize(vec3(-0.36, 0.44, 0.82)));
		steel += vec3(0.055, 0.062, 0.072) * smoothstep(0.84, 0.985, at) + vec3(0.50, 0.52, 0.54) * smoothstep(0.983, 0.995, at);
		ALBEDO = tint * steel * mix(0.75, 1.10, clamp(open_to.x, 0.0, 1.0));
	}
#else
	float shade = COLOR.a;
	ALBEDO = colour * mix(vec3(0.42, 0.47, 0.56), vec3(1.0), smoothstep(0.05, 0.80, shade));
	AO = mix(0.45, 1.0, shade);
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = rough;
	SPECULAR = gloss;
#endif
}
