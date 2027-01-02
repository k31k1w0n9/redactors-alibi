shader_type spatial;
// The skin of Mr. Varga's head. Light and shadow are painted on it, like on all the other people.
// The hall is blue, so the lit side gets a warm tint, or it looks grey. The painted shadow side is warm already: the same tint would make it red like a brick.
// Measured beside Keiki's picture 01 and beside Sterling and Reyes in their talks: docs/club/club-light.md, part 9.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool own_colours = false; // no picture: the colour of the points
uniform vec3 lit : source_color = vec3(0.885, 0.793, 0.775);
uniform vec3 shade : source_color = vec3(0.850, 0.795, 0.790);

void fragment() {
	vec3 c = own_colours ? mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045))) : texture(picture, UV).rgb;
	ALBEDO = c * mix(shade, lit, smoothstep(0.14, 0.40, dot(c, vec3(0.30, 0.59, 0.11))));
	ROUGHNESS = 0.7;
	SPECULAR = 0.4;
}
