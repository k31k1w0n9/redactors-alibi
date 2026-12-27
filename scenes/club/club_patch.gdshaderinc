// The light of the six windows on the floor. It is worked out here and not with a shadow, because a shadow with such a wide soft edge gets grain.
// p = the place in the hall. The numbers are the same as in club_hall.gd (WINDOW_WALL, WINDOWS, WINDOW_WIDE, WINDOW_FROM, ARCH_FROM, WAY).
uniform vec3 patch_from = vec3(0.0); // where the middle of this thing stands in the hall
uniform vec3 patch_light : source_color = vec3(0.80, 0.89, 1.0);
uniform float patch_strong = 1.0;

float patch_of(vec3 p) {
	float way = p.z + 2.45 - 0.12; // how far the light goes from the window to here
	vec2 at = p.xy - vec2(0.50, -1.10) * way;
	float x = abs(at.x) > 8.7 ? 9.0 : abs(mod(at.x, 2.9) - 1.45); // the windows stand 2.9 m apart: 1.45, 4.35, 7.25
	float soft = 0.05 + 0.085 * max(way, 0.0);
	float r = 0.56; // half a window, without its frame
	float y = at.y;
	float up = max(y - 3.0, 0.0);
	float d = (y > 3.0) ? length(vec2(x, up)) - r : x - r;
	d = max(d, 1.22 - y);
	float glass = 1.0 - smoothstep(-soft, soft, d);
	float bar = exp(-(x * x) / (0.0016 + soft * soft * 0.35)) * 0.26; // the bar in the middle is only a soft darker line
	return glass * (1.0 - bar) * smoothstep(3.9, 2.6, way) * step(0.0, way);
}
