#ifdef PERSON
render_mode cull_disabled, unshaded;
#include "res://scenes/club/people/person_light.gdshaderinc"

void vertex() {
	open_to = opening(CUSTOM2, CUSTOM3, COLOR.a);
}
#else
render_mode cull_disabled;
#endif
// The wire of a mask: thin steel wires with holes between them, so you look through it. From near you see every wire.
// From far away the wires and the holes melt into one calm, see-through grey: that never flickers.
uniform vec3 steel : source_color = vec3(0.33, 0.345, 0.375);

const float HOLE = 0.0031; // from wire to wire
const float WIRE = 0.31; // how much of it is wire

float line(float p, float px) {
	float far_from = abs(fract(p) - 0.5);
	return smoothstep(0.5 - WIRE * 0.5 - px, 0.5 - WIRE * 0.5 + px, far_from);
}

void fragment() {
	vec2 p = UV / HOLE;
	vec2 px = max(fwidth(p), vec2(0.0001));
	float seen = clamp(1.25 - max(px.x, px.y) * 2.2, 0.0, 1.0);
	float all_of_it = 1.0 - (1.0 - WIRE) * (1.0 - WIRE);
	float net = mix(all_of_it, 1.0 - (1.0 - line(p.x, px.x * 0.5)) * (1.0 - line(p.y, px.y * 0.5)), seen);
	vec2 q = UV / 0.0058; // from a little further away you still feel the weave
	vec2 qx = fwidth(q);
	float weave = (cos(q.x * 6.2832) * clamp(1.0 - qx.x * 1.8, 0.0, 1.0) + cos(q.y * 6.2832) * clamp(1.0 - qx.y * 1.8, 0.0, 1.0)) * (1.0 - seen);
	net = clamp(net * (1.0 + 0.16 * weave), 0.0, 1.0);
	float side = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.22, 1.0);
	float cover = 1.0 - pow(1.0 - min(net, 0.985), mix(1.0 / side, 1.0, seen)); // seen from the side the holes close
	ALBEDO = steel;
#ifdef PERSON
	vec3 shine;
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 e = person_light(way, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, MODEL_MATRIX, 0.50, 0.16, shine);
	ALBEDO = steel * e * (1.0 + 0.22 * weave) + shine * 0.7;
#else
	METALLIC = 0.20;
	ROUGHNESS = 0.45;
	SPECULAR = 0.35;
#endif
#ifdef BAND
	ALBEDO *= mix(0.30, 1.0, cover); // black cloth lies right behind the wire
#else
	ALPHA = cover;
#endif
}
