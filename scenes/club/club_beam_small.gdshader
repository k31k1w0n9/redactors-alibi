shader_type spatial;
// The light in the air behind the small window over the back door. It comes from ONE lamp in the alley, so the beam gets wider on its way.
// Like club_beam.gdshader it works out exactly how long the look goes through the beam: no steps, no grain, no flicker.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 box_at = vec3(0.0); // where the middle of this box stands in the room
uniform vec3 lamp = vec3(0.0); // where the lamp is, in the place of this room
uniform float glass_x = 8.7; // the wall with the window
uniform vec4 glass = vec4(0.0); // the window: from z, from y, to z, to y
uniform vec3 colour : source_color = vec3(0.50, 0.645, 0.80);
uniform float strong = 0.5;
uniform float fade = 0.32; // it gets weaker on its way
uniform float behind = 0.30; // dust gives most light back when you look towards the lamp. With the lamp behind you the air is nearly clear, and the far door keeps its edges
uniform int fine = 5; // how many steps its soft edge has. Low takes 1

// The part of the look on the inner side of the flat piece of light that goes from the lamp through one edge of the window.
// e and w: how far eye and look are away from the lamp, per metre of way. side = the edge. more than 0 = inside.
vec2 cut(vec2 t, float a, float b) { // a + b * t > 0
	if (abs(b) < 1e-6) {
		return a > 0.0 ? t : vec2(1.0, 0.0);
	}
	float at = -a / b;
	return b > 0.0 ? vec2(max(t.x, at), t.y) : vec2(t.x, min(t.y, at));
}

vec2 inside(vec2 t, vec3 e, vec3 w, vec4 g, float more) {
	float m = lamp.x - glass_x; // from the lamp to the wall
	// a place p is in the beam when its way from the lamp, made as long as m, ends inside the window
	float ef = -e.x; // how far the eye is from the lamp, into the room
	float wf = -w.x;
	t = cut(t, e.z * m - (g.x - more - lamp.z) * ef, w.z * m - (g.x - more - lamp.z) * wf);
	t = cut(t, (g.z + more - lamp.z) * ef - e.z * m, (g.z + more - lamp.z) * wf - w.z * m);
	t = cut(t, e.y * m - (g.y - more - lamp.y) * ef, w.y * m - (g.y - more - lamp.y) * wf);
	return cut(t, (g.w + more - lamp.y) * ef - e.y * m, (g.w + more - lamp.y) * wf - w.y * m);
}

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(deep, SCREEN_UV).r, 1.0);
	vec3 home = MODEL_MATRIX[3].xyz - box_at;
	vec3 eye = CAMERA_POSITION_WORLD - home;
	vec3 way = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz - home - eye;
	float far = length(way);
	vec3 e = eye - lamp;
	vec2 room = cut(vec2(0.0, 1.0), glass_x - eye.x, -way.x); // only on this side of the wall
	float middle = (glass.x + glass.z) * 0.5;
	float light = 0.0;
	for (int k = 0; k < fine; k++) {
		float more = (fine == 1) ? 0.0 : (float(k) - 2.0) * 0.036;
		vec2 t = inside(room, e, way, glass, more);
		float long = max(t.y - t.x, 0.0);
		if (long > 0.0) {
			float deep_in = glass_x - (eye.x + way.x * (t.x + t.y) * 0.5);
			if (k == fine / 2) { // the bar of the window is a thin darker line in the beam
				vec2 b = inside(t, e, way, vec4(middle - 0.030, glass.y, middle + 0.030, glass.w), 0.0);
				long -= 0.6 * max(b.y - b.x, 0.0);
			}
			light += long * ((fine == 1) ? 1.0 : (3.0 - abs(float(k) - 2.0)) / 9.0) * exp(-fade * max(deep_in, 0.0));
		}
	}
	float toward = dot(way / max(far, 0.001), normalize(lamp - eye));
	light *= mix(behind, 1.0, smoothstep(-0.95, -0.10, toward));
	ALBEDO = colour * strong * (1.0 - exp(-light * far * 2.0)) / 2.0; // who stands in the beam looks along it, and must still see the room
}
