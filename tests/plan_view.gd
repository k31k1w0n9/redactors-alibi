extends RefCounted

## Rooms seen from above, in metres: x to the right, y = z of the room, towards the viewer.
## Keiki, 26 December 2026: "The sofa shouldnt be sticking close to the book shelves seems odd, and the coffee table should be in front of
## sofa not next to". The sizes of real offices are in look/furniture-rules.md of the project files.

const WALK: float = 0.75                 # a person can walk between two big pieces
const SQUEEZE: float = 0.60              # the least: one person, sideways past an open drawer
const A_DRAWER: float = 0.55             # an open drawer of a file cabinet
const TO_THE_SOFA := Vector2(0.35, 0.90) # from the seat of a sofa to the low table in front of it
const BEHIND_A_DESK: float = 1.07        # free floor behind a desk, so that the chair can roll back


## The floor that a piece covers. Things on a wall count too, unless they hang over `below`
static func covers(piece: Node3D, below: float = 1.2) -> Rect2:
	var out := Rect2()
	var first: bool = true
	var parts: Array[Node] = piece.find_children("*", "MeshInstance3D", true, false)
	if piece is MeshInstance3D:
		parts.append(piece)
	for n: Node in parts:
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		if box.position.y > below:
			continue
		var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		out = flat if first else out.merge(flat)
		first = false
	return out


## The free floor between two pieces, 0 when they touch
static func between(a: Rect2, b: Rect2) -> float:
	var x: float = maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0)
	var y: float = maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0)
	return Vector2(x, y).length()
