class_name ClueResource
extends Resource

enum Kind { PHYSICAL, DIGITAL, PAPER, TESTIMONY }

@export var clue_id: StringName = &""
@export var title_key: StringName = &""
@export var summary_key: StringName = &""
@export var kind: Kind = Kind.PHYSICAL
@export var zone_id: StringName = &"ZONE_304"
@export var linked_ids: Array[StringName] = [] # the strings that are right on the board. No screen shows them
@export var is_public_known: bool = false


## Where the clue comes from, in plain words.
func get_place_text() -> String:
	match zone_id:
		&"ZONE_304":
			return "Office 304"
		&"ZONE_302":
			return "Hall and Novak's closet"
		&"ZONE_305":
			return "Office 305"
		&"BAY":
			return "Interview"
		_:
			return "From the files"
