shader_type spatial;
render_mode cull_disabled;
// Cloth with nobody in it: a jacket on its hanger, the soft bib of a mask that lies on a shelf. It gets the light of the room like every other thing.
// The places that turned yellow or grey over the months are in the colours of the points. Every point knows how far it is to eight seams.
uniform vec3 tint : source_color = vec3(0.90, 0.895, 0.875);
uniform sampler2D crease : filter_linear_mipmap, repeat_enable;
uniform float weave = 1.0; // 1 = thick cotton, 0 = leather
uniform float rough = 0.95;
uniform float gloss = 0.10;
uniform float soft_folds = 1.0;
uniform float pieces = 0.0; // 1 = a glove whose points know where its leather pieces are: seams 0 to 2, and seam 3 is the pad with ribs. Number 7 counts the way over the ribs
uniform float in_a_box = 0.0; // 1 = it hangs in a cupboard: the light of the room comes only in from the front (-z), so what looks to the side or to the back gets dark
uniform vec3 guard : source_color = vec3(0.7);
uniform vec3 heel : source_color = vec3(0.7);
varying vec4 near_a;
varying vec4 near_b;

void vertex() {
	near_a = CUSTOM0;
	near_b = CUSTOM1;
}

// A seam lies IN the cloth: a soft, shallow valley with two rows of stitches in the colour of the cloth. No drawn line.
// x = how deep, y = the stitches
vec2 seam(float f, float metre) {
	float px = length(vec2(dFdx(f), dFdy(f))) + 1e-6;
	float real = 1.0 - smoothstep(1.8, 3.2, px / metre); // a jump from one side to the other is no seam
	float steep = clamp(px / metre, 0.3, 1.5); // where the points know the way only roughly, the line stays thin all the same
	f /= steep;
	px /= steep;
	float wide = max(0.0026, px * 1.3);
	float valley = exp(-f * f / (wide * wide)) * clamp(0.0026 / wide, 0.0, 1.0);
	float row = exp(-pow((abs(f) - 0.0024) / 0.00055, 2.0)) * (1.0 - smoothstep(0.0003, 0.0008, metre));
	return vec2(valley, row) * real;
}

void fragment() {
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	float metre = 0.5 * (length(px) + length(py)) + 1e-6;
	vec2 s = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		s = max(s, seam(near_a[i], metre));
		s = max(s, seam(near_b[i], metre));
	}
	// threads go over and under each other. From far away they melt into an even cloth
	vec2 at = UV / 0.00135;
	float close = 1.0 - smoothstep(0.00016, 0.00042, metre);
	float threads = 0.5 + 0.5 * cos(6.2832 * at.x) * cos(6.2832 * at.y);
	float uneven = texture(crease, UV * 23.0).r - 0.5; // thick and thin threads
	float stitch = smoothstep(0.18, 0.34, abs(fract((UV.x + UV.y) / 0.0031) - 0.5));
	float h = threads * 0.00013 * close * weave;
	h += (texture(crease, UV * 0.9).r - 0.5) * 0.0024 * soft_folds + (texture(crease, UV.yx * 2.3 + 0.31).r - 0.5) * 0.0008 * soft_folds;
	h += (texture(crease, UV * 29.0).r - 0.5) * 0.00016 * (1.0 - weave);
	h -= s.x * 0.00085;
	float on_guard = max(near_a.x, max(near_a.y, near_a.z));
	vec2 soft = vec2(fwidth(on_guard), fwidth(near_a.w)) * 0.7 + 1e-5;
	float leather = smoothstep(-soft.x, soft.x, on_guard) * pieces;
	float pad = smoothstep(-soft.y, soft.y, near_a.w) * pieces;
	float row = near_b.w / 0.0055;
	float row_far = clamp(1.0 - fwidth(row) * 1.4, 0.0, 1.0);
	float rows = 1.0 - smoothstep(0.30, 1.0, abs(fract(row) - 0.5) * 2.0);
	h += pad * row_far * rows * 0.0011;
	h += s.y * stitch * 0.00022;
	// the thin side of an open edge: there the threads have no room, they would be drawn as long stripes
	vec2 ux = dFdx(UV);
	vec2 uy = dFdy(UV);
	float open_edge = 1.0 - smoothstep(0.02, 0.10, abs(ux.x * uy.y - ux.y * uy.x) / (length(cross(px, py)) + 1e-12));
	h *= 1.0 - open_edge;
	vec3 n = normalize(NORMAL);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(max(abs(det), 1e-12) * n - grad);
	vec3 colour = mix(mix(tint, guard, leather), heel, pad) * COLOR.rgb;
	colour *= mix(1.0, mix(0.45, 1.22, rows), pad * row_far);
	colour *= 1.0 + (uneven * 0.07 + (threads - 0.5) * 0.15 * close) * weave * (1.0 - open_edge);
	colour *= 1.0 - s.x * 0.085 * (1.0 - open_edge) + s.y * stitch * 0.045 * (1.0 - open_edge); // a little dust stays in a seam
	float shade = COLOR.a;
	ALBEDO = colour * mix(vec3(0.50, 0.53, 0.58), vec3(1.0), smoothstep(0.05, 0.85, shade));
	float to_the_door = -(INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).z;
	AO = mix(0.30, 1.0, shade) * mix(1.0, 0.04 + 0.36 * smoothstep(0.0, 1.0, to_the_door), in_a_box);
	AO_LIGHT_AFFECT = 0.45 * (1.0 - in_a_box * 0.5);
	ROUGHNESS = mix(rough, 0.58, leather);
	SPECULAR = mix(gloss, 0.30, leather);
}
