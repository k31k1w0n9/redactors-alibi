extends SceneTree

## Plays the real main scene with real key presses and checks:
## Case 1 can't be skipped, the ending can be read, every report line has its own lens, Sterling only uses
## what the report says, nothing is erased by accident, [Tab] works everywhere, the story is told,
## and the words on screen stay short and plain.

const TEST_PROGRESS: String = "user://test_progress.cfg"
const MODES: Array[StringName] = [&"HONEST", &"REDACTED", &"REFRACTED_PLAUSIBLE", &"REFRACTED_ABSURD"]
const FIELDS: Array[StringName] = [&"bait_key", &"bait_time_window", &"bait_witness_lead"]
const HARD_WORDS: Array[String] = [
	"deadbolt", "escutcheon", "kidskin", "dielectric", "credenza", "vesperin", "ballast", "mortise", "slurry",
	"plausibility", "refraction", "louver", "docket", "telemetry", "premeditation", "ingress", "contradiction",
	"immunity", "exfiltrat", "countersigned", "bakelite", "turnstile", "procedural", "implausible", "dossier",
]

var _errors: Array[String] = []
var _main: Node
var _cs: Node
var _ss: Node


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	_cs = root.get_node("CaseState")
	_ss = root.get_node("ScreenStack")
	_cs.set("progress_path", TEST_PROGRESS)
	_forget_progress()

	for check: String in [
		"_check_case1_cannot_be_skipped", "_check_case1_never_mentions_case2",
		"_check_report_needs_marsh", "_check_tab_key", "_check_night_story_cannot_be_jumped", "_check_case2_story",
		"_check_every_line_has_its_own_lens", "_check_marsh_uses_only_the_report", "_check_nothing_is_erased_by_accident",
		"_check_ending_can_be_read", "_check_leaving_early_still_shows_the_ending", "_check_observer_line", "_check_talk_is_drawn_right", "_check_goals", "_check_short_plain_words",
	]:
		if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has(check):
			continue # "-- _check_goals" runs only that check
		var before: int = _errors.size()
		await _boot()
		await call(check)
		print("  %s: %s" % ["OK" if _errors.size() == before else "FAILED", check.trim_prefix("_check_").replace("_", " ")])
		await _shut_down()
	_forget_progress()

	if _errors.is_empty():
		print("test_core_loop_fixes: ALL CHECKS PASSED")
		quit(0)
	else:
		for e: String in _errors:
			printerr("FAIL: %s" % e)
		print("test_core_loop_fixes: %d FAILURE(S)" % _errors.size())
		quit(1)


# --- helpers -----------------------------------------------------------------------------------------------

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)


func _forget_progress() -> void:
	if FileAccess.file_exists(TEST_PROGRESS):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROGRESS))


func _boot() -> void:
	_ss.call("clear_all")
	_cs.call("reset_case")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _frames(2)
	_main.call("start_new_game")
	await _frames(2)
	(_main.get("_first_minute") as Node).call("skip") # test_first_minute.gd plays it
	await _frames(4)
	(_main.get("_morning") as Node).call("skip") # test_morning_desk.gd plays it
	await _frames(4)


func _shut_down() -> void:
	_ss.call("clear_all")
	_main.queue_free()
	await _frames(3)


