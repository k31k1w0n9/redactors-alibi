// The light on people in the club. It is soft, and it knows where the body covers itself:
// every point carries four numbers for each pose (tools/club/people/py/light.py), so the soft shadows under an arm,
// between the legs or under the mask cost nothing and never make spots.
instance uniform vec3 pose = vec3(1.0, 0.0, 0.0); // guard, lunge, stand
instance uniform vec3 pose_arm = vec3(1.0, 0.0, 0.0); // the same for the sword arm: it can be out while the body still waits
varying vec4 open_to; // light from the direction d: open_to.x + dot(open_to.yzw, d)

const vec3 TO_TOP = vec3(-0.12, 0.945, 0.30); // the big soft light under the ceiling
const vec3 TO_WINDOW = vec3(-0.62, 0.42, -0.66); // the night sky in the windows
const vec3 TO_ROOM = vec3(-0.70, 0.10, 0.70); // the pale room behind you
const vec3 TOP = vec3(1.00, 0.985, 0.955);
const vec3 WINDOW = vec3(0.50, 0.70, 1.00);
const vec3 ROOM = vec3(0.86, 0.94, 1.00);
const vec3 AROUND = vec3(0.62, 0.78, 1.00);
const vec3 FLOOR = vec3(0.62, 0.70, 0.86);
uniform float top_power = 0.70;
uniform float window_power = 0.22;
uniform float room_power = 0.055;
uniform float around_power = 0.050;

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
	e += WINDOW * window_power * wrap(dot(n, w), 0.25) * sw;
	e += ROOM * room_power * wrap(dot(n, r), 0.40) * reaches(r, own);
	e += mix(FLOOR * 0.55, AROUND, n.y * 0.5 + 0.5) * around_power * around;
	e *= mix(0.50, 1.0, smoothstep(0.0, 1.15, at.y)); // the lamps are high up: the feet get less
	float power = mix(120.0, 4.0, sqrt(rough));
	float strong = gloss * mix(3.0, 0.22, sqrt(rough));
	shine = TOP * top_power * pow(max(dot(n, normalize(t + v)), 0.0), power) * st * strong;
	shine += WINDOW * window_power * 1.6 * pow(max(dot(n, normalize(w + v)), 0.0), power) * sw * strong;
	float edge = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	shine += AROUND * 0.05 * edge * around * (0.35 + gloss);
	return e;
}
