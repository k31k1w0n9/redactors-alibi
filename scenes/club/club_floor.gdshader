shader_type spatial;
// Long wooden boards along the strip. Every board takes another part of the wood picture and has its own brightness.
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float board_wide = 0.160;
uniform float board_long = 3.0;
varying vec3 place;
#include "res://scenes/club/club_patch.gdshaderinc"
#include "res://scenes/club/club_shade.gdshaderinc"
uniform float shade_strong = 0.70; // how dark the soft shadow of a person is
uniform float patch_cool = 0.70; // moonlight takes the warm colour out of the wood: 0 = only wood colour, 1 = only the colour of the light
uniform vec3 patch_colour = vec3(0.140, 0.158, 0.190); // what a patch adds on old wood
uniform float sheen = 0.11; // the old varnish gives back a little of the windows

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
	vec3 here = place + patch_from;
	vec2 left = light_left(here);
	c *= 1.0 - 0.60 * gap;
	ALBEDO = c * mix(1.0 - shade_strong, 1.0, left.y);
	NORMAL_MAP = texture(wood_normal, uv).rgb;
	NORMAL_MAP_DEPTH = 0.10;
	ROUGHNESS = mix(0.50, 0.56, own) + 0.3 * gap;
	SPECULAR = 0.34;
	vec3 way = normalize(here - (CAMERA_POSITION_WORLD - (MODEL_MATRIX[3].xyz - patch_from)));
	float flat_look = pow(1.0 - clamp(-way.y, 0.0, 1.0), 3.0);
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 lit = mix(c * patch_light, patch_colour * grey * 7.0, patch_cool);
	EMISSION = lit * patch_strong * patch_of(here) * left.x;
	EMISSION += vec3(0.42, 0.60, 0.86) * sheen * (0.25 + flat_look) * windows_on(here, way, 0.16) * mix(0.75, 1.1, own) * (1.0 - gap) * mix(0.45, 1.0, left.y);
}
