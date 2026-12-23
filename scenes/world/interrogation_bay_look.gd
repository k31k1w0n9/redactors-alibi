class_name InterrogationBayLook
extends RefCounted

## One table for the light of the glass bay. Matched to target picture 3. Change a number here, nothing else.
const LOOK: Dictionary = {
	"pendant_energy": 3.0, "pendant_color": Color(0.918, 0.949, 0.973), "pendant_range": 8.0, "pendant_attenuation": 1.25, "pendant_size": 0.05,
	"cut_high": 4.0, "cut_low": -14.0, "right_cut_high": 5.0, "right_cut_low": -2.0, "right_level": 0.85, "right_sign": 1.0, "spill": 0.14, "side": 0.0, "side_pow": 1.0, "down": 0.55,
	"pendant_bulb_glow": 3.0, "pendant_inside_glow": 0.85, "pendant_inside_color": Color(0.60, 0.73, 0.81),
	"bounce_pos": Vector3(0.15, 1.05, 0.75), "bounce_color": Color(0.85, 0.88, 0.90), "bounce_energy": 0.10,
	"face_pos": Vector3(0.50, 1.74, 1.40), "face_color": Color(0.95, 0.95, 0.95), "face_energy": 0.95,
	"fill_pos": Vector3(-1.25, 1.35, 1.55), "fill_color": Color(0.93, 0.95, 0.97), "fill_energy": 1.7,
	"gi_energy": 0.30, "ambient": 0.75, "rib_edge": 0.74, "rib_dark": 0.42, "rib_light": 0.26, "crack_glow": 0.30,
}
