class_name ClueInteractable3D
extends StaticBody3D

@export var clue_id: StringName = &""
@export var prompt_key: StringName = &""


func get_clue_id() -> StringName:
	return clue_id


func get_prompt_key() -> StringName:
	return prompt_key
