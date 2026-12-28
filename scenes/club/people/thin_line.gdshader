shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, depth_draw_never, shadows_disabled, blend_mix;
// A blade or a cord: far away it is thinner than one point of the picture, and then normal shapes break into beads.
// This one is a flat band that always looks at you and gets a soft edge of one point, so the line stays clean from near and far.
// The mesh: VERTEX = the middle of the line, NORMAL = the way it goes, UV.x = -1 or 1, UV.y = half its width in metres.
uniform vec3 light_side : source_color = vec3(0.80, 0.83, 0.87);
uniform vec3 dark_side : source_color = vec3(0.30, 0.34, 0.40);
uniform float shine = 0.0; // steel: the moon outside runs along it as a light line. 0 = a dull cord
const vec3 TO_MOON = vec3(-0.61172, 0.50161, -0.61172); // the same as in club_patch.gdshaderinc
varying float across;
varying float half_wide;
varying float point;
varying vec3 side_way;

void vertex() {
	vec3 c = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 along = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	vec3 s = normalize(cross(along, normalize(c)));
	point = -c.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y); // the picture can be upside down here, so the number can be negative
	half_wide = max(UV.y, 0.0002);
	float w = max(half_wide, 0.55 * point) + 1.2 * point;
	across = UV.x * w;
	side_way = s;
	VERTEX = c + s * across;
	NORMAL = normalize(-c);
}

void fragment() {
	float real = max(half_wide, 0.55 * point);
	float x = clamp(across / real, -1.0, 1.0);
	vec3 n = normalize(side_way * x + normalize(-VERTEX) * sqrt(max(0.0, 1.0 - x * x)));
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 s = normalize(side_way);
	float near = smoothstep(1.0, 4.0, half_wide / point); // from near you see that it is round
	float top = mix(0.5 + 0.5 * abs(dot(s, up)), 0.5 + 0.5 * dot(n, up), near);
	vec3 c = mix(dark_side, light_side, smoothstep(0.55, 1.0, top));
	vec3 moon = normalize((VIEW_MATRIX * vec4(TO_MOON, 0.0)).xyz);
	vec3 along = normalize(cross(s, normalize(VERTEX)));
	float over = dot(along, normalize(moon + normalize(-VERTEX))); // a round, polished line shines where it lies across the middle between the light and the eye
	c += light_side * shine * pow(max(0.0, 1.0 - over * over), 6.0) * (1.0 - 0.45 * x * x);
	ALBEDO = c;
	ALPHA = smoothstep(-0.75, 0.75, (real - abs(across)) / point) * clamp(half_wide / (0.55 * point), 0.35, 1.0);
}