func _frames(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _frames(2)


func _story() -> Control:
	return _main.get_node("HUDLayer/OvernightSequenceModal") as Control


func _close_story() -> void:
	_cs.call("meet", &"reyes") # test_people_board.gd looks at his introduction
	if _ss.call("top_screen") == _story():
		await _key(KEY_ESCAPE)


## Every text a player can see right now.
func _visible_text(from: Node = null) -> PackedStringArray:
	var out := PackedStringArray()
	for n: Node in (from if from != null else _main).find_children("*", "Control", true, false):
		var c := n as Control
		if c.is_visible_in_tree() and (c is Label or c is BaseButton):
			var t: String = str(c.get("text"))
			if t.strip_edges() != "":
				out.append(t)
	return out


func _button(text: String) -> BaseButton:
	for n: Node in _main.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if b.is_visible_in_tree() and str(b.get("text")).contains(text):
			return b
	return null


func _press(text: String) -> bool:
	var b := _button(text)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await _frames(3)
	return true


func _words(text: String) -> int:
	return text.replace("\n", " ").split(" ", false).size()


func _interview() -> Control:
	return _main.get_node("HUDLayer/InterrogationHUD") as Control


func _solve_case2_notes() -> void:
	_cs.call("lock_batch", &"C2_BATCH_1")
	_cs.call("lock_batch", &"C2_BATCH_2")


func _start_case2() -> void:
	_main.call("_start_case2_flow")
	await _frames(3)
	await _close_story()


# --- the checks --------------------------------------------------------------------------------------------

func _check_case1_cannot_be_skipped() -> void:
	await _close_story()
	await _key(KEY_I)
	_assert(_interview().visible, "[I] should open the interview")
	_assert(_button("8:05 AM") == null, "The Case 1 ending button must not show in a new game")
	await _key(KEY_ESCAPE)
	await _key(KEY_R)
	_assert(int(_cs.get("active_case")) == 1 and not bool(_main.get("_in_redaction")), "[R] must not open the desk in Case 1")
	await _key(KEY_ESCAPE)
	_assert(_button("Case 2") == null, "The menu must not offer Case 2 in a new game")
	await _key(KEY_ESCAPE)
	_cs.call("complete_case1_honest_filing")
	await _key(KEY_R)
	_assert(int(_cs.get("active_case")) == 1, "[R] must not skip the Thursday scene after the report is sent")
	# once Case 2 was reached, the menu may offer it again, also in the next game
	_cs.call("start_case2")
	_cs.call("reset_case")
	await _key(KEY_ESCAPE)
	_assert(_button("Case 2") != null, "The menu should offer Case 2 after the player reached it once")
	_forget_progress()


func _check_case1_never_mentions_case2() -> void:
	await _close_story()
	for c: ClueResource in Case1Database.build_clues():
		_cs.call("discover_clue", c.clue_id)
	var seen := PackedStringArray()
	await _key(KEY_R)
	seen.append_array(_visible_text())
	for k: Key in [KEY_B, KEY_T, KEY_L]:
		await _key(k)
		seen.append_array(_visible_text())
		for n: Variant in (_ss.call("top_screen") as Control).find_children("*", "Button", true, false):
			if is_instance_valid(n) and k != KEY_L and (n as Button).is_visible_in_tree() and not (n as Button).text.contains("Esc"):
				(n as Button).pressed.emit()
				await _frames(1)
				seen.append_array(_visible_text())
		_ss.call("clear_all")
		await _frames(2)
	await _key(KEY_ESCAPE)
	seen.append_array(_visible_text())
	for t: String in seen:
		for bad: String in ["Case 2", "CASE 2", "Plausib", "Redaction", "B-14 AUDIT", "[R]"]:
			_assert(not t.contains(bad), "Case 1 shows '%s' in: %s" % [bad, t])


func _check_report_needs_marsh() -> void:
	await _close_story()
	for id: StringName in [&"BATCH_1", &"BATCH_2", &"BATCH_3"]:
		_cs.call("lock_batch", id)
	await _key(KEY_L)
	var b := _button("Send")
	_assert(b != null and b.disabled, "The report can't be sent before Sterling was questioned")
	_ss.call("clear_all")
	_cs.call("set_flag", &"case1_marsh_cornered", true)
	await _key(KEY_L)
	b = _button("Send")
	_assert(b != null and not b.disabled, "The report can be sent after Sterling was questioned and the notes are right")


func _check_tab_key() -> void:
	var notes: Control = _main.get_node("HUDLayer/PrivateLedgerModal") as Control
	await _close_story()
	await _key(KEY_TAB)
	_assert(_ss.call("top_screen") == notes, "[Tab] should open the notes in the office")
	await _key(KEY_TAB)
	_assert(_ss.call("top_screen") == null, "[Tab] should close the notes again")
	await _key(KEY_I)
	await _key(KEY_TAB)
	_assert(_ss.call("top_screen") == notes, "[Tab] should open the notes in the interview room")
	_ss.call("clear_all")
	await _start_case2()
	_assert(bool(_main.get("_in_redaction")), "Case 2 should start at the desk")
	await _key(KEY_TAB)
	_assert(_ss.call("top_screen") == notes, "[Tab] should open the notes at the desk")
	_ss.call("clear_all")
	var board: Control = _main.get_node("HUDLayer/DeductionBoardModal") as Control
	await _key(KEY_B)
	_assert(_ss.call("top_screen") == board, "[B] should open the board")
	await _key(KEY_TAB)
	_assert(_ss.call("top_screen") == notes and notes.get_index() > board.get_index(), "[Tab] should put the notes on top of the board, to read a new hint")
	await _key(KEY_B)
	_assert(_ss.call("top_screen") == board and board.get_index() > notes.get_index(), "[B] should put the board on top of the notes")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_assert(_ss.call("top_screen") == null, "[Esc] should close both, one after the other")


func _check_night_story_cannot_be_jumped() -> void:
	await _close_story()
	_cs.call("complete_case1_honest_filing")
	_main.call("_on_report_filed")
	await _frames(2)
	for k: Key in [KEY_R, KEY_I, KEY_B, KEY_T, KEY_L, KEY_TAB]:
		await _key(k)
		_assert(_ss.call("top_screen") == _story(), "Key %s must not jump out of the night story" % OS.get_keycode_string(k))
	await _key(KEY_ESCAPE)
	_assert(_interview().visible and _interview().get("_current_encounter") == &"ambush", "[Esc] in the night story should lead to the Thursday scene")


func _check_case2_story() -> void:
	await _close_story()
	_cs.call("complete_case1_honest_filing")
	_cs.call("set_flag", &"case1_leak_exposed", true)
	await _key(KEY_R)
	_assert(int(_cs.get("active_case")) == 2, "[R] should start Case 2 after the Thursday scene")
	_assert(_ss.call("top_screen") == _story(), "Case 2 should open with its own story")
	_assert(" ".join(_visible_text(_story())).contains("Sterling"), "The Case 2 opening should talk about Sterling")
	await _key(KEY_ESCAPE)
	_assert(bool(_main.get("_in_redaction")), "The Case 2 story should lead to the desk")
	_solve_case2_notes()
	_cs.call("set_redaction_field", &"bait_key", &"REDACTED")
	_cs.call("set_redaction_field", &"bait_time_window", &"REFRACTED_PLAUSIBLE")
	_assert(bool(_cs.call("seal_case2_forged_report")), "A hidden line and a lie should be enough")
	_main.call("_on_case2_report_forged", _cs.get("active_bait_tags"))
	await _frames(2)
	var night: String = " ".join(_visible_text(_story()))
	_assert(night.contains(tr("C2_RD_F2_BAIT")), "The night story should quote the player's own false line, got: %s" % night)
	_assert(not night.contains("_"), "The night story shows an internal code: %s" % night)
	# the last scene is followed by an ending
	await _key(KEY_ESCAPE)
	_cs.call("complete_case2_trap")
	_interview().call("_on_dialogue_ended", &"CASE2_TRAP_SPRUNG")
	await _frames(2)
	await _press("Continue")
	_assert(_ss.call("top_screen") == _story(), "Case 2 should end with a last story card")
	await _key(KEY_ESCAPE)
	_assert(not _interview().visible and not bool(_main.get("_in_redaction")), "The ending should lead back to the office")


func _check_every_line_has_its_own_lens() -> void:
	await _start_case2()
	_solve_case2_notes()
	var desk: Node = _main.get_node("World3D/RedactionDesk3D")
	if not desk.has_method("get_line_lenses"):
		_assert(false, "The desk can't say which lens is on which line")
		return
	var want: Dictionary = {&"HONEST": &"NONE", &"REDACTED": &"CLEAR", &"REFRACTED_PLAUSIBLE": &"RED", &"REFRACTED_ABSURD": &"RED"}
	var wrong: int = 0
	for a: StringName in MODES:
		for b: StringName in MODES:
			for c: StringName in MODES:
				var mix: Array[StringName] = [a, b, c]
				for i: int in range(3):
					_cs.call("set_redaction_field", FIELDS[i], mix[i])
				var shown: Array = desk.call("get_line_lenses")
				for i: int in range(3):
					if shown[i] != want[mix[i]]:
						wrong += 1
	_assert(wrong == 0, "%d report lines show the wrong lens" % wrong)
	# lenses must not touch each other
	var z: Array = desk.get("RAIL_ROW_Z")
	for i: int in range(2):
		_assert(absf(float(z[i + 1]) - float(z[i])) >= float(desk.get("LINE_LENS_DEPTH")), "Two line lenses would touch")


func _check_marsh_uses_only_the_report() -> void:
	const CHANGED: Array[StringName] = [&"REDACTED", &"REFRACTED_PLAUSIBLE"]
	for key_line: StringName in CHANGED:
		for guard_line: StringName in CHANGED:
			for witness_line: StringName in [&"HONEST", &"REDACTED", &"REFRACTED_PLAUSIBLE"]:
				var mix: Array[StringName] = [key_line, guard_line, witness_line]
				if mix.count(&"REFRACTED_PLAUSIBLE") == 3:
					continue # too many lies
				await _start_case2()
				_solve_case2_notes()
				for i: int in range(3):
					_cs.call("set_redaction_field", FIELDS[i], mix[i])
				_assert(bool(_cs.call("seal_case2_forged_report")), "%s should be enough to send the report" % [mix])
				_main.call("_enter_interrogation", &"case2_trap")
				await _frames(2)
				var runner: DialogueRunner = _interview().get("_runner")
				runner.advance()
				await _frames(2)
				var line: int = FIELDS.find(_cs.call("get_flag_name", &"case2_primary_bait"))
				var said: String = (_interview().get("_line_label") as Label).text
				var hides: bool = mix[line] == &"REDACTED"
				_assert(mix[line] != &"HONEST" and said.contains("hid") == hides, "%s, but Sterling says: %s" % [mix, said])
				runner.advance()
				await _frames(2)
				var node: Dictionary = runner.get_current_node_dict()
				for item: Dictionary in node.get("baits", []):
					if item["id"] == node.get("expected_bait"):
						_assert(String(item["label"]).contains("hid") == hides, "%s: the right answer doesn't match the report: %s" % [mix, item["label"]])
				for item: Dictionary in node.get("slips", []): # nothing that the report does not say
					var about: int = {&"SLIP_KEY_UNRECOVERED": 0, &"SLIP_2330_WINDOW": 1, &"SLIP_NO_WITNESS": 2}.get(item["id"], -1)
					_assert(about < 0 or mix[about] != &"HONEST", "%s: Sterling can be quoted with '%s', but that line was true" % [mix, item["label"]])
				var res: Dictionary = runner.submit_three_way_trap(node.get("expected_slip"), node.get("expected_bait"), node.get("expected_truth"))
				_assert(bool(res.get("matched", false)), "The trap can't be solved for %s" % [mix])
				_main.call("_exit_interrogation")


func _check_nothing_is_erased_by_accident() -> void:
	await _start_case2()
	_solve_case2_notes()
	_cs.call("set_redaction_field", &"bait_key", &"REFRACTED_PLAUSIBLE")
	_cs.call("set_redaction_field", &"bait_time_window", &"REDACTED")
	_assert(bool(_cs.call("seal_case2_forged_report")), "A lie and a hidden line should be enough")
	_main.call("_enter_interrogation", &"case2_trap")
	await _frames(2)
	for t: String in ["8:05 AM", "Reyes", "Sterling Bay"]:
		var b := _button(t)
		_assert(b == null, "Case 2 must not offer the old interview '%s'" % t)
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _press("Restart Case 1")
	_assert(int(_cs.get("active_case")) == 2, "The first click on Restart must only ask")
	_assert(" ".join(_visible_text()).contains("again"), "The menu should ask to press again")
	await _press("again")
	_assert(int(_cs.get("active_case")) == 1, "The second click should restart Case 1")
	_forget_progress()


func _check_ending_can_be_read() -> void:
	await _start_case2()
	_main.call("_enter_interrogation", &"case2_trap")
	_main.call("_on_case3_breach_triggered")
	await create_timer(0.9).timeout
	var hud: CanvasLayer = _main.get_node("HUDLayer") as CanvasLayer
	var glass: CanvasLayer = _main.get_node("BreachGlassLayer") as CanvasLayer
	_assert((_main.get_node("BreachGlassLayer/BreachGlassPane") as Control).visible, "The glass should be there")
	_assert(hud.layer > glass.layer, "The last lines must be in front of the glass")
	_main.call("_exit_interrogation")
	await create_timer(0.6).timeout
	_assert(hud.layer < glass.layer, "The glass must be back in front after the scene, for the F8 preview")


func _check_leaving_early_still_shows_the_ending() -> void:
	await _start_case2()
	_main.call("_enter_interrogation", &"case2_trap")
	_cs.call("set_flag", &"case2_trap_sprung", true)
	await _key(KEY_ESCAPE)
	_assert(_ss.call("top_screen") == _story(), "Leaving after Sterling is caught should still show the ending")
	await _close_story()
	_assert(not _interview().visible, "After the ending the player should be back in the office")
	_main.call("_enter_interrogation", &"case2_trap")
	await _key(KEY_ESCAPE)
	_assert(_ss.call("top_screen") != _story(), "The ending should not come again every time")


func _check_talk_is_drawn_right() -> void:
	await _close_story()
	for who: StringName in [&"reyes", &"marsh"]:
		_main.call("_enter_interrogation", who)
		await _frames(4)
		var next: Button = _interview().get("_next_btn")
		_assert(next.visible and next.size.x >= 140.0 and next.size.y <= 90.0, "The Continue button should be one line, but it is %s" % next.size)
	# a screen opened during the talk must cover all of it, also the red name tag
	for n: Node in _interview().find_children("*", "Control", true, false):
		_assert((n as Control).z_index == 0, "%s would be drawn on top of other screens" % n.name)


func _check_observer_line() -> void:
	await _start_case2()
	_main.call("_enter_interrogation", &"case2_trap")
	var iv: Control = _interview()
	var runner: DialogueRunner = iv.get("_runner")
	runner.call("_enter_node", &"c2_obs_2")
	var said: String = (iv.get("_line_label") as Label).text
	_assert(not said.contains("%s") and not said.contains("link"), "No link on the board, but the observer says: %s" % said)
	_cs.call("toggle_board_link", &"C2-04", &"C2-05")
	runner.call("_enter_node", &"c2_obs_2")
	said = (iv.get("_line_label") as Label).text
	_assert(said.contains(tr("CLUE_C2_04_TITLE")) and said.contains(tr("CLUE_C2_05_TITLE")), "The observer should name the player's link, got: %s" % said)


func _check_goals() -> void:
	await _close_story()
	var goals := PackedStringArray()
	goals.append(str(_cs.call("get_phase_objective")))
	_assert(" ".join(_visible_text()).contains(goals[0]), "The office should show the goal: %s" % goals[0])
	_assert(not goals[0].contains("Sterling"), "The first goal must not point at Sterling")
	_cs.call("discover_clue", &"T-01")
	goals.append(str(_cs.call("get_phase_objective")))
	_cs.call("set_flag", &"case1_marsh_cornered", true)
	goals.append(str(_cs.call("get_phase_objective")))
	for id: StringName in [&"BATCH_1", &"BATCH_2", &"BATCH_3"]:
		_cs.call("lock_batch", id)
	goals.append(str(_cs.call("get_phase_objective")))
	_cs.call("complete_case1_honest_filing")
	goals.append(str(_cs.call("get_phase_objective")))
	_cs.call("start_case2")
	goals.append(str(_cs.call("get_phase_objective")))
	_solve_case2_notes()
	goals.append(str(_cs.call("get_phase_objective")))
	_cs.call("set_redaction_field", &"bait_key", &"REDACTED")
	_cs.call("set_redaction_field", &"bait_time_window", &"REDACTED")
	_cs.call("seal_case2_forged_report")
	goals.append(str(_cs.call("get_phase_objective")))
	_cs.call("complete_case2_trap")
	goals.append(str(_cs.call("get_phase_objective")))
	for i: int in range(goals.size()):
		_assert(_words(goals[i]) <= 14, "Goal is too long: %s" % goals[i])
		_assert(goals.find(goals[i]) == i, "Two steps have the same goal: %s" % goals[i])


func _check_short_plain_words() -> void:
	var limits: Dictionary = {"CLUE_D02_SUMMARY": 31, "_SUMMARY": 24, "_TITLE": 6, "OPT_": 6, "BAY_": 14, "PRESS_": 14, "AMBUSH_": 14, "BREACH_": 14, "RD_": 9, "PROMPT_": 8, "HINT_": 10, "REBUTTAL": 14, "ADJOURN": 14}
	# the two cases started with 984 and 744 words. Case 1 had 664 until Keiki said yes to the cut tape in the door log (8 words) and Novak's note at the post box (8)
	# Case 2 had 460 until Keiki said yes to American times (AM and PM, 8 words) and to "after 6:45" (2)
	var most_words: Dictionary = {"res://data/locale/case1_en.csv": 692, "res://data/locale/case2_en.csv": 470}
	for path: String in ["res://data/locale/case1_en.csv", "res://data/locale/case2_en.csv"]:
		var f := FileAccess.open(path, FileAccess.READ)
		f.get_csv_line()
		var total: int = 0
		while not f.eof_reached():
			var row: PackedStringArray = f.get_csv_line()
			if row.size() < 2 or row[0] == "":
				continue
			var text: String = tr(row[0])
			total += 0 if row[0].begins_with("HINT_") else _words(text) # hints come one at a time, when the player asks for them
			for part: String in limits:
				if row[0].contains(part):
					_assert(_words(text) <= int(limits[part]), "%s has %d words, the limit is %d: %s" % [row[0], _words(text), limits[part], text])
					break
			_no_hard_words(row[0], text)
		_assert(total <= int(most_words[path]), "%s has %d words, the limit is %d" % [path, total, most_words[path]])
	for beats: Array[Dictionary] in [StoryBeats.case1_night(), StoryBeats.case2_opening(), StoryBeats.case2_ending()]:
		for beat: Dictionary in beats:
			_assert(_words(beat["body"]) <= 20, "A story card has %d words: %s" % [_words(beat["body"]), beat["body"]])
	# all the fixed words on the screens
	await _close_story()
	for c: ClueResource in Case1Database.build_clues():
		_cs.call("discover_clue", c.clue_id)
	await _look_at_all_screens("Case 1")
	await _start_case2()
	_solve_case2_notes()
	_no_hard_words_on_screen("Case 2 desk")
	await _look_at_all_screens("Case 2")


func _look_at_all_screens(where: String) -> void:
	for k: Key in [KEY_B, KEY_T, KEY_L]:
		_ss.call("clear_all")
		await _key(k)
		_no_hard_words_on_screen("%s, key %s" % [where, OS.get_keycode_string(k)])
	_ss.call("clear_all")
	_ss.call("push_screen", _main.get_node("HUDLayer/PauseMenuModal"))
	await _frames(2)
	_no_hard_words_on_screen("%s, menu" % where)
	_ss.call("clear_all")


func _no_hard_words_on_screen(where: String) -> void:
	for t: String in _visible_text():
		_no_hard_words(where, t)
		_assert(_words(t) <= 26, "%s: one text has %d words: %s" % [where, _words(t), t])


func _no_hard_words(where: String, text: String) -> void:
	for w: String in HARD_WORDS:
		_assert(not text.to_lower().contains(w), "%s uses the hard word '%s': %s" % [where, w, text])
