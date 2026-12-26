shader_type spatial;
// The wire of a fencing mask: dark, and too thick to see a face behind it.
varying vec3 rest;

void vertex() {
	rest = vec3(UV, UV2.x);
}

void fragment() {
	vec2 at = vec2(atan(rest.z * 1.25, max(rest.x, -0.02) + 0.05) * 21.0, rest.y * 172.0);
	vec2 wide = fwidth(at);
	vec2 soft = wide * 1.1 + 0.08;
	vec2 l = smoothstep(vec2(0.30) - soft, vec2(0.30) + soft, abs(fract(at) - 0.5));
	float thread = mix(max(l.x, l.y), 0.48, clamp(max(wide.x, wide.y) * 1.5 - 0.2, 0.0, 1.0));
	ALBEDO = mix(vec3(0.004, 0.005, 0.007), vec3(0.055, 0.062, 0.075), thread);
	METALLIC = 0.3;
	ROUGHNESS = mix(0.75, 0.42, thread);
	SPECULAR = 0.35;
}
