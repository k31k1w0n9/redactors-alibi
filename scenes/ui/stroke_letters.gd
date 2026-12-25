class_name StrokeLetters
extends RefCounted

## Two original alphabets, drawn as pen strokes: typewriter letters and Hale's handwriting.
## Strokes can be drawn part by part, so the handwriting appears the way a hand writes it.
## Typed: everything on an English typewriter that the game needs. By hand: only the letters that somebody writes.
## Others fall back to the normal font (see missing()).
##
## One letter is a list of strokes. Units: 0 = the line the letters stand on, 600 = one typewriter step.
## "~x y x y ..." is a soft curve through the points, "-x y x y ..." has straight lines, "." is a dot.

const STEP: float = 600.0
const HALE: float = 0.16                    # how far the hand leans
const VICTOR: float = -0.05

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
	"A": ["-160 560 330 560 530 0", "-290 560 75 0", "-150 200 455 200", "-15 0 200 0", "-395 0 590 0"],
	"B": ["-50 560 320 560", "~320 560 430 535 465 430 430 335 320 300", "-130 300 330 300", "~330 300 460 275 515 155 460 30 330 0", "-330 0 50 0", "-130 560 130 0"],
	"C": ["~500 400 440 520 320 572 190 530 100 410 75 280 100 145 195 25 325 -8 440 35 520 120", "-500 560 500 390"],
	"D": ["-50 560 290 560", "~290 560 430 520 510 400 525 280 505 150 425 35 290 0", "-290 0 50 0", "-130 560 130 0"],
	"E": ["-50 560 500 560 500 420", "-130 560 130 0", "-130 300 340 300", "-340 370 340 230", "-50 0 520 0 520 150"],
	"F": ["-55 560 520 560 520 420", "-150 560 150 0", "-150 295 350 295", "-350 365 350 225", "-55 0 285 0"],
	"G": ["~490 400 430 520 315 572 190 530 100 410 75 280 100 145 195 25 315 -8 420 20 490 75", "-490 560 490 390", "-330 250 560 250", "-490 250 490 60"],
	"I": ["-120 560 480 560", "-300 560 300 0", "-120 0 480 0"],
	"J": ["-230 560 540 560", "-430 560 430 150", "~430 150 400 40 290 -8 175 20 110 110 100 190"],
	"K": ["-50 560 230 560", "-130 560 130 0", "-50 0 230 0", "-360 560 535 560", "-450 560 130 230", "-250 300 460 0", "-375 0 560 0"],
	"L": ["-55 560 300 560", "-165 560 165 0", "-55 0 510 0 510 190"],
	"N": ["-35 560 150 560 470 0 470 560", "-370 560 560 560", "-130 560 130 0", "-40 0 225 0"],
	"O": ["~300 572 180 525 90 400 70 280 92 150 180 35 300 -8 420 35 508 150 530 280 510 400 420 525 300 572"],
	"P": ["-55 560 330 560", "~330 560 460 530 510 410 455 290 330 250", "-330 250 140 250", "-140 560 140 0", "-55 0 285 0"],
	"Q": ["~300 572 180 525 90 400 70 280 92 150 180 35 300 -8 420 35 508 150 530 280 510 400 420 525 300 572", "-300 -8 220 -115", "~220 -115 300 -70 390 -115 490 -90"],
	"S": ["~465 420 410 530 300 572 180 540 115 440 150 345 300 295 440 245 495 150 430 35 300 -8 165 30 100 140", "-470 560 470 410", "-98 0 98 150"],
	"U": ["-30 560 230 560", "-375 560 570 560", "-125 560 125 180", "~125 180 160 50 300 -8 440 50 475 180", "-475 180 475 560"],
	"V": ["-20 560 235 560", "-365 560 580 560", "-95 560 300 0 505 560"],
	"W": ["-10 560 200 560", "-400 560 590 560", "-70 560 165 0 300 400 435 0 530 560"],
	"X": ["-50 560 245 560", "-355 560 550 560", "-35 0 245 0", "-355 0 565 0", "-125 560 480 0", "-475 560 120 0"],
	"Y": ["-30 560 235 560", "-365 560 570 560", "-110 560 300 270 490 560", "-300 270 300 0", "-175 0 425 0"],
	"Z": ["-110 420 110 560 480 560 95 0 500 0 500 150"],
	"f": ["~500 540 440 598 370 600 280 570 240 480 240 440", "-240 460 240 0", "-95 415 440 415", "-95 0 410 0"],
	"g": ["~450 215 425 330 365 400 265 425 155 390 90 300 78 212 95 110 160 25 265 0 370 28 430 110 450 215", "-540 415 450 415 450 -60", "~450 -60 430 -130 360 -175 260 -178 140 -160"],
	"j": ["-160 415 380 415 380 -50", "~380 -50 360 -130 290 -175 200 -175 100 -150", ".370 575"],
	"p": ["~145 210 170 330 230 400 330 425 440 390 510 300 522 210 505 110 435 20 330 -6 225 25 165 105 145 210", "-55 415 145 415 145 -170", "-55 -170 275 -170"],
	"q": ["~455 210 430 330 370 400 270 425 160 390 90 300 78 210 95 110 165 20 270 -6 375 25 435 105 455 210", "-545 415 455 415 455 -170", "-325 -170 545 -170"],
	"u": ["-55 415 145 415 145 150", "~145 150 165 45 255 -6 350 10 430 90 455 160", "-345 415 455 415 455 0 545 0"],
	"v": ["-40 415 240 415", "-360 415 560 415", "-120 415 300 0 480 415"],
	"w": ["-20 415 200 415", "-400 415 580 415", "-85 415 190 0 300 300 410 0 515 415"],
	"x": ["-70 415 240 415", "-350 415 520 415", "-45 0 235 0", "-355 0 555 0", "-130 415 470 0", "-455 415 120 0"],
	"y": ["-45 415 240 415", "-365 415 560 415", "-125 415 315 0", "~480 415 315 0 240 -130 170 -172 70 -165"],
	"z": ["-105 310 105 415 480 415 100 0 495 0 495 110"],
	"1": ["~150 470 240 500 310 575", "-310 575 310 0", "-120 0 500 0"],
	"2": ["~110 420 140 520 240 575 370 560 455 460 430 340 320 220 190 110 105 0", "-105 0 490 0 490 90"],
	"4": ["-390 575 85 170 520 170", "-390 575 390 0", "-270 0 500 0"],
	"5": ["-450 560 150 560 130 310", "~130 310 230 365 350 360 460 280 480 170 440 50 320 -6 190 10 100 95"],
	"6": ["~430 530 320 560 200 460 120 310 105 170 160 40 300 -6 430 40 485 165 440 290 320 340 200 300 120 200"],
	"7": ["-110 430 110 560 490 560 260 0"],
	"8": ["~300 310 170 360 130 450 180 545 300 575 420 545 470 450 430 360 300 310 150 240 105 140 165 25 300 -6 435 25 495 140 450 240 300 310"],
	"9": ["~170 40 280 8 400 110 480 260 495 400 440 530 300 576 170 530 115 405 160 280 280 230 400 270 480 370"],
	",": [".290 14", "~310 14 300 -60 240 -120"],
	":": [".300 340", ".300 14"],
	"'": ["-300 600 290 430"],
	"?": ["~140 440 170 540 290 585 410 550 460 450 410 340 320 270 300 170", ".300 14"],
	"!": ["-300 590 300 170", ".300 14"],
	"-": ["-130 230 470 230"],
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
	"A": [500, "~40 0 150 330 300 700 335 560 375 250 430 10", "~110 240 260 268 450 252"],
	"l": [190, "~45 100 130 380 190 640 130 720 70 600 68 200 110 18 195 70"],
	"a": [345, "~240 270 140 300 55 190 60 60 130 8 210 80 250 270", "~250 270 235 100 285 8 365 70"],
	"?": [330, "~60 560 130 690 250 690 290 570 200 440 160 300 150 210", ".145 20"],
	"b": [335, "~75 700 66 420 58 140 70 60", "~62 150 110 270 190 300 262 220 255 95 175 8 95 25 62 90"],
	"c": [285, "~238 235 185 302 95 270 48 150 82 32 168 5 250 48 300 105"],
	"f": [285, "~262 610 215 712 135 650 118 420 116 120 92 -170", "-35 300 245 312"],
	"g": [335, "~236 262 150 304 60 215 56 80 130 10 212 85 242 272", "~242 272 244 60 222 -150 135 -236 50 -170"],
	"h": [355, "~72 700 66 420 60 150 50 6", "~58 130 125 268 208 304 256 228 246 80 282 8 345 38 378 88"],
	"i": [185, "~62 290 60 130 84 14 138 26 195 92", ".84 440"],
	"k": [325, "~72 700 66 420 60 150 50 6", "~232 292 165 205 78 142", "~118 168 180 92 235 14 290 14 335 70"],
	"p": [345, "~62 292 62 60 46 -232", "~60 190 118 284 200 302 262 214 244 72 168 6 92 26 60 92"],
	"s": [250, "~205 262 142 304 72 268 82 202 156 152 198 84 150 10 78 6 34 48"],
	"t": [265, "~128 545 112 300 110 90 146 10 212 34 272 92", "-32 372 236 386"],
	"u": [365, "~42 290 50 116 96 10 172 24 238 140 254 288", "~254 288 246 100 284 8 348 38 382 88"],
	"v": [315, "~34 286 72 150 118 10 176 120 228 292 292 262 335 280"],
	"w": [470, "~34 288 52 112 104 10 170 90 208 262", "~208 262 222 84 280 8 352 116 384 288 438 262 482 278"],
	"y": [345, "~40 288 50 128 104 36 178 78 240 286", "~240 286 242 60 214 -150 126 -236 44 -172"],
	"D": [600, "~128 688 124 350 104 14", "~58 682 250 704 432 616 520 430 494 196 372 48 196 0 60 16"],
	"I": [270, "~150 690 146 350 126 10", "-62 690 240 700", "-34 8 226 16"],
	"M": [660, "~52 8 92 340 134 688", "~134 688 214 400 296 170 388 400 486 690", "~486 690 520 340 556 10"],
	"N": [600, "~62 8 90 340 126 688", "~126 688 236 430 352 180 462 12", "~462 12 490 340 524 704"],
	"S": [470, "~404 598 326 702 188 688 116 570 176 432 306 328 360 188 288 40 150 6 46 92"],
	"V": [540, "~42 690 124 350 214 14 318 340 430 700"],
	"W": [720, "~42 690 92 340 172 14 270 260 338 520", "~338 520 388 250 462 14 568 330 668 700"],
}


