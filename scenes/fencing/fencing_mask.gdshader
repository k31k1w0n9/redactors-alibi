shader_type spatial;
// A fencing mask: dark wire in front, light cloth at the back and around the edge.
varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float front = smoothstep(0.02, 0.06, place.x);
	float edge = smoothstep(0.02, 0.05, place.x) * (1.0 - smoothstep(0.16, 0.20, place.x));
	vec2 wire = vec2(place.z, place.y * 1.5) * 34.0;
	vec2 soft = fwidth(wire) * 1.2 + 0.06;
	vec2 line = smoothstep(vec2(0.32) - soft, vec2(0.32) + soft, abs(fract(wire) - 0.5));
	float thread = max(line.x, line.y);
	float far = clamp(max(fwidth(wire.x), fwidth(wire.y)) * 1.6, 0.0, 1.0);
	thread = mix(thread, 0.45, far);
	vec3 net = mix(vec3(0.012, 0.014, 0.018), vec3(0.17, 0.18, 0.20), thread);
	vec3 cloth = vec3(0.62, 0.63, 0.64);
	ALBEDO = mix(mix(cloth, net, front), vec3(0.74, 0.74, 0.72), edge);
	METALLIC = 0.35 * front * (1.0 - edge);
	ROUGHNESS = mix(0.85, 0.5, front * (1.0 - edge));
	SPECULAR = 0.35;
}
