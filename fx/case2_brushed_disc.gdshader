shader_type spatial;
render_mode depth_draw_opaque;
// Turned metal disc: fine circles, so a lamp makes the two bright fans you see on a real knob.

uniform vec4 metal_color : source_color = vec4(0.62, 0.68, 0.72, 1.0);
uniform float base_light = 0.25;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 p = local_pos.xz;
	float r = length(p);
	vec3 around = normalize(vec3(-p.y, 0.0, p.x) + vec3(0.00001, 0.0, 0.0));
	TANGENT = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(around, 0.0)).xyz);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
	float circles = 0.94 + 0.06 * sin(r * 5200.0);
	ALBEDO = metal_color.rgb * circles;
	METALLIC = 0.75;
	ROUGHNESS = 0.34;
	ANISOTROPY = 0.85;
	float fan = pow(abs(cos(atan(p.y, p.x) + 0.55)), 6.0);
	EMISSION = metal_color.rgb * base_light * (0.35 + fan) * circles;
}