## All strokes of one line of text. "at" is the left end of the line the letters stand on, "scale" is px per unit.
## Every stroke: {"points": PackedVector2Array, "dot": bool}
## "slant" is how far a handwritten letter leans to the right. Hale leans, Victor stands almost straight.
static func write(text: String, at: Vector2, scale: float, by_hand: bool, spacing: float = 1.0, slant: float = HALE) -> Array[Dictionary]:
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
					p.x += p.y * slant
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


## Draws one line of typed letters at once. "at" is the left end of the line the letters stand on.
static func type_line(on: CanvasItem, text: String, at: Vector2, scale: float, thick: float, color: Color, spacing: float = 1.0) -> void:
	var n: int = 0
	for s: Dictionary in write(text, at, scale, false, spacing):
		n += 1
		draw_stroke(on, s, thick, Color(color, color.a * (0.93 if n % 5 != 0 else 0.80))) # the ribbon is not new


static func draw_stroke(on: CanvasItem, s: Dictionary, thick: float, color: Color, by_hand: bool = false) -> void:
	var points: PackedVector2Array = s["points"]
	if points.is_empty():
		return
	if s["dot"] or points.size() == 1:
		on.draw_circle(points[0], thick * (0.62 if by_hand else 0.72), color, true, -1.0, true)
		return
	if not by_hand:
		on.draw_polyline(points, color, thick, true)
	else: # a pen that is pressed down gets wider, and thin where it is fast
		for i: int in range(1, points.size()):
			var d: Vector2 = points[i] - points[i - 1]
			var w: float = thick * lerpf(0.62, 1.08, absf(d.normalized().dot(Vector2(0.35, 0.94))))
			on.draw_line(points[i - 1], points[i], color, w, true)
			on.draw_circle(points[i], w * 0.5, color, true, -1.0, true)
	for p: Vector2 in [points[0], points[-1]]:
		on.draw_circle(p, thick * 0.5, color, true, -1.0, true)


## How long a pen needs for one stroke, in px.
static func stroke_length(s: Dictionary) -> float:
	var points: PackedVector2Array = s["points"]
	var sum: float = 12.0 if s["dot"] else 0.0
	for i: int in range(1, points.size()):
		sum += points[i].distance_to(points[i - 1])
	return sum


## All strokes together. "lift" px between two strokes: the pen needs a moment in the air.
static func length(strokes: Array, lift: float = 40.0) -> float:
	var sum: float = 0.0
	for s: Dictionary in strokes:
		sum += stroke_length(s) + lift
	return sum


## The first bit of a stroke.
static func part(s: Dictionary, long: float) -> Dictionary:
	var points: PackedVector2Array = s["points"]
	var out := PackedVector2Array([points[0]])
	var left: float = long
	for i: int in range(1, points.size()):
		var step: float = points[i].distance_to(points[i - 1])
		if step >= left:
			out.append(points[i - 1].lerp(points[i], left / maxf(step, 0.001)))
			break
		out.append(points[i])
		left -= step
	return {"points": out, "dot": s["dot"]}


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
