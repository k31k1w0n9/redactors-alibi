shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Mr. Varga: cloth, his knitted vest, his skin with the painted face, his hair, his shoes.
// The colour of every point is the vertex colour, its alpha says how deep it lies in a fold.
uniform int kind = 0; // 0 cloth, 1 knitted, 2 skin with the face on it, 3 hair, 4 leather, 5 skin, 6 eyes
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

varying float deep;
varying vec3 own;

void vertex() {
	own = VERTEX;
	deep = UV2.x;
}

void fragment() {
	vec3 colour = pow(COLOR.rgb, vec3(2.2));
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
	if (kind == 0) {
		float thread = sin(own.y * 2600.0) * sin((own.x + own.z) * 2600.0);
		float seen = 1.0 - smoothstep(0.0004, 0.0012, fwidth(own.y));
		colour *= 1.0 + 0.05 * thread * seen;
	} else if (kind == 1) {
		// columns of small V, like every hand-knitted vest
		float around = atan(UV.x, -UV.y) * 17.5;
		float px = max(fwidth(own.x) + fwidth(own.y) + fwidth(own.z), 0.00001);
		float seen = 1.0 - smoothstep(0.0018, 0.0042, px);
		float across = abs(fract(around) - 0.5) * 2.0;
		float row = fract(deep / 0.0062 + across * 0.75);
		float stitch = smoothstep(0.0, 0.35, row) * smoothstep(1.0, 0.65, row) * smoothstep(1.0, 0.62, across);
		colour *= mix(0.80, mix(0.42, 1.18, stitch), seen);
		ROUGHNESS = 0.97;
		SPECULAR = 0.10;
		RIM = 0.25;
		RIM_TINT = 0.6;
	} else if (kind == 2) {
		vec4 paint = texture(picture, UV);
		float front = smoothstep(0.015, 0.06, deep) * step(0.0, UV.y) * step(UV.y, 1.0) * step(0.0, UV.x) * step(UV.x, 1.0);
		colour = mix(colour, paint.rgb, paint.a * front);
		ROUGHNESS = 0.62;
		SPECULAR = 0.30;
	} else if (kind == 3) {
		colour *= texture(picture, UV).rgb * 0.92;
		ROUGHNESS = 0.55;
		SPECULAR = 0.35;
	} else if (kind == 4) {
		ROUGHNESS = 0.42;
		SPECULAR = 0.45;
	} else if (kind == 5) {
		ROUGHNESS = 0.62;
		SPECULAR = 0.30;
	} else {
		colour = texture(picture, UV).rgb * step(0.0, deep);
		ROUGHNESS = 0.10;
		SPECULAR = 0.55;
	}
	ALBEDO = colour;
}
