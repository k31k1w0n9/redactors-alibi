shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;
// The light of the windows on the walls and on their wood. It lies over the wall as a second, very cheap layer and makes it brighter there.
// Wood only: the upper edge of every frame catches light, the lower edge and the groove stay dark, and the wall with the bench is warmer.
#include "res://scenes/club/club_patch.gdshaderinc"
uniform vec3 colour = vec3(0.74, 0.96, 1.12);
uniform float carved = 0.0; // 1 = wood with raised fields
uniform float window_wall = 0.60; // the wall with the windows gets no light from outside itself, so its plaster is the darkest
varying vec3 place;
varying vec3 way_out;

void vertex() {
	place = VERTEX; // the walls are built in the place of the hall
	way_out = NORMAL;
}

void fragment() {
	vec3 n = normalize(way_out);
	float light = patch_of(place) * smoothstep(0.02, 0.45, dot(n, TO_MOON));
	vec3 c = vec3(1.0) + colour * light * patch_strong;
	float up = clamp(n.y, -1.0, 1.0);
	c *= mix(1.0, window_wall, smoothstep(0.55, 0.85, n.z) * smoothstep(1.0, 0.2, place.z - WINDOW_WALL));
	c *= 1.0 + carved * (up > 0.0 ? 1.30 * up : 0.55 * up);
	c *= mix(1.0, COLOR.r, carved);
	c *= mix(vec3(1.0), vec3(1.14, 0.98, 0.80), carved * mix(0.45, 1.0, smoothstep(0.5, 3.0, place.z)));
	ALBEDO = c;
}
