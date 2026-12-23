extends Node

signal integrity_changed(current: int, max_value: int)
signal clue_discovered(clue_id: StringName)
signal batch_locked(batch_id: StringName)
signal glass_state_changed(suspect_id: StringName, state: StringName)
signal optical_clarity_changed(clarity: float)
signal board_links_changed()
signal bait_tags_updated()

const MAX_INTEGRITY: int = 4
const INITIAL_DIGITAL_CLUES: Array[StringName] = [
	&"D-01",
	&"D-02",
	&"D-03",
	&"D-04",
	&"D-05",
	&"D-06",
]
const REQUIRED_BATCH_IDS: Array[StringName] = [
	&"BATCH_1",
	&"BATCH_2",
	&"BATCH_3",
]

var integrity: int = MAX_INTEGRITY
var optical_clarity: float = 0.0
var discovered_clues: Array[StringName] = []
var locked_batches: Array[StringName] = []
var board_links: Array[Dictionary] = []
var flags: Dictionary[StringName, Variant] = {}
var current_glass_states: Dictionary[StringName, StringName] = {
	&"reyes": &"COMPOSED",
	&"marsh": &"COMPOSED",
}


func _ready() -> void:
	_load_case_translation()
	reset_case()


func _load_case_translation() -> void:
	var compiled_path: String = "res://data/locale/case1_en.en.translation"
	if ResourceLoader.exists(compiled_path):
		var tr_res := load(compiled_path) as Translation
		if tr_res != null:
			TranslationServer.add_translation(tr_res)
			TranslationServer.set_locale("en")


func reset_case() -> void:
	integrity = MAX_INTEGRITY
	discovered_clues.clear()
	for clue_id: StringName in INITIAL_DIGITAL_CLUES:
		discovered_clues.append(clue_id)
	locked_batches.clear()
	board_links.clear()
	flags.clear()
	current_glass_states[&"reyes"] = &"COMPOSED"
	current_glass_states[&"marsh"] = &"COMPOSED"
	integrity_changed.emit(integrity, MAX_INTEGRITY)
	board_links_changed.emit()


func discover_clue(clue_id: StringName) -> bool:
	if clue_id == &"" or discovered_clues.has(clue_id):
		return false
	discovered_clues.append(clue_id)
	clue_discovered.emit(clue_id)
	return true


func has_clue(clue_id: StringName) -> bool:
	return discovered_clues.has(clue_id)


func apply_penalty(amount: int) -> void:
	integrity = maxi(0, integrity - maxi(0, amount))
	integrity_changed.emit(integrity, MAX_INTEGRITY)


func reset_beat_integrity() -> void:
	integrity = MAX_INTEGRITY
	integrity_changed.emit(integrity, MAX_INTEGRITY)


func lock_batch(batch_id: StringName) -> void:
	if not locked_batches.has(batch_id):
		locked_batches.append(batch_id)
		batch_locked.emit(batch_id)


func is_batch_locked(batch_id: StringName) -> bool:
	return locked_batches.has(batch_id)


func are_all_batches_locked() -> bool:
	for req: StringName in REQUIRED_BATCH_IDS:
		if not locked_batches.has(req):
			return false
	return true


func toggle_board_link(a: StringName, b: StringName) -> bool:
	if a == &"" or b == &"" or a == b:
		return false
	var first: StringName = a
	var second: StringName = b
	if String(a) > String(b):
		first = b
		second = a
	for i: int in range(board_links.size()):
		var link: Dictionary = board_links[i]
		if link.get("from", &"") == first and link.get("to", &"") == second:
			board_links.remove_at(i)
			board_links_changed.emit()
			return false
	board_links.append({"from": first, "to": second})
	board_links_changed.emit()
	return true


func set_optical_clarity(val: float) -> void:
	var clamped: float = clampf(val, 0.0, 1.0)
	if is_equal_approx(optical_clarity, clamped):
		return
	optical_clarity = clamped
	optical_clarity_changed.emit(optical_clarity)


func set_glass_state(suspect_id: StringName, state: StringName) -> void:
	current_glass_states[suspect_id] = state
	glass_state_changed.emit(suspect_id, state)


func get_glass_state(suspect_id: StringName) -> StringName:
	var raw: Variant = current_glass_states.get(suspect_id, &"COMPOSED")
	return StringName(str(raw))


func set_flag(key: StringName, val: Variant) -> void:
	flags[key] = val


func get_flag_bool(key: StringName, default_val: bool = false) -> bool:
	var raw: Variant = flags.get(key, default_val)
	return bool(raw)


func get_flag_name(key: StringName, default_val: StringName = &"") -> StringName:
	var raw: Variant = flags.get(key, default_val)
	return StringName(str(raw))


func complete_case1_honest_filing() -> void:
	flags[&"case1_report_filed"] = true
	flags[&"case1_report_leaked"] = true
	flags[&"reyes_status"] = &"RECANTED_BY_LEAK"
	flags[&"marsh_status"] = &"IMMUNITY_ACTIVE"
	flags[&"b14_voucher_state"] = &"MISSING_IN_TRANSIT"
	flags[&"mole_channel_exposed"] = &"REVIEW_BOARD_OUTBOX"
	bait_tags_updated.emit()
