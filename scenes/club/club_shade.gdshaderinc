// The long soft shadows of people and things on the floor. Every person is 15 round pieces that follow the bones (club_shade.gd),
// and the shadow of a round piece can be worked out exactly: sharp where a foot stands, softer further away, no grain, no flicker.
// The idea is old and well known: "capsule shadows". Needs club_patch.gdshaderinc.
const int PIECES = 15;
uniform vec4 piece_a[60]; // the first end of each piece, and its radius
uniform vec4 piece_b[60];
uniform vec4 person[4]; // a ball around each person. No radius = not here
uniform vec4 plate[3]; // flat things: the table, the light box, the bench. x, z, and half of their size
uniform vec3 plate_high = vec3(0.0);

// x = what is left of the light that comes straight through a window, y = what is left of the soft light of the whole window wall
vec2 light_left(vec3 p) {
	vec2 all = vec2(1.0);
	for (int k = 0; k < 4; k++) {
		if (person[k].w <= 0.0) {
			continue;
		}
		vec3 c = person[k].xyz - p;
		float t = max(dot(c, TO_MOON), 0.0);
		if (length(c - TO_MOON * t) > person[k].w + 0.10 + 0.30 * t) {
			continue;
		}
		float one = 1.0;
		float soft_one = 1.0;
		for (int i = k * PIECES; i < (k + 1) * PIECES; i++) {
			vec3 a = piece_a[i].xyz;
			vec3 ab = piece_b[i].xyz - a;
			vec3 pa = a - p;
			float along = dot(TO_MOON, ab);
			float size = dot(ab, ab);
			float u = clamp((dot(pa, TO_MOON) * along - dot(pa, ab)) / max(size - along * along, 1e-5), 0.0, 1.0);
			vec3 q = pa + ab * u;
			float far = max(dot(q, TO_MOON), 0.0);
			float d = length(q - TO_MOON * far);
			float r = piece_a[i].w;
			one = min(one, clamp((d - r) / (0.030 + 0.075 * far) + 0.5, 0.0, 1.0));
			float reach = r + 0.03 + 0.17 * far; // the whole window wall is a wide lamp: the shadow gets wide and weak
			soft_one *= 1.0 - r / reach * exp(-d * d / (reach * reach));
		}
		all *= vec2(one * one * (3.0 - 2.0 * one), soft_one);
	}
	for (int k = 0; k < 3; k++) {
		float up = plate_high[k] - p.y;
		if (up < 0.02) {
			continue;
		}
		float far = up / TO_MOON.y;
		vec2 q = abs(p.xz + TO_MOON.xz * far - plate[k].xy) - plate[k].zw;
		float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
		vec2 one = clamp(vec2(d / (0.030 + 0.075 * far), d / (0.060 + 0.24 * far)) + vec2(0.5), vec2(0.0), vec2(1.0));
		all *= one * one * (3.0 - 2.0 * one);
	}
	return all;
}

// The windows as the floor gives them back: a soft cool light that lies on the metal and on the varnish. way = from the eye to here.
float windows_on(vec3 p, vec3 way, float dull) {
	vec3 r = vec3(way.x, abs(way.y), way.z);
	if (r.z > -0.02) {
		return 0.0;
	}
	float t = (WINDOW_WALL - p.z) / r.z;
	vec2 at = p.xy + r.xy * t;
	float x = at.x + 8.7;
	float inside = smoothstep(-0.6, 0.6, x) * smoothstep(18.0, 16.8, x);
	x = abs(mod(x, 2.9) - 1.45);
	vec2 w_soft = vec2(0.10, 0.22) + dull * t * vec2(1.0, 2.2);
	float w_wide = smoothstep(0.55 + w_soft.x, 0.55 - w_soft.x, x);
	w_wide = mix(w_wide, 0.38, smoothstep(0.6, 1.6, w_soft.x));
	return inside * w_wide * smoothstep(1.15 - w_soft.y, 1.15 + w_soft.y, at.y) * smoothstep(3.4 + w_soft.y, 3.4 - w_soft.y, at.y);
}
