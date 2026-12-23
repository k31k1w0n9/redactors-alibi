class_name LedgerBatchResource
extends Resource

@export var batch_id: StringName = &""
@export var title_key: StringName = &""
@export var clause_keys: PackedStringArray = PackedStringArray()
@export var option_sets: Array[PackedStringArray] = []
@export var expected_option_ids: Array[StringName] = []


## Returns strictly the count of mismatched clauses (0 = valid batch lock).
## Prevents brute-force solving by never leaking which specific clause failed.
func evaluate_batch(selected: Array[StringName]) -> int:
	if selected.size() != expected_option_ids.size():
		return expected_option_ids.size()
	var mismatches: int = 0
	for i: int in range(expected_option_ids.size()):
		if selected[i] != expected_option_ids[i]:
			mismatches += 1
	return mismatches


func is_batch_valid(selected: Array[StringName]) -> bool:
	return evaluate_batch(selected) == 0
