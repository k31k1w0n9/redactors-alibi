// The light that comes in from outside: the moon stands behind the windows. One source and one way for everything:
// the light on the floor, on the strip, on the walls and on people, the light in the air (club_beam.gdshader) and all long shadows (club_shade.gdshaderinc).
// It is worked out here and not with a shadow map, because a shadow with a wide soft edge gets grain, and thin light in the air flickers.
// p = the place in the hall. The numbers are the same as in club_hall.gd (WINDOW_WALL, WINDOWS, WINDOW_WIDE, WINDOW_FROM, ARCH_FROM, OPEN, WAY).
const vec2 WAY = vec2(1.0, -0.82); // for every metre into the room the light goes so far along the strip, and so far down
const vec3 TO_MOON = vec3(-0.61172, 0.50161, -0.61172); // the way back to the moon: it stands 30 degrees high, as on that evening in October (look/club-light.md)
const float WINDOW_WALL = -2.45;
const vec4 W_HOLE = vec4(-0.343, 0.625, 1.15, 2.81); // the light that gets past the frame and the thick wall, on the wall: left, right, sill, start of the arch
const vec3 W_ARCH = vec3(0.230, 2.81, 0.573); // the middle of the arch and its radius. The wall is thick, so the frame moves 0.23 m along the light
const vec4 W_BARS = vec4(2.79, 1.577, 2.193, 0.230); // the thick bar across, the two thin ones, and the upright one in the middle
uniform vec3 patch_from = vec3(0.0); // where the middle of this thing stands in the hall
uniform vec3 patch_light : source_color = vec3(0.80, 0.89, 1.0);
uniform float patch_soft = 1.0; // more = softer ends
uniform float patch_strong = 1.0;

float bar_of(float w_away, float half_wide, float w_soft) {
	float s = half_wide + w_soft * 0.80;
	return half_wide / s * exp(-(w_away * w_away) / (s * s));
}

// How much light comes through the window wall at this place (0 to 1). soft = half of the soft edge, in metres.
float window_at(vec2 at, float w_soft, float w_bars) {
	float x = at.x + 8.7; // six windows, 2.9 m apart
	if (x < 0.4 || x > 17.6) {
		return 0.0;
	}
	x = mod(x, 2.9) - 1.45;
	float w_box = max(max(W_HOLE.x - x, x - W_HOLE.y), at.y - W_HOLE.w);
	float d = max(min(w_box, length(vec2(x, at.y) - W_ARCH.xy) - W_ARCH.z), max(W_HOLE.z - at.y, x - W_HOLE.y));
	float w_light = 1.0 - smoothstep(-w_soft, w_soft, d);
	float w_dark = max(bar_of(at.y - W_BARS.x, 0.035, w_soft), bar_of(x - W_BARS.w, 0.026, w_soft));
	w_dark = max(w_dark, max(bar_of(at.y - W_BARS.y, 0.013, w_soft), bar_of(at.y - W_BARS.z, 0.013, w_soft)));
	return w_light * (1.0 - w_bars * w_dark);
}

float patch_of(vec3 p) {
	float way = p.z - WINDOW_WALL;
	if (way < 0.0 || way > 4.6) {
		return 0.0;
	}
	return window_at(p.xy - WAY * way, (0.020 + 0.021 * way) * patch_soft, 1.0) * exp(-0.06 * way);
}
