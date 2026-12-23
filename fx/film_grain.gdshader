shader_type canvas_item;
render_mode blend_mix;

uniform float grain_strength : hint_range(0.0, 0.15) = 0.045;
uniform float vignette_strength : hint_range(0.0, 0.7) = 0.28;
uniform vec4 vignette_color : source_color = vec4(0.039, 0.059, 0.078, 1.0); // #0A0F14

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	float t = floor(fract(TIME * 0.137) * 24.0) * 1.37;
	float noise = hash12(UV * 1024.0 + vec2(t * 17.3, t * 29.1)) - 0.5;
	vec2 centered = UV - vec2(0.5);
	float vig = smoothstep(0.32, 0.85, length(centered * vec2(1.12, 1.0))) * vignette_strength;
	float grain_alpha = abs(noise) * grain_strength;
	vec3 grain_rgb = vec3(noise > 0.0 ? 0.86 : 0.04);
	float total = grain_alpha + vig;
	// two thin layers in one: even dark corners, plus fine grain (before, the grain got strong in the corners)
	COLOR = vec4((grain_rgb * grain_alpha + vignette_color.rgb * vig) / max(total, 0.0001), clamp(total, 0.0, 0.55));
}
