// The light on people in the club. It is soft, and it knows where the body covers itself:
// every point carries four numbers for each pose (tools/club/people/py/light.py), so the soft shadows under an arm,
// between the legs or under the mask cost nothing and never make spots.
instance uniform vec3 pose = vec3(1.0, 0.0, 0.0); // guard, lunge, stand
instance uniform vec3 pose_arm = vec3(1.0, 0.0, 0.0); // the same for the sword arm: it can be out while the body still waits
varying vec4 open_to; // light from the direction d: open_to.x + dot(open_to.yzw, d)

#include "res://scenes/club/club_patch.gdshaderinc"
uniform vec3 hall_at = vec3(240.0, 0.0, 0.0); // where the hall stands in the world: see stand_in() in fencer_clothes.gd

const vec3 TO_TOP = vec3(-0.12, 0.945, 0.30); // the weak soft light under the ceiling
const vec3 TO_WINDOW = vec3(-0.50, 0.44, -0.75); // the night sky in all windows: this is the light side of everybody
const vec3 TO_ROOM = vec3(-0.70, 0.10, 0.70); // the pale wall with the bench
const vec3 TOP = vec3(0.80, 0.90, 1.00);
const vec3 WINDOW = vec3(0.56, 0.77, 1.00);
const vec3 MOON = vec3(0.76, 0.89, 1.00);
const vec3 ROOM = vec3(0.82, 0.90, 1.00);
const vec3 AROUND = vec3(0.66, 0.80, 1.00);
const vec3 FLOOR = vec3(0.70, 0.70, 0.74);
uniform float top_power = 0.14;
uniform float window_power = 1.45;
uniform float moon_power = 0.34;
uniform float room_power = 0.15;
uniform float around_power = 0.050;
uniform float deep_folds = 0.25;
uniform float round_edge = 0.45;

vec2 two(float p) {
	p -= 1.0;
	float hi = floor(p / 2048.0);
	return vec2(hi, p - hi * 2048.0) / 2047.0 * 4.0 - 2.0;
}

vec4 opening(vec4 a, vec4 b, float plain) {
	if (a.x < 0.5) {
		return vec4(plain, 0.0, 0.0, 0.0); // this piece has no numbers
	}
	vec3 now = mix(pose, pose_arm, b.z); // b.z = how much this point goes with the sword arm
	return vec4(two(a.x), two(a.y)) * now.x + vec4(two(a.z), two(a.w)) * now.y + vec4(two(b.x), two(b.y)) * now.z;
}

float reaches(vec3 d, mat3 to_own) {
	return clamp(open_to.x + dot(open_to.yzw, to_own * d), 0.0, 1.0);
}

float wrap(float c, float w) {
	c = clamp((c + w) / (1.0 + w), 0.0, 1.0);
	return c * c * (3.0 - 2.0 * c) * 0.5 + c * 0.5;
}

// n = the way the point looks, v = the way to the eye, at = the place, all in the world. rough and gloss: a soft shine.
vec3 person_light(vec3 n, vec3 v, vec3 at, mat4 model, float rough, float gloss, out vec3 shine) {
	mat3 own = transpose(mat3(normalize(model[0].xyz), normalize(model[1].xyz), normalize(model[2].xyz)));
	vec3 t = normalize(TO_TOP);
	vec3 w = normalize(TO_WINDOW);
	vec3 r = normalize(TO_ROOM);
	float st = reaches(t, own);
	float sw = reaches(w, own);
	float around = clamp(open_to.x + 0.55 * dot(open_to.yzw, own * n), 0.0, 1.0);
	vec3 e = TOP * top_power * wrap(dot(n, t), 0.0) * st * st;
	vec3 here = at - hall_at;
	float way_in = here.z - WINDOW_WALL;
	float night = window_power * mix(1.0, 0.66, smoothstep(2.6, 5.2, way_in)); // far from the windows it gets darker
	e += WINDOW * night * wrap(dot(n, w), 0.14) * sw * sw;
	float moon = (way_in > 0.0 && way_in < 4.4) ? window_at(here.xy - WAY * way_in, 0.16, 0.0) : 0.0; // softer than on the floor, so that no window bar crosses a body
	float sm = smoothstep(0.30, 0.80, reaches(TO_MOON, own));
	moon *= sm;
	e += MOON * moon_power * moon * smoothstep(-0.04, 0.85, dot(n, TO_MOON));
	float sr = reaches(r, own);
	e += ROOM * room_power * wrap(dot(n, r), 0.40) * sr * sr;
	e += mix(FLOOR * 0.55, AROUND, n.y * 0.5 + 0.5) * around_power * around;
	float side = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	e *= 1.0 - round_edge * side * side * (1.0 - 0.75 * smoothstep(0.1, 0.8, dot(n, w))); // on the dark side the edge of a body turns away softly, as a painter does it
	e *= mix(1.0 - deep_folds, 1.0, smoothstep(0.30, 0.95, around)); // folds, arm pits and the inside of the legs are dark, as in a drawing
	e *= mix(0.62, 1.0, smoothstep(0.0, 1.15, here.y)); // the windows are high up: the feet get less
	float power = mix(120.0, 4.0, sqrt(rough));
	float strong = gloss * mix(3.0, 0.22, sqrt(rough));
	shine = TOP * top_power * pow(max(dot(n, normalize(t + v)), 0.0), power) * st * strong;
	shine += WINDOW * (night + 0.8 * moon_power * moon) * pow(max(dot(n, normalize(w + v)), 0.0), power) * sw * strong;
	float edge = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	shine += AROUND * 0.05 * edge * around * (0.35 + gloss);
	return e;
}
