extends Node

signal integrity_changed(current: int, max_value: int)
signal clue_discovered(clue_id: StringName)
signal batch_locked(batch_id: StringName)
signal glass_state_changed(suspect_id: StringName, state: StringName)
signal optical_clarity_changed(clarity: float)
signal board_links_changed()
signal strings_tied(links: Array[Dictionary], new_hints: Array[StringName]) # all loose strings were right
signal bait_tags_updated()
signal case_changed(case_number: int)
signal phase_changed(phase_id: StringName)
signal redaction_draft_changed(risk: float, plausible: bool, active_bait_count: int)
signal toast_posted(message: String, is_alert: bool)

const MAX_INTEGRITY: int = 4
const STRINGS_PER_CHECK: int = 3 # like the 3 blanks on a page of the case book
const DEFAULT_SAVE_PATH: String = "user://redactors_alibi_save.json"

var save_path: String = DEFAULT_SAVE_PATH # tests write somewhere else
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
const CASE2_REQUIRED_BATCH_IDS: Array[StringName] = [
	&"C2_BATCH_1",
	&"C2_BATCH_2",
]
const CASE2_INITIAL_CLUES: Array[StringName] = [
	&"C2-01",
	&"C2-02",
	&"C2-03",
	&"C2-04",
	&"C2-05",
	&"C2-06",
	&"C2-07",
	&"C2-08",
]

## Remembers between games that Case 2 was reached, so the menu may offer it.
var progress_path: String = "user://progress.cfg"
## The real date and time of the player's very first black line, like "2026-12-25 01:32:10" (the computer's own clock).
## Only Case 5 will show it. Nothing else about the player or the computer is stored.
var first_line_at: String = ""
var _known_keys: Array[StringName] = []

var active_case: int = 1
var case_phase: StringName = &"C1_SWEEP"
var integrity: int = MAX_INTEGRITY
var optical_clarity: float = 0.0
var discovered_clues: Array[StringName] = []
var locked_batches: Array[StringName] = []
var board_links: Array[Dictionary] = [] # {"from", "to", "tied"}: tied strings were checked, they are right and stay
var found_hints: Array[StringName] = [] # what tied strings gave, see BoardHints
var people_met: Array[StringName] = [] # who hangs on the board with people, see People
var flags: Dictionary[StringName, Variant] = {}
var current_glass_states: Dictionary[StringName, StringName] = {
	&"reyes": &"COMPOSED",
	&"marsh": &"COMPOSED",
}

# Case 2 Redaction Desk state
var redaction_draft: Dictionary[StringName, StringName] = {
	&"bait_key": &"HONEST",
	&"bait_time_window": &"HONEST",
	&"bait_witness_lead": &"HONEST",
}
var plausibility_risk: float = 0.0
var plausibility_ok: bool = true
var report_warns_marsh: bool = true         # a line that is still true would tell her about the trap
var plausibility_warnings: PackedStringArray = PackedStringArray()
var active_bait_tags: Dictionary[StringName, StringName] = {}

# Command-pattern undo/redo history for Glass Partition Deduction Board links
var _board_undo_stack: Array[Dictionary] = []
var _board_redo_stack: Array[Dictionary] = []


func _ready() -> void:
	_load_case_translations()
	reset_case()


func _load_case_translations() -> void:
	for compiled_path: String in [
		"res://data/locale/case1_en.en.translation",
		"res://data/locale/case2_en.en.translation",
		"res://data/locale/opening_en.en.translation",
		"res://data/locale/club_en.en.translation",
	]:
		if ResourceLoader.exists(compiled_path):
			var tr_res := load(compiled_path) as Translation
			if tr_res != null:
				TranslationServer.add_translation(tr_res)
	TranslationServer.set_locale("en")


