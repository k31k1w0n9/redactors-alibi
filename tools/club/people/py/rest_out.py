"""writes scenes/fencing/fencer_rest.gd: where the joints are in the quiet pose"""
import sys; from teacher import *; from old_head import old_man as varga, OldHead as Head
T=len(sys.argv)>2; SMALL=T or WHO!='sterling'; p=varga() if T else Person(**FENCER); R=rest(p); f=lambda v:'Vector3(%.5f, %.5f, %.5f)'%tuple(v)
o=['extends RefCounted','',('## The quiet pose of Mr. Varga\'s body.' if T else f'## The quiet pose of the body of {WHO.capitalize()}.')+' Made by tools/club/people/rest_out.py, don\'t change it by hand.','## +x = the right side, y = up, -z = where the chest looks. y of a limb goes along it, z is the side where the knee or the elbow points.','','const JOINT: Dictionary = {']
o+=['\t&"%s": %s,'%(b,f(p.J[b])) for b in BODY]+['}','','static var FRAME: Dictionary[StringName, Transform3D] = {']
o+=['\t&"%s": Transform3D(%s, %s, %s, %s),'%(b,*[f(R[b][:3,i]) for i in range(4)]) for b in BODY]+['}','','''
static func long(from: StringName, to: StringName) -> float:
	return (JOINT[to] as Vector3).distance_to(JOINT[from])


## A frame at the first joint: y goes to the next one, z is the part of "side" across it.
static func frame(from: Vector3, to: Vector3, side: Vector3) -> Transform3D:
	var y: Vector3 = (to - from).normalized()
	var z: Vector3 = (side - y * side.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), from)


## Where the knee or the elbow is, when both ends are known.
static func bend(from: Vector3, to: Vector3, first: float, second: float, side: Vector3) -> Vector3:
	var way: Vector3 = to - from
	var d: float = clampf(way.length(), 0.05, first + second - 0.002)
	var dir: Vector3 = way.normalized()
	var along: float = (first * first - second * second + d * d) / (2.0 * d)
	var up: float = sqrt(maxf(0.0, first * first - along * along))
	return from + dir * along + (side - dir * side.dot(dir)).normalized() * up''','']

if T: H=Head(p); e=['const EYES: Array[Vector3] = ['+', '.join(f(q[0]+H.sits*[np.sign(q[0][0]),1,1]) for q in H.eye)+'] # from the head joint','']
if T: i=o.index('static var FRAME: Dictionary[StringName, Transform3D] = {'); o=o[:i]+e+o[i:]
if SMALL: o=o[:o.index('')+0]+o[1:next(i for i,l in enumerate(o) if 'static func long' in l)]
open(sys.argv[1],'w').write('\n'.join(o))
