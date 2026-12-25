shader_type spatial;
render_mode unshaded, shadows_disabled;

// White glass with a lamp inside: brightest where you look straight through it, softer at the edge, a little darker at the top.
uniform vec4 glass : source_color = vec4(0.86, 0.92, 0.96, 1.0);
uniform float glow : hint_range(0.0, 3.0) = 0.95;

varying float height;

void vertex() {
	height = NORMAL.y;
}

void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float soft = mix(0.42, 1.0, smoothstep(0.0, 0.85, face));
	ALBEDO = glass.rgb * glow * soft * mix(1.0, 0.72, smoothstep(0.1, 1.0, height));
}
