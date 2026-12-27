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

const float HOLE = 0.0028; // from wire to wire
const float WIRE = 0.31; // how much of it is wire

float line(float p, float px) {
	float far_from = abs(fract(p) - 0.5);
	return smoothstep(0.5 - WIRE * 0.5 - px, 0.5 - WIRE * 0.5 + px, far_from);
}

float hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

// One size of the weave: threads that go over and under each other, and here and there a wire that catches the light.
float weave_of(vec2 uv, float size) {
	vec2 q = uv / size;
	vec2 cell = floor(q);
	vec2 in_it = sin(PI * (q - cell));
	float bump = in_it.x * in_it.y; // 0 between the wires, 1 on a wire
	float over = mod(cell.x + cell.y, 2.0) * 2.0 - 1.0;
	float bright = step(0.86, hash(cell));
	return bump * (0.50 * over + 2.0 * bright) - 0.12;
}

// The weave that you can just see, however far away the mask is: its size grows with the distance, so it never gets finer than the picture and never flickers.
float far_weave(vec2 uv, float pixel) {
	float size = log2(max(pixel * 1.55, 0.0029) / 0.0029);
	float step_ = floor(size);
	float a = 0.0029 * exp2(step_);
	return mix(weave_of(uv, a), weave_of(uv, a * 2.0), smoothstep(0.25, 0.75, size - step_));
}

void fragment() {
	vec2 p = UV / HOLE;
	vec2 px = max(fwidth(p), vec2(0.0001));
	float seen = clamp(1.25 - max(px.x, px.y) * 2.2, 0.0, 1.0);
	float turned = abs(dot(normalize(NORMAL), normalize(VIEW)));
	seen *= smoothstep(0.28, 0.62, turned); // along the outline the wires melt together too
	float all_of_it = 1.0 - (1.0 - WIRE) * (1.0 - WIRE);
	float net = mix(all_of_it, 1.0 - (1.0 - line(p.x, px.x * 0.5)) * (1.0 - line(p.y, px.y * 0.5)), seen);
	vec2 q = UV / 0.0058; // from a little further away you still feel the weave
	vec2 qx = fwidth(q);
	float weave = (cos(q.x * 6.2832) * clamp(1.0 - qx.x * 1.8, 0.0, 1.0) + cos(q.y * 6.2832) * clamp(1.0 - qx.y * 1.8, 0.0, 1.0)) * (1.0 - seen);
	net = clamp(net * (1.0 + 0.16 * weave), 0.0, 1.0);
	float side = clamp(turned, 0.22, 1.0);
	float cover = 1.0 - pow(1.0 - min(net, 0.985), mix(1.0 / side, 1.0, seen * smoothstep(0.22, 0.55, side))); // seen from the side the holes close
	cover = max(cover, 1.0 - smoothstep(0.16, 0.46, turned)); // and the outline is one clean line, without teeth
	// every wire goes over the next one and then under it, so the light breaks into small dull points and never into one big shine
	vec2 cell = floor(p + 0.5);
	float over = mod(cell.x + cell.y, 2.0) * 2.0 - 1.0;
	float broken = mix(1.0, 1.0 + 0.42 * over * (line(p.x, px.x * 0.5) - line(p.y, px.y * 0.5)), seen);
	// from far away a real mask is one dull, nearly black oval, a little darker towards its edge, with a few soft specks of light and no shine
	float far_off = 1.0 - seen * smoothstep(0.30, 0.65, turned);
	float grain = far_weave(UV, max(fwidth(UV.x), fwidth(UV.y))) * smoothstep(0.10, 0.42, turned);
	float edge_ = smoothstep(0.52, 0.30, turned) * smoothstep(0.02, 0.16, turned); // where the wire turns away from you, many wires lie close together: a thin, lighter line
	float dull = mix(1.0, (0.46 + 0.30 * edge_) * (1.0 + 0.36 * grain), far_off);
	ALBEDO = steel * dull;
#ifdef PERSON
	vec3 shine;
	mat4 to_world = INV_VIEW_MATRIX;
#ifdef BAND
	vec3 way = normalize((to_world * vec4(NORMAL, 0.0)).xyz);
#else
	vec3 way = normalize((to_world * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).xyz); // a wire gets the same light on the far side of the net
#endif
	vec3 eye = normalize((to_world * vec4(VIEW, 0.0)).xyz);
	vec3 here = (to_world * vec4(VERTEX, 1.0)).xyz;
	vec3 e = person_light(way, eye, here, MODEL_MATRIX, 0.92, 0.10, shine);
	ALBEDO = steel * dull * (e + 0.05) * (1.0 + 0.22 * weave) * broken + shine * 0.5 * broken * mix(1.0, 0.12, far_off);
#else
	ALBEDO *= broken;
	ROUGHNESS = 0.85;
	SPECULAR = 0.20;
#endif
#ifdef BAND
	ALBEDO *= mix(0.30, 1.0, cover); // black cloth lies right behind the wire
#else
	ALPHA = FRONT_FACING ? cover : cover * smoothstep(0.15, 0.45, turned); // the far side of the net never lies over the outline of the near side
#endif
}
