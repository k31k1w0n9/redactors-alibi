class_name StrokeLetters
extends RefCounted

## Two original alphabets, drawn as pen strokes: typewriter letters and Hale's handwriting.
## Strokes can be drawn part by part, so the handwriting appears the way a hand writes it.
## Only the letters that the game needs are here. Others fall back to the normal font (see missing()).
##
## One letter is a list of strokes. Units: 0 = the line the letters stand on, 600 = one typewriter step.
## "~x y x y ..." is a soft curve through the points, "-x y x y ..." has straight lines, "." is a dot.

const STEP: float = 600.0

const TYPED: Dictionary = {
	"T": ["-70 420 70 560 530 560 530 420", "-300 560 300 0", "-200 0 400 0"],
	"R": ["-55 560 330 560", "~330 560 440 535 470 430 440 325 330 300", "-330 300 130 300", "-130 560 130 0", "-55 0 215 0", "-310 300 480 0 555 0"],
	"H": ["-130 560 130 0", "-470 560 470 0", "-130 290 470 290", "-55 560 205 560", "-395 560 545 560", "-55 0 205 0", "-395 0 545 0"],
	"M": ["-35 560 110 560 300 230 490 560 565 560", "-110 560 110 0", "-490 560 490 0", "-35 0 195 0", "-405 0 565 0"],
	"h": ["-65 600 140 600 140 0", "~140 285 200 385 310 425 420 390 455 285 455 270", "-455 280 455 0", "-55 0 225 0", "-380 0 540 0"],
	"n": ["-65 415 140 415 140 0", "~140 285 200 385 310 425 420 390 455 285 455 270", "-455 280 455 0", "-55 0 225 0", "-380 0 540 0"],
	"m": ["-20 415 95 415 95 0", "~95 300 130 395 200 420 275 395 305 300", "-305 310 305 0", "~305 300 340 395 410 420 485 395 515 300", "-515 310 515 0", "-20 0 165 0", "-285 0 370 0", "-500 0 590 0"],
	"r": ["-85 415 200 415 200 0", "~200 250 260 360 370 422 480 405 520 355", "-85 0 370 0"],
	"i": ["-150 415 305 415 305 0", "-100 0 510 0", ".300 575"],
	"l": ["-150 600 305 600 305 0", "-100 0 510 0"],
	"k": ["-65 600 150 600 150 0", "-150 175 420 415", "-335 415 520 415", "-255 268 460 0", "-60 0 235 0", "-375 0 545 0"],
	"d": ["~455 210 430 330 370 400 270 425 160 390 90 300 78 210 95 110 165 20 270 -6 375 25 435 105 455 210", "-375 600 455 600 455 0 540 0"],
	"b": ["~145 210 170 330 230 400 330 425 440 390 510 300 522 210 505 110 435 20 330 -6 225 25 165 105 145 210", "-60 600 145 600 145 0"],
	"o": ["~300 425 170 392 95 300 82 210 100 110 175 22 300 -6 425 22 500 110 518 210 505 300 430 392 300 425"],
	"c": ["~480 330 420 400 310 425 180 392 100 300 84 210 102 110 180 22 310 -6 420 12 505 80", "-480 415 480 310"],
	"e": ["-86 215 512 215", "~512 215 490 330 420 402 300 425 180 392 100 300 84 210 102 110 180 22 310 -6 420 10 500 62"],
	"t": ["-85 415 450 415", "-225 565 225 120", "~225 120 245 40 320 -4 410 4 505 55"],
	"s": ["~450 335 395 402 295 425 180 402 130 325 175 255 300 218 430 178 482 105 430 25 300 -6 170 18 108 92", "-452 415 452 312", "-106 0 106 108"],
	"a": ["~140 355 200 408 300 425 400 392 438 300 438 280", "-438 300 438 0 535 0", "~438 235 320 250 190 238 105 175 95 105 150 18 250 -6 360 30 438 130"],
	"0": ["~300 575 185 535 120 430 105 285 120 140 185 35 300 -6 415 35 480 140 495 285 480 430 415 535 300 575"],
	"3": ["~125 490 185 550 290 575 410 535 448 430 400 340 265 308", "~265 308 420 280 488 160 445 50 300 -6 180 12 98 80"],
	"/": ["-110 -70 490 640"],
	".": [".300 14"],
}