func reset_case() -> void:
	active_case = 1
	case_phase = &"C1_SWEEP"
	integrity = MAX_INTEGRITY
	discovered_clues.clear()
	for clue_id: StringName in INITIAL_DIGITAL_CLUES:
		discovered_clues.append(clue_id)
	locked_batches.clear()
	board_links.clear()
	found_hints.clear()
	people_met.clear()
	_board_undo_stack.clear()
	_board_redo_stack.clear()
	flags.clear()
	current_glass_states[&"reyes"] = &"COMPOSED"
	current_glass_states[&"marsh"] = &"COMPOSED"
	_reset_redaction_draft_values()
	first_line_at = str(_read_progress("first_line_at", ""))
	_known_keys.assign(_read_progress("known_keys", []))
	integrity_changed.emit(integrity, MAX_INTEGRITY)
	board_links_changed.emit()
	case_changed.emit(active_case)
	phase_changed.emit(case_phase)


func start_case2(preserve_board_links: bool = true) -> void:
	# Ensure Case 1 modular carryover flags exist even when jumping via Case Select
	if not get_flag_bool(&"case1_report_leaked"):
		complete_case1_honest_filing()
	flags[&"case1_leak_exposed"] = true
	_remember_case2()
	meet_everybody_from_the_desk()
	meet(&"reyes")
	meet(&"varga")
	active_case = 2
	integrity = MAX_INTEGRITY
	if not preserve_board_links:
		board_links.clear()
		_board_undo_stack.clear()
		_board_redo_stack.clear()
	for cid: StringName in CASE2_INITIAL_CLUES:
		if not discovered_clues.has(cid):
			discovered_clues.append(cid)
			clue_discovered.emit(cid)
	for req: StringName in CASE2_REQUIRED_BATCH_IDS:
		locked_batches.erase(req)
	_clear_case2_board()
	flags[&"case2_report_forged"] = false
	flags[&"case2_trap_sprung"] = false
	flags[&"case3_breach_triggered"] = false
	current_glass_states[&"marsh"] = &"COMPOSED"
	_reset_redaction_draft_values()
	case_phase = &"C2_BRIEFING"
	integrity_changed.emit(integrity, MAX_INTEGRITY)
	board_links_changed.emit()
	case_changed.emit(active_case)
	phase_changed.emit(case_phase)
	redaction_draft_changed.emit(plausibility_risk, plausibility_ok, active_bait_tags.size())


func _reset_redaction_draft_values() -> void:
	redaction_draft[&"bait_key"] = &"HONEST"
	redaction_draft[&"bait_time_window"] = &"HONEST"
	redaction_draft[&"bait_witness_lead"] = &"HONEST"
	plausibility_risk = 0.0
	plausibility_ok = true
	report_warns_marsh = true
	plausibility_warnings = PackedStringArray()
	active_bait_tags.clear()


func set_phase(new_phase: StringName) -> void:
	if case_phase == new_phase:
		return
	case_phase = new_phase
	phase_changed.emit(case_phase)


## The one thing the player should do next, in plain words.
func get_phase_objective() -> String:
	if active_case == 2:
		if get_flag_bool(&"case2_trap_sprung"):
			return "Case 2 is solved."
		if get_flag_bool(&"case2_report_forged"):
			return "Question Sterling [I]. Catch her using your report."
		if are_case2_batches_locked():
			return "Change your report [R]. Sterling must not find out about your trap."
		return "Read the new clues [T]. Then fill in your case book [Tab]."
	if get_flag_bool(&"case1_leak_exposed"):
		return "Sterling read your secret report. Go to your desk [R]."
	if get_flag_bool(&"case1_report_filed"):
		return "Sterling wants to see you [I]."
	if not has_clue(&"T-01"):
		return "Is the police report true? Look for clues. Then question Reyes [I]."
	if needs_club():
		return tr("CLUB_GOAL_GO")
	if not get_flag_bool(&"case1_marsh_cornered"):
		return "Ask Sterling why she closed the case [I]."
	if not are_all_batches_locked():
		return "Write down what really happened [Tab]."
	return "Send your report [Tab]."


