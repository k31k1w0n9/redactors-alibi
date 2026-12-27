shader_type spatial;
// Long wooden boards along the strip. Every board takes another part of the wood picture and has its own brightness.
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float board_wide = 0.160;
uniform float board_long = 3.0;
varying vec3 place;
#include "res://scenes/club/club_patch.gdshaderinc"

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	place = VERTEX; // the hall may stand anywhere in the world
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

void fragment() {
	float row = floor(place.z / board_wide);
	float along = place.x / board_long + rnd(vec2(row, 3.0));
	float board = floor(along);
	vec2 in_board = vec2(fract(along) * board_long, fract(place.z / board_wide) * board_wide);
	float own = rnd(vec2(row, board));
	vec2 uv = vec2(place.x * 0.42 + own * 7.3, place.z * 1.25 + own * 3.1);
	vec3 c = texture(wood, uv).rgb * tint * mix(0.90, 1.03, own);
	float px = max(fwidth(place.z), 0.0004);
	float side = min(in_board.y, board_wide - in_board.y);
	float end = min(in_board.x, board_long - in_board.x);
	float gap = 1.0 - smoothstep(0.0012, 0.0012 + px * 1.5, side) * smoothstep(0.0010, 0.0010 + fwidth(place.x) * 1.5, end);
	gap *= clamp(0.0035 / px, 0.12, 1.0); // far away the thin gaps must not flicker
	ALBEDO = c * (1.0 - 0.60 * gap);
	NORMAL_MAP = texture(wood_normal, uv).rgb;
	NORMAL_MAP_DEPTH = 0.10;
	ROUGHNESS = mix(0.50, 0.56, own) + 0.3 * gap;
	SPECULAR = 0.34;
	EMISSION = ALBEDO * patch_light * patch_strong * patch_of(place + patch_from);
}