## Hand letters: the first number is how wide the letter is.
const HAND: Dictionary = {
	"G": [560, "~470 560 400 655 270 700 135 610 55 430 55 240 140 70 280 8 405 70 462 200 470 300", "~300 292 390 306 480 304 470 190 440 60"],
	"O": [600, "~330 700 180 640 70 460 60 250 160 60 320 10 470 120 540 340 480 580 340 702 260 690"],
	"o": [330, "~235 285 140 300 55 205 50 95 120 8 225 45 275 160 235 285 215 292", "~236 272 285 262 345 285"],
	"d": [350, "~255 255 160 305 60 215 50 90 125 6 220 70 268 220 300 520 318 730", "~318 730 288 420 268 140 295 18 350 25 390 70"],
	"n": [350, "~35 290 62 230 60 100 48 6", "~54 100 130 260 215 305 262 230 252 80 285 8 345 40 375 90"],
	"m": [500, "~35 290 62 230 60 100 48 6", "~54 100 120 255 190 300 228 225 214 20", "~220 110 280 258 350 302 392 225 385 70 418 8 480 45 510 90"],
	"e": [290, "~55 130 160 165 235 235 200 305 105 275 48 150 75 30 165 5 260 60 315 120"],
	"r": [265, "~45 295 66 220 62 100 50 6", "~56 120 105 235 180 300 262 292"],
	".": [170, ".40 12"],
}


## All strokes of one line of text. "at" is the left end of the line the letters stand on, "scale" is px per unit.
## Every stroke: {"points": PackedVector2Array, "dot": bool}
static func write(text: String, at: Vector2, scale: float, by_hand: bool, spacing: float = 1.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var x: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = text.hash()
	for i: int in range(text.length()):
		var letter: String = text[i]
		var strokes: Array = (HAND if by_hand else TYPED).get(letter, [])
		var width: float = STEP * spacing
		if by_hand:
			width = float(strokes[0]) if not strokes.is_empty() else 260.0
		var off := Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-9.0, 9.0)) # old machines and hands are never exact
		for s: Variant in strokes:
			if not s is String:
				continue
			var points: PackedVector2Array = _points(s)
			for k: int in range(points.size()):
				var p: Vector2 = points[k] + off
				if by_hand:
					p.x += p.y * 0.16 # the hand leans to the right
				points[k] = at + Vector2(x + p.x, -p.y) * scale
			out.append({"points": points, "dot": (s as String).begins_with(".")})
		x += width
	return out


static func width(text: String, scale: float, by_hand: bool, spacing: float = 1.0) -> float:
	var x: float = 0.0
	for letter: String in text:
		x += (float((HAND[letter] as Array)[0]) if HAND.has(letter) else 260.0) if by_hand else STEP * spacing
	return x * scale


## Is there a letter that this alphabet does not have? Then the text is drawn with the normal font.
static func missing(text: String, by_hand: bool) -> bool:
	for letter: String in text:
		if letter != " " and not (HAND if by_hand else TYPED).has(letter):
			return true
	return false


static func _points(stroke: String) -> PackedVector2Array:
	var numbers: PackedFloat64Array = stroke.substr(1).split_floats(" ")
	var corners := PackedVector2Array()
	for i: int in range(0, numbers.size() - 1, 2):
		corners.append(Vector2(numbers[i], numbers[i + 1]))
	if not stroke.begins_with("~") or corners.size() < 3:
		return corners
	var out := PackedVector2Array([corners[0]])
	var closed: bool = corners[0].distance_to(corners[-1]) < 1.0
	for i: int in range(corners.size() - 1):
		var before: Vector2 = corners[i - 1] if i > 0 else (corners[-2] if closed else corners[0])
		var after: Vector2 = corners[i + 2] if i + 2 < corners.size() else (corners[1] if closed else corners[-1])
		for k: int in range(1, 9):
			out.append(corners[i].cubic_interpolate(corners[i + 1], before, after, k / 8.0))
	return out
