shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled, cull_back;
// The small dark shadow right where a thing touches the floor. It needs no lamp and no extra pass, so it also works on Low.
// The mesh is a flat square from -1 to 1. All sizes are in metres.
instance uniform vec2 half_size = vec2(0.13, 0.045); // of the thing that stands here
instance uniform float corner = 0.045; // how round it is
instance uniform float wide = 0.05; // how far the soft part goes
instance uniform vec3 strong = vec3(0.80, 0.45, 0.03); // the dark middle, the soft part around it, and how far that moves away from the windows
instance uniform vec2 lift = vec2(0.0); // how high the two ends are above the floor
varying vec2 here;
varying vec2 moved;

const vec3 AWAY = vec3(0.707, 0.0, 0.707); // the same way as WAY in club_patch.gdshaderinc: the light comes through the windows

void vertex() {
	vec2 all_of_it = half_size + vec2(wide * 3.2 + strong.z + 0.02);
	VERTEX = vec3(VERTEX.x * all_of_it.x, 0.0, VERTEX.z * all_of_it.y);
	here = VERTEX.xz;
	vec3 local = transpose(mat3(MODEL_MATRIX)) * AWAY;
	moved = here - local.xz * strong.z;
}

float outside(vec2 p) {
	vec2 q = abs(p) - half_size + corner;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
}

void fragment() {
	float high = max(mix(lift.x, lift.y, clamp(here.x / half_size.x * 0.5 + 0.5, 0.0, 1.0)), 0.0);
	float near = 1.0 - smoothstep(-0.22 * corner, 0.18 * wide + 0.9 * high, outside(here));
	near *= strong.x * exp(-high * 26.0);
	float d = max(outside(moved), 0.0) / (wide + high);
	float soft = strong.y * exp(-d * d * 0.9) * exp(-high * 9.0);
	float dark = 1.0 - (1.0 - near) * (1.0 - soft);
	ALBEDO = mix(vec3(1.0), vec3(0.045, 0.055, 0.075), dark);
}
