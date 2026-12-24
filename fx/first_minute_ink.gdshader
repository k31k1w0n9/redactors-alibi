shader_type canvas_item;
// Marker ink on paper: the edge follows the fibres, and a fast stroke leaves a little paper free.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D fibres : repeat_enable, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 px = SCREEN_UV / SCREEN_PIXEL_SIZE;
	vec2 bend = vec2(texture(fibres, px / 260.0).r, texture(fibres, px / 260.0 + 0.37).r) - 0.5;
	vec4 c = textureLod(screen_texture, SCREEN_UV + bend * 3.6 * SCREEN_PIXEL_SIZE, 0.0);
	float fine = texture(fibres, vec2(px.x / 420.0, px.y / 46.0)).r;
	float body = smoothstep(0.30, 0.62, c.a + (fine - 0.5) * 0.22);
	COLOR = vec4(mix(vec3(0.011, 0.012, 0.016), vec3(0.034, 0.036, 0.046), fine * 0.6), body * strength * COLOR.a);
}
