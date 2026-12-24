shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The page in your hand. Wet ink is smoother than paper, so the light from the door runs over it.
uniform sampler2D page : source_color, filter_linear, repeat_disable;
uniform sampler2D fibres : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 page_size = vec2(1240.0, 1500.0);
uniform vec2 pen_tip = vec2(-500.0);   // in page pixels
uniform vec2 pen_lean = vec2(300.0, 210.0);
uniform float pen_height = 0.0;        // 0 = touches the paper, 1 = in the air
uniform vec3 paper_tint : source_color = vec3(1.0);

float pen_shadow(vec2 p) {
	vec2 a = pen_tip + pen_height * vec2(26.0, 34.0);
	vec2 d = pen_lean;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	float r = mix(3.0 + pen_height * 9.0, 46.0, t);
	float dist = length(p - (a + d * t));
	return (1.0 - smoothstep(r * 0.55, r * 1.55 + 5.0, dist)) * mix(0.60, 0.10, t);
}

void fragment() {
	vec3 c = texture(page, UV).rgb;
	float ink = 1.0 - smoothstep(0.02, 0.16, dot(c, vec3(0.33)));
	float fibre = texture(fibres, UV * vec2(9.0, 11.0)).r;
	ALBEDO = c * paper_tint * (1.0 - pen_shadow(UV * page_size));
	ROUGHNESS = mix(0.86, 0.46 + fibre * 0.14, ink);
	SPECULAR = mix(0.26, 0.16, ink);
	NORMAL = normalize(NORMAL + (TANGENT * (fibre - 0.5) + BINORMAL * (texture(fibres, UV * vec2(9.0, 11.0) + 0.31).r - 0.5)) * mix(0.05, 0.02, ink));
}
