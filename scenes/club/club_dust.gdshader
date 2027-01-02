shader_type spatial;
// White stone dust from the alley, on the boards in front of the back door. Nobody left a clear print: many soles rubbed it in, so it is a thin film with a few blurred steps.
// It is thickest at the mat, gets less with every step into the room, and a little stays in the gaps between the boards.
render_mode blend_mix, depth_draw_never, shadows_disabled;
uniform vec2 plane = vec2(1.9, 1.5);
uniform vec2 middle = vec2(0.0); // where this plane lies in the room
uniform float board_wide = 0.160; // as in club_floor.gdshader
uniform vec2 from = vec2(1.16, 0.0); // the front edge of the mat, from the middle of this plane
uniform float strong = 0.42;

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(rnd(i), rnd(i + vec2(1, 0)), f.x), mix(rnd(i + vec2(0, 1)), rnd(i + vec2(1, 1)), f.x), f.y);
}

// One rubbed step: ball and heel of an ordinary flat sole, blurred. at = its middle, turn = a little to the outside. Nobody can tell a size or a person from it.
float step_at(vec2 p, vec2 at, float turn) {
	vec2 d = p - at;
	d = vec2(d.x * cos(turn) - d.y * sin(turn), d.x * sin(turn) + d.y * cos(turn));
	float ball = length((d + vec2(0.055, 0.0)) / vec2(0.110, 0.052));
	float heel = length((d - vec2(0.105, 0.0)) / vec2(0.050, 0.038));
	return max(1.0 - smoothstep(0.20, 1.45, ball), 0.85 * (1.0 - smoothstep(0.15, 1.60, heel)));
}

void fragment() {
	vec2 p = (UV - 0.5) * plane;
	float far = clamp((from.x - p.x) / 1.9, 0.0, 1.0); // 0 at the mat, 1 at the end of the plane
	float away = abs(p.y) / mix(0.44, 0.34, far);
	float edge = smoothstep(0.0, 0.25, UV.x) * smoothstep(0.0, 0.25, 1.0 - abs(UV.y - 0.5) * 2.0);
	float film = exp(-far * 3.0) * exp(-away * away) * edge;
	float steps = 0.0;
	for (int k = 0; k < 10; k++) { // five steps of two people, one over the other
		float n = float(k / 2);
		float who = float(k % 2);
		float side = mod(n + who, 2.0) * 2.0 - 1.0;
		vec2 at = vec2(0.24 - n * 0.30 - who * 0.13, side * 0.085 + who * 0.045 - 0.03 + 0.03 * (rnd(vec2(n, who)) - 0.5));
		steps = max(steps, step_at(p, at, side * 0.12) * exp(-n * 0.55) * (1.0 - 0.35 * who));
	}
	float cloud = 0.6 * soft(p * vec2(8.0, 11.0)) + 0.4 * soft(p * vec2(21.0, 34.0) + 7.3);
	float powder = mix(0.85, 0.45 + 0.80 * soft(p * 260.0), 1.0 - smoothstep(0.002, 0.005, fwidth(p.y))); // fine grains, seen only from near
	float z = (p.y + middle.y) / board_wide;
	float side = min(fract(z), 1.0 - fract(z)) * board_wide;
	float px = max(fwidth(p.y), 0.0004);
	float gap = (1.0 - smoothstep(0.0015, 0.0015 + px * 1.5, side)) * clamp(0.0035 / px, 0.12, 1.0) * smoothstep(0.35, 0.75, soft(p * vec2(6.0, 1.0)));
	ALBEDO = vec3(0.60, 0.605, 0.60);
	ALPHA = clamp((strong * film * (0.35 + 0.75 * cloud) + 0.13 * steps * edge * smoothstep(0.10, 0.75, cloud)) * powder + 0.10 * gap * sqrt(film), 0.0, 0.8);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
