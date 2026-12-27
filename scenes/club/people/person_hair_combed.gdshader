shader_type spatial;
// Combed hair lies flat in many layers. The strips are drawn one after the other, from the neck to the forehead, so they need no depth and never cut into each other.
render_mode cull_disabled, unshaded, depth_draw_never;
#define COMBED
#include "res://scenes/club/people/person_hair.gdshaderinc"