## After Reyes, Sterling is at the Civic Club. You question her in her office only after you fenced with her there.
## A saved game where Sterling is caught already does not need the club any more.
func needs_club() -> bool:
	return active_case == 1 and has_clue(&"T-01") and not get_flag_bool(&"club_visited") and not get_flag_bool(&"case1_marsh_cornered") and not get_flag_bool(&"case1_report_filed")


## Wednesday evening: after the club, until your report is sent.
func is_evening() -> bool:
	return active_case == 1 and get_flag_bool(&"club_visited") and not get_flag_bool(&"case1_report_filed")


func is_case2_unlocked() -> bool:
	return active_case == 2 or get_flag_bool(&"case1_leak_exposed") or bool(_read_progress("case2_reached", false))


func _remember_case2() -> void:
	_write_progress("case2_reached", true)


## The first black line of all: only the first one counts, also over many games.
func remember_first_line() -> void:
	if first_line_at == "":
		first_line_at = Time.get_datetime_string_from_system(false, true)
		_write_progress("first_line_at", first_line_at)


func has_seen_first_minute() -> bool:
	return bool(_read_progress("first_minute_seen", false))


func remember_first_minute() -> void:
	_write_progress("first_minute_seen", true)


func has_seen_morning() -> bool:
	return bool(_read_progress("morning_seen", false))


func remember_morning() -> void:
	_write_progress("morning_seen", true)


## The key lines in Office 304: each one is gone for good once the player has used the key.
func knows_key(id: StringName) -> bool:
	return _known_keys.has(id)


func learn_key(id: StringName) -> void:
	if not _known_keys.has(id):
		_known_keys.append(id)
		_write_progress("known_keys", _known_keys)


## How many clues the player picked up in this case, without the papers that were there from the start.
func count_picked_up() -> int:
	return count_case1_discovered() - INITIAL_DIGITAL_CLUES.size()


func _read_progress(key: String, default_value: Variant) -> Variant:
	var cfg := ConfigFile.new()
	return cfg.get_value("progress", key, default_value) if cfg.load(progress_path) == OK else default_value


