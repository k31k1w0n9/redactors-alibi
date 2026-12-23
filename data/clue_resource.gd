class_name ClueResource
extends Resource

enum Kind { PHYSICAL, DIGITAL, PAPER, TESTIMONY }

@export var clue_id: StringName = &""
@export var title_key: StringName = &""
@export var summary_key: StringName = &""
@export var kind: Kind = Kind.PHYSICAL
@export var zone_id: StringName = &"ZONE_304"
@export var linked_ids: Array[StringName] = []
@export var is_public_known: bool = false
