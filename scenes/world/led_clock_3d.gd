class_name LedClock3D
extends Node3D

## A small black clock of the 1990s with red digits that shine by themselves.
## Every digit has 7 bars, as such clocks do. It is an American clock: hours from 1 to 12, a dark first digit before 10, and AM or PM
## as two small words at the left, one of them lit. Set hours and minutes as text, and evening for PM.

const MODEL: String = "res://assets/environment/props/prop_led_clock.glb"
const DIGIT := Vector2(0.0235, 0.0400)      # metres
const BAR: float = 0.0050                   # how thick a bar is
const LEAN: float = 0.10                    # the digits lean a little to the right
const AT: Array[float] = [-0.0560, -0.0225, 0.0225, 0.0560]
const HALF_AT := Vector2(-0.0835, 0.0092)   # where AM begins. PM stands as far below the middle
const HALF_HIGH: float = 0.0056
const ON := Color(1.0, 0.022, 0.018)
const OFF := Color(0.052, 0.008, 0.009)
## Which bars shine: top, upper left, upper right, middle, lower left, lower right, bottom
const BARS: Dictionary = {
	"0": "1110111", "1": "0010010", "2": "1011101", "3": "1011011", "4": "0111010", "5": "1101011", "6": "1101111", "7": "1010010", "8": "1111111", "9": "1111011", " ": "0000000",
}

## The letters of AM and PM as straight lines: x, y -> x, y, one letter high
const LETTERS: Dictionary = {
	"A": [[0.0, 0.0, 0.36, 1.0], [0.36, 1.0, 0.72, 0.0], [0.13, 0.34, 0.59, 0.34]],
	"M": [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.41, 0.30], [0.41, 0.30, 0.82, 1.0], [0.82, 1.0, 0.82, 0.0]],
	"P": [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.56, 1.0], [0.56, 1.0, 0.56, 0.48], [0.56, 0.48, 0.0, 0.48]],
}

var hours: String = "7":
	set(v):
		hours = v
		_show()
var minutes: String = "04":
	set(v):
		minutes = v
		_show()
var evening: bool = false:                  # PM
	set(v):
		evening = v
		_show()

var _bars: Array[Array] = []
var _halves: Array[MeshInstance3D] = []     # AM, PM
var _lit := StandardMaterial3D.new()
var _dark := StandardMaterial3D.new()


func _init(glow: float = 2.2) -> void:
	name = "LedClock"
	for m: StandardMaterial3D in [_lit, _dark]:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
	_lit.albedo_color = Color(ON.r * glow, ON.g * glow, ON.b * glow)
	_dark.albedo_color = OFF


func _ready() -> void:
	add_child((load(MODEL) as PackedScene).instantiate())
	var face := Node3D.new() # the window leans back a little
	face.name = "Face"
	face.position = Vector3(0.0, 0.0385, 0.0396)
	face.rotation_degrees.x = -4.9
	add_child(face)
	var w: float = DIGIT.x * 0.5
	var h: float = DIGIT.y * 0.5
	for x: float in AT:
		var bars: Array[MeshInstance3D] = []
		for bar: Array in [[0.0, h, true], [-w, h * 0.5, false], [w, h * 0.5, false], [0.0, 0.0, true], [-w, -h * 0.5, false], [w, -h * 0.5, false], [0.0, -h, true]]:
			bars.append(_add(face, _bar(Vector2(x + float(bar[0]), bar[1]), DIGIT.x if bar[2] else h, bar[2])))
		_bars.append(bars)
	for y: float in [-h * 0.42, h * 0.42]:
		_add(face, _shape([Vector2(-0.0024, y - 0.0024), Vector2(0.0024, y - 0.0024), Vector2(0.0024, y + 0.0024), Vector2(-0.0024, y + 0.0024)])).material_override = _lit
	for half: Array in [["AM", HALF_AT.y], ["PM", -HALF_AT.y - HALF_HIGH]]:
		_halves.append(_add(face, _word(half[0], Vector2(HALF_AT.x, half[1]))))
	_show()


func _show() -> void:
	if _bars.is_empty():
		return
	var text: String = (hours.lpad(2, " ") + minutes.lpad(2, "0")).left(4)
	for i: int in range(4):
		var pattern: String = BARS.get(text[i], BARS[" "])
		for k: int in range(7):
			(_bars[i][k] as MeshInstance3D).material_override = _lit if pattern[k] == "1" else _dark
	_halves[0].material_override = _dark if evening else _lit
	_halves[1].material_override = _lit if evening else _dark


func _add(face: Node3D, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.add_child(mi)
	return mi


## One bar with pointed ends. long = from joint to joint
func _bar(at: Vector2, long: float, lies: bool) -> ArrayMesh:
	var l: float = long * 0.5 - 0.0005
	var t: float = BAR * 0.5
	var points: Array[Vector2] = [Vector2(-l, 0.0), Vector2(-l + t, -t), Vector2(l - t, -t), Vector2(l, 0.0), Vector2(l - t, t), Vector2(-l + t, t)]
	var out: Array[Vector2] = []
	for p: Vector2 in points:
		out.append(at + (p if lies else Vector2(-p.y, p.x)))
	return _shape(out)


## A small word in thin lines, which does not lean
func _word(text: String, at: Vector2) -> ArrayMesh:
	var v := PackedVector3Array()
	var x: float = at.x
	for letter: String in text:
		var wide: float = 0.0
		for l: Array in LETTERS[letter]:
			var a := Vector2(x + float(l[0]) * HALF_HIGH, at.y + float(l[1]) * HALF_HIGH)
			var b := Vector2(x + float(l[2]) * HALF_HIGH, at.y + float(l[3]) * HALF_HIGH)
			var along: Vector2 = (b - a).normalized() * HALF_HIGH * 0.085
			var side := Vector2(-along.y, along.x)
			var corners: Array[Vector2] = [a - along - side, b + along - side, b + along + side, a - along + side]
			for i: int in [0, 2, 1, 0, 3, 2]: # seen from the front
				v.append(Vector3(corners[i].x, corners[i].y, 0.0))
			wide = maxf(wide, maxf(float(l[0]), float(l[2])))
		x += (wide + 0.34) * HALF_HIGH
	return _mesh_of(v)


func _shape(points: Array[Vector2]) -> ArrayMesh:
	var v := PackedVector3Array()
	for i: int in range(1, points.size() - 1):
		for p: Vector2 in [points[0], points[i + 1], points[i]]: # seen from the front
			v.append(Vector3(p.x + p.y * LEAN, p.y, 0.0))
	return _mesh_of(v)


func _mesh_of(v: PackedVector3Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
