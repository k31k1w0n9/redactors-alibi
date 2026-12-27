shader_type spatial;
#ifdef PERSON
render_mode cull_disabled, unshaded;
#include "res://scenes/club/people/person_light.gdshaderinc"

void vertex() {
	open_to = opening(CUSTOM2, CUSTOM3, COLOR.a);
}
#else
render_mode cull_disabled;
#endif
// The dark mesh of a mask. From near you see the wires, from far only a soft dark shine.
uniform vec3 steel : source_color = vec3(0.36, 0.375, 0.41);

void fragment() {
	vec2 p = UV / 0.0024; // one hole of the mesh is 2.4 mm wide
	vec2 px = fwidth(p);
	vec2 w = 1.0 - smoothstep(vec2(0.16), vec2(0.16) + px, abs(fract(p) - 0.5) * 1.0);
	float seen = clamp(1.0 - max(px.x, px.y) * 1.6, 0.0, 1.0);
	float net = mix(0.62, max(w.x, w.y), seen);
	vec2 q = UV / 0.0072; // from far away the wires make a soft pattern
	vec2 qx = fwidth(q);
	net *= 1.0 + 0.16 * (cos(q.x * 6.2832) * clamp(1.0 - qx.x * 1.7, 0.0, 1.0) + cos(q.y * 6.2832) * clamp(1.0 - qx.y * 1.7, 0.0, 1.0)) * (1.0 - seen);
	ALBEDO = steel * mix(0.25, 1.0, net);
#ifdef PERSON
	vec3 shine;
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 e = person_light(way, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, MODEL_MATRIX, 0.55, 0.30 * net, shine);
	ALBEDO = steel * mix(0.42, 1.0, net) * e + shine;
#else
	METALLIC = 0.25;
	ROUGHNESS = 0.42;
	SPECULAR = 0.5 * net;
#endif
}
