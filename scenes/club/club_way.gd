class_name ClubWay
extends ClueInteractable3D

## The way to the Civic Club: the map of the house on the wall in City Hall shows the white stone alley.
## It hangs over the clue "Door glass and map" and can only be used after Reyes and before the club. The first [E] still gives the clue.

const ID: StringName = &"club_map"
const BIG := Vector3(1.16, 0.88, 0.20) # a little thicker than the map itself, so it is in front


func _init() -> void:
	clue_id = ID
	prompt_key = &"CLUB_GO"
	name = "ClubWay"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = BIG
	shape.shape = box
	add_child(shape)
	collision_mask = 0
	collision_layer = 0


func _process(_delta: float) -> void:
	collision_layer = 1 if CaseState.needs_club() and CaseState.has_clue(&"P-08") else 0
