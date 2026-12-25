class_name Office304Look
extends RefCounted

## One table for the light of Office 304. Change a number here, nothing else.
## Matched by eye and by measured colours to target picture 1 (docs/visual_targets).
const LOOK: Dictionary = {
	"pendant_energy": 5.6, "pendant_color": Color(0.930, 0.950, 0.965), "pendant_range": 7.5, "pendant_attenuation": 1.35, "pendant_size": 0.05,
	# what the deep metal shade does to the light: full below cut_low degrees, nothing above cut_high, so the light on the wall has an edge
	"cut_high": -25.0, "cut_low": -38.0, "spill": 0.19, "side": 0.0, "side_pow": 0.6, "down": 0.56,
	"air_height": 0.86, "air_angle": 40.0, "air_strength": 0.150, "through_energy": 1.5,
	"bounce_energy": 0.12, "bounce_color": Color(0.725, 0.812, 0.871),
	"lamp_energy": 0.10, "lamp_color": Color(1.0, 0.141, 0.078), "lamp_down_energy": 3.4, "lamp_down_color": Color(1.0, 0.165, 0.094),
	"shade_glow": 0.80, "shade_inside_glow": 0.35, "lamp_bulb_glow": 1.4, "pendant_bulb_glow": 3.0, "pendant_inside_glow": 0.26, "pendant_inside_color": Color(0.60, 0.73, 0.81),
	"letters_glow": 0.16, "pale_wall_energy": 3.4,
	"corridor_energy": 0.55, "corridor_color": Color(0.725, 0.816, 0.871), "corridor_top_energy": 2.8,
	"gi_energy": 0.25,
}


## Soft light map for the pendant lamp. Built in code, so there is no picture file to keep in step.
static func shade_map(look: Dictionary = LOOK) -> ImageTexture:
	var w: int = 256
	var h: int = 128
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGB8)
	for y: int in range(h):
		var elevation: float = -90.0 + 180.0 * (float(y) + 0.5) / float(h) # Godot reads an omni map upside down
		var cut: float = smoothstep(float(look["cut_high"]), float(look["cut_low"]), elevation)
		var level: float = float(look["spill"]) + (1.0 - float(look["spill"])) * cut
		var under: float = lerpf(float(look["down"]), 1.0, smoothstep(-65.0, -25.0, elevation))
		var side_mix: float = float(look["side"]) * smoothstep(-70.0, -25.0, elevation)
		for x: int in range(w):
			var azimuth: float = TAU * (float(x) + 0.5) / float(w)
			var away: float = pow(0.5 - 0.5 * cos(azimuth), float(look["side_pow"]))
			if look.has("right_cut_high"): # the glass bay: sharper and higher edge on the pillar side (+x)
				var right: float = smoothstep(0.25, 0.75, 0.5 + 0.5 * sin(azimuth) * float(look["right_sign"]))
				var cut_r: float = smoothstep(float(look["right_cut_high"]), float(look["right_cut_low"]), elevation)
				level = (float(look["spill"]) + (1.0 - float(look["spill"])) * lerpf(cut, cut_r, right)) * lerpf(1.0, float(look["right_level"]), right)
			var v: float = clampf(level * under * (1.0 - side_mix * away), 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
