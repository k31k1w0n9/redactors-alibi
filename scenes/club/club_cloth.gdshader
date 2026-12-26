shader_type spatial;
// White cotton. The folds are in the shape, the fine threads and small creases come from here. The shade in the folds is in the point colour.
uniform sampler2D crease : filter_linear_mipmap, repeat_enable;
uniform float bumps = 1.0;
varying vec3 rest; // the place in the quiet pose, so that the cloth doesn't swim over the body

void vertex() {
	rest = vec3(UV, UV2.x);
}

float height(vec3 p) {
	float a = texture(crease, p.xy * 2.1).r + texture(crease, p.zy * 2.1 + 0.37).r;
	float b = texture(crease, p.xy * 9.0).r + texture(crease, p.zy * 9.0 + 0.11).r;
	return a * 0.0011 + b * 0.00022;
}

void fragment() {
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	float h = height(rest);
	float hx = dFdx(h);
	float hy = dFdy(h);
	vec3 n = normalize(NORMAL);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (hx * r1 + hy * r2);
	NORMAL = normalize(abs(det) * n - bumps * grad);
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float shade = COLOR.a;
	ALBEDO = c * mix(vec3(0.50, 0.55, 0.64), vec3(1.0), smoothstep(0.2, 1.0, shade));
	AO = shade;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
}