func _write_progress(key: String, value: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(progress_path) # keep what is already there
	cfg.set_value("progress", key, value)
	cfg.save(progress_path)


## Puts somebody on the board with people.
func meet(id: StringName) -> void:
	if People.has(id) and not people_met.has(id):
		people_met.append(id)


func has_met(id: StringName) -> bool:
	return people_met.has(id)


## For a player who skips the desk, and for games saved before there was a board.
func meet_everybody_from_the_desk() -> void:
	for id: StringName in People.AT_YOUR_DESK:
		meet(id)


func post_toast(message: String, is_alert: bool = false) -> void:
	toast_posted.emit(message, is_alert)


func discover_clue(clue_id: StringName) -> bool:
	if clue_id == &"" or discovered_clues.has(clue_id):
		return false
	discovered_clues.append(clue_id)
	clue_discovered.emit(clue_id)
	_recompute_case1_phase()
	return true


func has_clue(clue_id: StringName) -> bool:
	return discovered_clues.has(clue_id)


func get_discovered_clues_for_case(case_num: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for cid: StringName in discovered_clues:
		var s: String = String(cid)
		if case_num == 2:
			if s.begins_with("C2-"):
				out.append(cid)
		else:
			if not s.begins_with("C2-"):
				out.append(cid)
	return out


func count_case1_discovered() -> int:
	return get_discovered_clues_for_case(1).size()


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
		if active_case == 1:
			_recompute_case1_phase()
		elif active_case == 2 and are_case2_batches_locked() and case_phase == &"C2_BRIEFING":
			set_phase(&"C2_LEDGER_LOCKED")


func is_batch_locked(batch_id: StringName) -> bool:
	return locked_batches.has(batch_id)


func are_all_batches_locked() -> bool:
	for req: StringName in REQUIRED_BATCH_IDS:
		if not locked_batches.has(req):
			return false
	return true


func are_case2_batches_locked() -> bool:
	for req: StringName in CASE2_REQUIRED_BATCH_IDS:
		if not locked_batches.has(req):
			return false
	return true


func _recompute_case1_phase() -> void:
	if active_case != 1:
		return
	if get_flag_bool(&"case1_leak_exposed"):
		set_phase(&"C1_LEAK_EXPOSED")
	elif get_flag_bool(&"case1_report_filed"):
		set_phase(&"C1_REPORT_FILED")
	elif are_all_batches_locked() or get_flag_bool(&"case1_marsh_cornered"):
		set_phase(&"C1_MARSH_BAY")
	elif count_case1_discovered() >= 10:
		set_phase(&"C1_LEDGER_READY")


func toggle_board_link(a: StringName, b: StringName) -> bool:
	if a == &"" or b == &"" or a == b:
		return false
	var first: StringName = a
	var second: StringName = b
	if String(a) > String(b):
		first = b
		second = a
	var existed_idx: int = _find_board_link_index(first, second)
	if existed_idx != -1 and board_links[existed_idx]["tied"]:
		return false
	var added: bool = existed_idx == -1
	if added:
		board_links.append({"from": first, "to": second, "tied": false})
	else:
		board_links.remove_at(existed_idx)
	_board_undo_stack.append({"op": &"add" if added else &"remove", "from": first, "to": second})
	_board_redo_stack.clear()
	_check_strings()
	board_links_changed.emit()
	return added


func can_undo_board() -> bool:
	return not _board_undo_stack.is_empty()


func can_redo_board() -> bool:
	return not _board_redo_stack.is_empty()


func undo_board_link() -> bool:
	if _board_undo_stack.is_empty():
		return false
	var cmd: Dictionary = _board_undo_stack.pop_back()
	var op: StringName = cmd.get("op", &"")
	var first: StringName = cmd.get("from", &"")
	var second: StringName = cmd.get("to", &"")
	if op == &"add":
		var idx: int = _find_board_link_index(first, second)
		if idx != -1:
			board_links.remove_at(idx)
	elif op == &"remove":
		if _find_board_link_index(first, second) == -1:
			board_links.append({"from": first, "to": second, "tied": false})
	_board_redo_stack.append(cmd)
	_check_strings()
	board_links_changed.emit()
	return true


func redo_board_link() -> bool:
	if _board_redo_stack.is_empty():
		return false
	var cmd: Dictionary = _board_redo_stack.pop_back()
	var op: StringName = cmd.get("op", &"")
	var first: StringName = cmd.get("from", &"")
	var second: StringName = cmd.get("to", &"")
	if op == &"add":
		if _find_board_link_index(first, second) == -1:
			board_links.append({"from": first, "to": second, "tied": false})
	elif op == &"remove":
		var idx: int = _find_board_link_index(first, second)
		if idx != -1:
			board_links.remove_at(idx)
	_board_undo_stack.append(cmd)
	_check_strings()
	board_links_changed.emit()
	return true


## The strings of this case that were not checked yet.
func get_loose_links() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for link: Dictionary in board_links:
		if not link["tied"] and _is_case2_link(link) == (active_case == 2):
			out.append(link)
	return out


## How many strings must hang before they are checked: 3, or fewer when fewer right pairs are left. 0 = all found.
func count_strings_to_check() -> int:
	var tied: int = 0
	for link: Dictionary in board_links:
		tied += 1 if link["tied"] and _is_case2_link(link) == (active_case == 2) else 0
	return mini(STRINGS_PER_CHECK, BoardHints.count_pairs(active_case) - tied)


## How many of the loose strings are wrong. -1 while too few hang there to say anything.
func count_wrong_strings() -> int:
	var loose: Array[Dictionary] = get_loose_links()
	if count_strings_to_check() == 0 or loose.size() < count_strings_to_check():
		return -1
	var wrong: int = 0
	for link: Dictionary in loose:
		wrong += 1 if BoardHints.of_pair(link["from"], link["to"]) == &"" else 0
	return wrong


## The board and the case book count wrong answers in the same words.
func say_wrong(wrong: int, all: int) -> String:
	return tr("UI_WRONG_ONE" if wrong == 1 else "UI_WRONG_MANY") % [wrong, all]


## Are all loose strings right? Then they are tied for good, and their hints go to the case book together.
func _check_strings() -> void:
	if count_wrong_strings() != 0:
		return
	var links: Array[Dictionary] = get_loose_links()
	var new_hints: Array[StringName] = []
	for link: Dictionary in links:
		link["tied"] = true
		var hint: StringName = BoardHints.of_pair(link["from"], link["to"])
		if not found_hints.has(hint):
			found_hints.append(hint)
			new_hints.append(hint)
	_board_undo_stack.clear()
	_board_redo_stack.clear()
	strings_tied.emit(links, new_hints)


func _is_case2_link(link: Dictionary) -> bool:
	return String(link["from"]).begins_with("C2")


func _clear_case2_board() -> void:
	for hint: Dictionary in BoardHints.for_case(2):
		found_hints.erase(hint["id"])
	for i: int in range(board_links.size() - 1, -1, -1):
		if _is_case2_link(board_links[i]):
			board_links.remove_at(i)
			_board_undo_stack.clear()
			_board_redo_stack.clear()


func _find_board_link_index(first: StringName, second: StringName) -> int:
	for i: int in range(board_links.size()):
		var link: Dictionary = board_links[i]
		if link.get("from", &"") == first and link.get("to", &"") == second:
			return i
	return -1


func get_breach_board_link_text() -> String:
	if not board_links.is_empty():
		var latest: Dictionary = board_links[board_links.size() - 1]
		return "%s <-> %s" % [String(latest.get("from", &"P-01")), String(latest.get("to", &"D-01"))]
	return "P-01 <-> D-01"


## The player's newest board link in words, for example "Pill bottle + Police report". Empty without links.
func get_breach_board_link_words() -> String:
	if board_links.is_empty():
		return ""
	var latest: Dictionary = board_links[board_links.size() - 1]
	return "%s + %s" % [get_clue_title(latest.get("from", &"")), get_clue_title(latest.get("to", &""))]


func get_clue_title(clue_id: StringName) -> String:
	var clue: ClueResource = Case1Database.get_clue_by_id(clue_id)
	if clue == null:
		clue = Case2Database.get_clue_by_id(clue_id)
	return tr(String(clue.title_key)) if clue != null else String(clue_id)


## What stands under the clue. "Rain and club bill" gets one more line after you have seen the teacher's book in the club.
func get_clue_text(clue: ClueResource) -> String:
	var text: String = tr(String(clue.summary_key))
	if clue.clue_id == &"D-06" and get_flag_bool(&"club_visited"):
		text += "\n" + tr("CLUE_D06_CLUB")
	return text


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
	if key == &"case1_marsh_cornered" or key == &"case1_leak_exposed":
		_recompute_case1_phase()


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
	if active_case == 1:
		set_phase(&"C1_REPORT_FILED")
	bait_tags_updated.emit()


func set_redaction_field(field_id: StringName, mode_id: StringName) -> void:
	redaction_draft[field_id] = mode_id
	var eval: Dictionary = Case2Database.evaluate_redaction_draft(redaction_draft)
	plausibility_risk = float(eval.get("risk", 0.0))
	plausibility_ok = bool(eval.get("plausible", true))
	report_warns_marsh = bool(eval["warns_marsh"])
	var warns: PackedStringArray = eval.get("warnings", PackedStringArray()) as PackedStringArray
	plausibility_warnings = warns
	active_bait_tags.clear()
	var raw_tags: Variant = eval.get("bait_tags", {})
	if raw_tags is Dictionary:
		for k: Variant in (raw_tags as Dictionary).keys():
			active_bait_tags[StringName(str(k))] = StringName(str((raw_tags as Dictionary)[k]))
	if active_case == 2 and are_case2_batches_locked() and not get_flag_bool(&"case2_report_forged"):
		set_phase(&"C2_FORGE_REPORT")
	redaction_draft_changed.emit(plausibility_risk, plausibility_ok, active_bait_tags.size())


func get_redaction_mode(field_id: StringName) -> StringName:
	var raw: Variant = redaction_draft.get(field_id, &"HONEST")
	return StringName(str(raw))


func can_seal_case2_report() -> bool:
	return are_case2_batches_locked() and plausibility_ok and not report_warns_marsh


func seal_case2_forged_report() -> bool:
	if not can_seal_case2_report():
		return false
	# Write modular bait tags cleanly into persistent flags for Case 2 Glass Bay & Case 3+
	flags[&"bait_key"] = active_bait_tags.get(&"bait_key", &"HONEST")
	flags[&"bait_time_window"] = active_bait_tags.get(&"bait_time_window", &"HONEST")
	flags[&"bait_witness_lead"] = active_bait_tags.get(&"bait_witness_lead", &"HONEST")
	flags[&"case2_primary_bait"] = Case2Database.pick_primary_bait_field(active_bait_tags)
	flags[&"case2_report_forged"] = true
	set_phase(&"C2_TRAP_BAY")
	bait_tags_updated.emit()
	return true


func complete_case2_trap() -> void:
	flags[&"case2_trap_sprung"] = true
	flags[&"marsh_status"] = &"IMMUNITY_REVOKED"
	flags[&"b14_voucher_state"] = &"RECOVERED_UV_TAGGED"
	flags[&"case3_breach_triggered"] = true
	set_phase(&"C2_CASE_CLEARED")
	bait_tags_updated.emit()


func has_save(path: String = save_path) -> bool:
	return FileAccess.file_exists(path)


func save_to_disk(path: String = save_path) -> bool:
	var clues_arr: Array[String] = []
	for c: StringName in discovered_clues:
		clues_arr.append(String(c))
	var batches_arr: Array[String] = []
	for b: StringName in locked_batches:
		batches_arr.append(String(b))
	var links_arr: Array[Dictionary] = []
	for lnk: Dictionary in board_links:
		links_arr.append({
			"from": String(lnk.get("from", &"")),
			"to": String(lnk.get("to", &"")),
			"tied": bool(lnk.get("tied", false)),
		})
	var hints_arr: Array[String] = []
	for h: StringName in found_hints:
		hints_arr.append(String(h))
	var flags_dict: Dictionary = {}
	for fk: StringName in flags.keys():
		var fv: Variant = flags[fk]
		if fv is StringName:
			flags_dict[String(fk)] = {"t": "sn", "v": String(fv)}
		else:
			flags_dict[String(fk)] = {"t": "raw", "v": fv}
	var draft_dict: Dictionary = {}
	for dk: StringName in redaction_draft.keys():
		draft_dict[String(dk)] = String(redaction_draft[dk])
	var payload: Dictionary = {
		"version": 2,
		"active_case": active_case,
		"case_phase": String(case_phase),
		"integrity": integrity,
		"optical_clarity": optical_clarity,
		"discovered_clues": clues_arr,
		"locked_batches": batches_arr,
		"board_links": links_arr,
		"found_hints": hints_arr,
		"people_met": people_met.map(func(p: StringName) -> String: return String(p)),
		"flags": flags_dict,
		"redaction_draft": draft_dict,
		"first_line_at": first_line_at,
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_from_disk(path: String = save_path) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var text: String = file.get_as_text()
	file.close()
	var json := JSON.new() # not parse_string: a broken file is no error of the game
	if json.parse(text) != OK or not (json.data is Dictionary):
		return false
	var data := json.data as Dictionary
	active_case = clampi(int(data.get("active_case", 1)), 1, 2)
	case_phase = StringName(str(data.get("case_phase", "C1_SWEEP")))
	integrity = clampi(int(data.get("integrity", MAX_INTEGRITY)), 0, MAX_INTEGRITY)
	optical_clarity = clampf(float(data.get("optical_clarity", 0.0)), 0.0, 1.0)

	discovered_clues.clear()
	var raw_clues: Variant = data.get("discovered_clues", [])
	if raw_clues is Array:
		for item: Variant in (raw_clues as Array):
			discovered_clues.append(StringName(str(item)))

	locked_batches.clear()
	var raw_batches: Variant = data.get("locked_batches", [])
	if raw_batches is Array:
		for item: Variant in (raw_batches as Array):
			locked_batches.append(StringName(str(item)))

	board_links.clear()
	_board_undo_stack.clear()
	_board_redo_stack.clear()
	var raw_links: Variant = data.get("board_links", [])
	if raw_links is Array:
		for item: Variant in (raw_links as Array):
			if item is Dictionary:
				var ld := item as Dictionary
				var from := StringName(str(ld.get("from", "")))
				var to := StringName(str(ld.get("to", "")))
				# games saved before strings were tied: the right ones are
				board_links.append({"from": from, "to": to, "tied": bool(ld.get("tied", BoardHints.of_pair(from, to) != &""))})

	found_hints.clear()
	var raw_hints: Variant = data.get("found_hints", [])
	if raw_hints is Array:
		for item: Variant in (raw_hints as Array):
			if not BoardHints.get_hint(StringName(str(item))).is_empty():
				found_hints.append(StringName(str(item)))
	for link: Dictionary in board_links: # games saved before there were hints
		var hint: StringName = BoardHints.of_pair(link["from"], link["to"])
		if link["tied"] and hint != &"" and not found_hints.has(hint):
			found_hints.append(hint)

	flags.clear()
	var raw_flags: Variant = data.get("flags", {})
	if raw_flags is Dictionary:
		var fd := raw_flags as Dictionary
		for k: Variant in fd.keys():
			var entry: Variant = fd[k]
			if entry is Dictionary:
				var ed := entry as Dictionary
				if str(ed.get("t", "")) == "sn":
					flags[StringName(str(k))] = StringName(str(ed.get("v", "")))
				else:
					flags[StringName(str(k))] = ed.get("v", null)
			else:
				flags[StringName(str(k))] = entry

	people_met.clear()
	if data.get("people_met") is Array:
		for item: Variant in (data["people_met"] as Array):
			meet(StringName(str(item)))
	else:
		meet_everybody_from_the_desk()
		if has_clue(&"T-01") or active_case == 2:
			meet(&"reyes")

	if str(data.get("first_line_at", "")) != "": # games saved before the first minute do not have it
		first_line_at = str(data["first_line_at"])

	_reset_redaction_draft_values()
	var raw_draft: Variant = data.get("redaction_draft", {})
	if raw_draft is Dictionary:
		var dd := raw_draft as Dictionary
		for dk: Variant in dd.keys():
			redaction_draft[StringName(str(dk))] = StringName(str(dd[dk]))
	var eval: Dictionary = Case2Database.evaluate_redaction_draft(redaction_draft)
	plausibility_risk = float(eval.get("risk", 0.0))
	plausibility_ok = bool(eval.get("plausible", true))
	report_warns_marsh = bool(eval["warns_marsh"])
	plausibility_warnings = eval.get("warnings", PackedStringArray()) as PackedStringArray
	var raw_tags: Variant = eval.get("bait_tags", {})
	if raw_tags is Dictionary:
		for k: Variant in (raw_tags as Dictionary).keys():
			active_bait_tags[StringName(str(k))] = StringName(str((raw_tags as Dictionary)[k]))

	integrity_changed.emit(integrity, MAX_INTEGRITY)
	optical_clarity_changed.emit(optical_clarity)
	board_links_changed.emit()
	bait_tags_updated.emit()
	case_changed.emit(active_case)
	phase_changed.emit(case_phase)
	redaction_draft_changed.emit(plausibility_risk, plausibility_ok, active_bait_tags.size())
	return true
