shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;
// The light of the windows on the walls and on their wood. It lies over the wall as a second, very cheap layer and makes it brighter there.
// Wood only: the upper edge of every frame catches light, the lower edge and the groove stay dark, and the wall with the bench is warmer.
#include "res://scenes/club/club_patch.gdshaderinc"
uniform vec3 colour = vec3(0.74, 0.96, 1.12);
uniform float carved = 0.0; // 1 = wood with raised fields
uniform float back_light = 0.0; // the wall with the bench gets no moon. But the strip and the old varnish on the floor give a little of it back, and it goes up to this wall
uniform float in_hall = 1.0; // wood only: each wall of the hall has its own share of the light, measured in picture 01. 0 = another room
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
	float bench = smoothstep(-0.55, -0.85, n.z) * smoothstep(4.0, 5.5, place.z - WINDOW_WALL);
	if (back_light * bench > 0.0) { // a mirror: the same light as at the place under the floor. Dull metal and old wood make it very soft
		float under = -place.y;
		float way = place.z - WINDOW_WALL;
		float turned = place.z - place.y / -WAY.y; // where on the floor it turned around: the strip gives back more than the wood
		float soft = window_at(vec2(place.x, under) - WAY * way, 0.34, 0.0);
		float metal = smoothstep(0.95, 0.55, abs(turned));
		c += colour * back_light * soft * mix(0.55, 1.0, metal);
		float beside = mod(place.x - WAY.x * way + 8.7 - 0.14, 2.9) - 1.45; // the lit boards in front of it make the wood a little brighter too
		c += colour * back_light * 0.55 * carved * exp(-beside * beside / 0.50) * smoothstep(0.1, 1.3, place.y);
	}
	float up = clamp(n.y, -1.0, 1.0);
	c *= mix(1.0, window_wall, smoothstep(0.55, 0.85, n.z) * smoothstep(1.0, 0.2, place.z - WINDOW_WALL));
	c *= 1.0 + carved * (up > 0.0 ? 1.30 * up : 0.55 * up);
	c *= mix(1.0, COLOR.r, carved);
	c *= mix(vec3(1.0), vec3(1.14, 0.98, 0.80), carved * mix(0.45, 1.0, smoothstep(0.5, 3.0, place.z)));
	if (carved * in_hall > 0.0) {
		vec3 share = vec3(0.86, 1.02, 1.16); // the two short walls: a little blue from the air in front of them
		share = mix(share, vec3(0.62, 0.84, 0.90), smoothstep(-1.9, -2.3, place.z)); // under the windows it is darkest and coldest
		share = mix(share, vec3(1.0), smoothstep(2.3, 3.2, place.z)); // the wall with the bench is the warmest
		c *= share;
	}
	ALBEDO = c;
}
