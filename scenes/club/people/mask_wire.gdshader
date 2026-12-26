shader_type spatial;
render_mode cull_disabled;
// The dark mesh of a mask. From near you see the wires, from far only a soft dark shine.
uniform vec3 steel : source_color = vec3(0.36, 0.375, 0.41);

void fragment() {
	vec2 p = UV / 0.0024; // one hole of the mesh is 2.4 mm wide
	vec2 px = fwidth(p);
	vec2 w = 1.0 - smoothstep(vec2(0.16), vec2(0.16) + px, abs(fract(p) - 0.5) * 1.0);
	float seen = clamp(1.0 - max(px.x, px.y) * 1.6, 0.0, 1.0);
	float net = mix(0.62, max(w.x, w.y), seen);
	ALBEDO = steel * mix(0.25, 1.0, net);
	METALLIC = 0.25;
	ROUGHNESS = 0.42;
	SPECULAR = 0.5 * net;
}
