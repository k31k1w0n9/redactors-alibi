shader_type canvas_item;

// Your own mask comes down in front of your eyes: first its dark edge, then the wire.
uniform float down : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = FRAGCOORD.xy;
	float middle = abs(UV.x - 0.5) * 2.0;
	float edge = mix(-0.35, 1.25, down) - 0.16 * middle * middle; // the lower edge of the mask, round like a face
	float inside = smoothstep(edge + 0.006, edge - 0.006, UV.y);
	float rim = smoothstep(edge - 0.075, edge - 0.045, UV.y) * inside;
	vec2 cell = abs(fract(at / 9.0) - 0.5) * 2.0;
	float wire = max(smoothstep(0.62, 0.86, cell.x), smoothstep(0.62, 0.86, cell.y));
	float around = smoothstep(0.55, 1.25, length((UV - vec2(0.5, 0.48)) * vec2(2.0, 2.0)));
	float dark = max(max(rim, wire * 0.55), around * 0.85);
	COLOR = vec4(vec3(0.012, 0.018, 0.028), dark * inside + 0.10 * inside * (1.0 - dark));
}
