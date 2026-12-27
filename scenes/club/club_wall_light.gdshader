shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;
// The light of the windows on the walls and on their wood. It lies over the wall as a second, very cheap layer and makes it brighter there.
// Soft on purpose: a shadow with such a wide soft edge would get grain. On the short walls the light sits a little higher, as in picture 01.
#include "res://scenes/club/club_patch.gdshaderinc"
uniform vec3 colour = vec3(0.74, 0.96, 1.12);
uniform float higher = 0.0;
varying vec3 place;
varying vec3 way_out;

void vertex() {
	place = VERTEX; // the walls are built in the place of the hall
	way_out = NORMAL;
}

void fragment() {
	float to_light = dot(normalize(way_out), normalize(vec3(-0.50, 1.10, -1.0)));
	float end = step(0.7, abs(way_out.x));
	float light = patch_of(place - vec3(0.0, higher * end, 0.0)) * smoothstep(0.02, 0.28, to_light);
	ALBEDO = vec3(1.0) + colour * light * patch_strong;
}
