shader_type spatial;
// The light in the air: one soft beam behind every window. One thin layer over the whole picture.
// For every point of the picture it works out exactly how long the look goes through each beam, so there are no steps, no grain and no flicker.
// It works because the light goes the same way everywhere: seen along the light, a beam is only the shape of its window.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scenes/club/club_patch.gdshaderinc"
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 colour : source_color = vec3(0.50, 0.645, 0.80);
uniform float strong = 0.55;
uniform float fade = 1.9; // the beam gets weaker on its way
uniform int fine = 3; // Low takes 1

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

// from and to = the part of the look inside a flat piece of space
vec2 between(float a, float b, float low, float high) {
	if (abs(b) < 1e-5) {
		return (a > low && a < high) ? vec2(-1e5, 1e5) : vec2(1e5, -1e5);
	}
	vec2 t = (vec2(low, high) - a) / b;
	return vec2(min(t.x, t.y), max(t.x, t.y));
}

vec2 both(vec2 s, vec2 t) {
	return vec2(max(s.x, t.x), min(s.y, t.y));
}

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(deep, SCREEN_UV).r, 1.0);
	vec3 eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 way = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz - MODEL_MATRIX[3].xyz - eye;
	float far = length(way);
	vec2 here = between(eye.z - WINDOW_WALL, way.z, 0.0, 4.6); // from the window wall into the room
	here = vec2(max(here.x, 0.0), min(here.y, 1.0));
	float light = 0.0;
	if (here.y > here.x) {
		vec2 a = eye.xy - WAY * (eye.z - WINDOW_WALL); // the eye and the look, seen along the light
		vec2 b = way.xy - WAY * way.z;
		vec2 high = between(a.y, b.y, W_HOLE.z, W_HOLE.w);
		for (int i = 0; i < 6; i++) {
			float x = a.x - (-7.25 + 2.9 * float(i));
			float sum = 0.0;
			float middle = 0.0;
			float total = 0.0;
			for (int k = 0; k < fine; k++) {
				float more = (fine == 1) ? 0.0 : (float(k) - 1.0) * 0.075;
				vec2 side = both(here, between(x, b.x, W_HOLE.x - more, W_HOLE.y + more));
				vec2 t = both(side, high + vec2(-more, more) / max(abs(b.y), 1e-4));
				vec2 c = vec2(x, a.y) - W_ARCH.xy;
				float bb = dot(b, b);
				float half_way = -dot(c, b) / bb;
				float r = W_ARCH.z + more;
				float root = r * r - dot(c, c) + half_way * half_way * bb;
				if (root > 0.0) {
					float h = sqrt(root / bb);
					vec2 s = both(side, vec2(half_way - h, half_way + h));
					if (s.y > s.x) {
						t = (t.y > t.x) ? vec2(min(t.x, s.x), max(t.y, s.y)) : s;
					}
				}
				float long = max(t.y - t.x, 0.0);
				sum += long * ((fine == 1) ? 1.0 : (k == 1 ? 0.5 : 0.25));
				middle += (t.x + t.y) * 0.5 * long;
				total += long;
				if (k == fine / 2 && long > 0.0) { // the bars of the window are thin darker lines in the beam
					vec2 up = both(t, between(x, b.x, W_BARS.w - 0.055, W_BARS.w + 0.055));
					vec2 across = both(t, between(a.y, b.y, W_BARS.x - 0.065, W_BARS.x + 0.065));
					sum -= 0.62 * (max(up.y - up.x, 0.0) + max(across.y - across.x, 0.0));
				}
			}
			if (sum > 0.0 && total > 0.0) {
				float deep_in = eye.z - WINDOW_WALL + way.z * clamp(middle / max(total, 1e-5), here.x, here.y);
				light += sum * exp(-fade * max(deep_in, 0.0));
			}
		}
	}
	ALBEDO = colour * strong * (1.0 - exp(-light * far * 0.55)) / 0.55;
}
