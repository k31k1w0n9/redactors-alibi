#include "res://scenes/club/people/person_light.gdshaderinc"
// Hair: strips with painted strands that lie over each other in layers (tools/club/people/py/hair.py).
// red = a light or a dark strand, green = root to tip, alpha = hair or not. The shine runs across the strands, as on real hair.
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 dark : source_color = vec3(0.020, 0.022, 0.030);
uniform vec3 light : source_color = vec3(0.075, 0.080, 0.100);
uniform float shine_power = 0.35;
uniform float hangs = 0.0; // how much the ends follow the way down when the head leans
uniform float soft_root = 0.0;
varying float turned; // above 0: this side of the head

void vertex() {
	open_to = opening(CUSTOM2, CUSTOM3, 1.0);
	vec3 down = normalize(transpose(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0));
	float free = clamp((UV.y - 0.45) / 0.55, 0.0, 1.0);
	VERTEX += (down - vec3(0.0, -1.0, 0.0)) * hangs * free * free;
#ifdef COMBED
	vec3 to_eye = normalize((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX);
	turned = dot(NORMAL, to_eye);
	VERTEX += to_eye * 0.003; // always a little in front of the grey skin below
#endif
}

void fragment() {
	vec4 s = texture(strands, UV);
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	float det = dx.x * dy.y - dy.x * dx.y;
	vec3 along = (py * dx.x - px * dy.x) * sign(det); // the way from root to tip
	vec3 n = normalize(NORMAL);
	along = normalize(along - n * dot(along, n) + vec3(1e-6, 0.0, 0.0));
	mat3 world = mat3(INV_VIEW_MATRIX);
	vec3 t = normalize(world * along);
	vec3 way = normalize(world * n);
	vec3 eye = normalize(world * VIEW);
	vec3 none;
	vec3 e = person_light(way, eye, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, MODEL_MATRIX, 0.9, 0.0, none);
#ifdef COMBED
	e += vec3(0.075);
	e = mix(vec3(dot(e, vec3(0.30, 0.55, 0.15))), e, 0.50) * vec3(1.05, 1.01, 0.96); // white hair stays white, also in blue light
#endif
	float tone = clamp(s.r * COLOR.r + (COLOR.r - 1.0) * 0.6, 0.0, 1.0);
	vec3 colour = mix(dark, light, smoothstep(0.15, 0.95, tone));
	mat3 own = transpose(mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)));
	vec3 l1 = normalize(TO_TOP);
	vec3 l2 = normalize(TO_WINDOW);
	vec3 h1 = normalize(l1 + eye);
	vec3 h2 = normalize(l2 + eye);
	vec3 tt = normalize(t + way * (tone - 0.5) * 0.35);
	float a = pow(max(0.0, 1.0 - pow(dot(tt, h1), 2.0)), 26.0) * reaches(l1, own) * smoothstep(-0.2, 0.5, dot(way, l1));
	float b = pow(max(0.0, 1.0 - pow(dot(tt, h2), 2.0)), 16.0) * reaches(l2, own) * smoothstep(-0.2, 0.5, dot(way, l2));
	vec3 shine = (TOP * a * 0.75 + WINDOW * b * 0.55) * shine_power * (0.35 + tone);
#ifdef COMBED
	shine = mix(vec3(dot(shine, vec3(0.30, 0.55, 0.15))), shine, 0.50);
#endif
	ALBEDO = colour * e * mix(0.72, 1.0, smoothstep(0.0, 0.35, UV.y)) + shine;
	ALPHA = clamp((s.a - 0.10) * 1.35, 0.0, 1.0) * mix(1.0, smoothstep(0.0, 0.16, UV.y), soft_root);
#ifdef COMBED
	ALPHA *= smoothstep(0.04, 0.26, turned);
#endif
}
