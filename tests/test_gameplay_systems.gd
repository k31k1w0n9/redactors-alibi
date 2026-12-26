extends SceneTree

var _errors: Array[String] = []
const SIZES: Array[Vector2i] = [
	Vector2i(1920, 1080),
	Vector2i(2560, 1080),
	Vector2i(1440, 1080),
]


func _initialize() -> void:
	await process_frame
	_ensure_translations()
	_test_case1_unguided_and_press()
	_test_board_undo_redo()
	_test_case2_data_and_locale()
	_test_case2_plausibility_and_desk()
	_test_the_report_never_warns_marsh()
	_test_case2_three_way_trap_and_breach()
	_test_save_load_roundtrip()
	await _test_new_ui_layouts()

	if _errors.is_empty():
		print("test_gameplay_systems: ALL CHECKS PASSED")
		quit(0)
	else:
		for e: String in _errors:
			printerr("FAIL: %s" % e)
		print("test_gameplay_systems: %d FAILURE(S)" % _errors.size())
		quit(1)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)


func _ensure_translations() -> void:
	for path: String in [
		"res://data/locale/case1_en.en.translation",
		"res://data/locale/case2_en.en.translation",
	]:
		if ResourceLoader.exists(path):
			var tr_res := load(path) as Translation
			if tr_res != null:
				TranslationServer.add_translation(tr_res)
		else:
			_errors.append("Missing compiled translation: %s" % path)
	TranslationServer.set_locale("en")


func _test_case1_unguided_and_press() -> void:
	var cs := root.get_node_or_null("CaseState")
	_assert(cs != null, "CaseState missing")
	if cs == null:
		return
	cs.call("reset_case")

	var runner := DialogueRunner.new()
	var pressed_keys: Array[StringName] = []
	runner.press_shown.connect(func(_sp: StringName, lk: StringName) -> void: pressed_keys.append(lk))

	# Reyes Press + unguided reversed pair
	runner.start(Case1Database.build_reyes_graph(), &"start")
	runner.advance() # r_present_1
	_assert(runner.has_press_statement(), "Reyes beat should support Press")
	_assert(runner.press_statement(), "Press on Reyes should emit press_shown")
	_assert(pressed_keys.has(&"C1_PRESS_REYES_01"), "Expected C1_PRESS_REYES_01")
	_assert(int(cs.get("integrity")) == 4, "Press must not cost integrity")
	_assert(not runner.submit_clue_pair(&"D-01", &"D-06"), "Wrong pair should fail")
	_assert(int(cs.get("integrity")) == 3, "Wrong pair should cost 1 integrity")
	runner.advance() # back to r_present_1
	_assert(runner.submit_clue_pair(&"D-04", &"D-02"), "Order-independent valid pair D-04+D-02 should pass")
	_assert(cs.call("has_clue", &"T-01"), "Reyes valid pair should unlock T-01")

	# Sterling 3 beats via alternate canonical pairs
	runner.start(Case1Database.build_marsh_graph(), &"start")
	runner.advance() # m_must_answer -> m_b1_line
	runner.advance() # m_b1_present
	_assert(runner.press_statement(), "Sterling B1 Press should work")
	_assert(runner.submit_clue_pair(&"P-06", &"P-02"), "Sterling B1 should accept P-06+P-02")
	runner.advance() # m_b2_line
	runner.advance() # m_b2_present
	_assert(runner.submit_clue_pair(&"P-08", &"D-06"), "Sterling B2 should accept P-08+D-06")
	runner.advance() # m_b3_line
	runner.advance() # m_b3_present
	_assert(runner.submit_clue_pair(&"P-04", &"D-05"), "Sterling B3 should accept P-04+D-05")
	_assert(cs.call("get_flag_bool", &"case1_marsh_cornered"), "Sterling B3 should set case1_marsh_cornered")

	# Expanded Thu 08:05 ambush
	var end_tags: Array[StringName] = []
	runner.dialogue_ended.connect(func(tag: StringName) -> void: end_tags.append(tag))
	runner.start(Case1Database.build_ambush_graph(), &"start")
	runner.advance() # a_move_2
	runner.advance() # a_move_3
	runner.advance() # a_slip
	runner.advance() # a_end
	_assert(end_tags.has(&"CASE1_LEAK_EXPOSED"), "Ambush should end with CASE1_LEAK_EXPOSED")
	_assert(cs.call("get_flag_bool", &"case1_leak_exposed"), "Ambush should set case1_leak_exposed")
	print("  OK: Case 1 Press, unguided 2-way clue pairs & expanded ambush verified")


func _test_board_undo_redo() -> void:
	var cs := root.get_node_or_null("CaseState")
	if cs == null:
		return
	cs.call("reset_case")
	_assert(not cs.call("can_undo_board"), "Fresh board should not have undo")
	_assert(cs.call("toggle_board_link", &"P-01", &"D-01"), "Adding link should return true")
	_assert(cs.call("can_undo_board"), "Board should allow undo after add")
	_assert(cs.call("undo_board_link"), "Undo should succeed")
	_assert((cs.get("board_links") as Array).is_empty(), "Board links should be empty after undo")
	_assert(cs.call("can_redo_board"), "Board should allow redo")
	_assert(cs.call("redo_board_link"), "Redo should succeed")
	_assert((cs.get("board_links") as Array).size() == 1, "Board links should have 1 link after redo")
	_assert(str(cs.call("get_breach_board_link_text")) == "D-01 <-> P-01", "Breach board link format mismatch")
	print("  OK: Deduction Board Command-pattern undo/redo & breach link verified")


func _test_case2_data_and_locale() -> void:
	var clues: Array[ClueResource] = Case2Database.build_clues()
	_assert(clues.size() == 8, "Expected 8 Case 2 clues, got %d" % clues.size())
	var pub_count: int = 0
	for c: ClueResource in clues:
		if c.is_public_known:
			pub_count += 1
		var t: String = tr(String(c.title_key))
		var s: String = tr(String(c.summary_key))
		_assert(t != String(c.title_key) and not t.is_empty(), "Untranslated Case 2 title: %s" % String(c.title_key))
		_assert(s != String(c.summary_key) and not s.is_empty(), "Untranslated Case 2 summary: %s" % String(c.summary_key))
	_assert(pub_count == 3, "Expected 3 public Case 2 clues, got %d" % pub_count)

	var line_keys: PackedStringArray = Case2Database.get_all_dialogue_line_keys()
	for lk: String in line_keys:
		var text: String = tr(lk)
		_assert(text != lk and not text.is_empty(), "Untranslated Case 2 line: %s" % lk)
		_assert(text.length() <= 120, "Case 2 dialogue line >120 chars (%d): %s" % [text.length(), lk])

	var batches: Array[LedgerBatchResource] = Case2Database.build_ledger_batches()
	_assert(batches.size() == 2, "Expected 2 Case 2 ledger batches")
	for b: LedgerBatchResource in batches:
		_assert(b.evaluate_batch(b.expected_option_ids) == 0, "Case 2 batch %s exact match failed" % String(b.batch_id))
		var bad: Array[StringName] = b.expected_option_ids.duplicate()
		bad[1] = &"WRONG_C2"
		_assert(b.evaluate_batch(bad) == 1, "Case 2 batch %s 1-mismatch failed" % String(b.batch_id))

	for primary: StringName in [&"bait_key", &"bait_time_window", &"bait_witness_lead"]:
		var errs: PackedStringArray = DialogueRunner.validate_graph(Case2Database.build_case2_trap_graph(primary), &"start")
		for e: String in errs:
			_errors.append("Case 2 graph (%s): %s" % [String(primary), e])
	print("  OK: Case 2 clues=%d, lines=%d (<=120 chars), 2x3 batches & 3 modular graphs validated" % [clues.size(), line_keys.size()])


func _test_case2_plausibility_and_desk() -> void:
	var cs := root.get_node_or_null("CaseState")
	if cs == null:
		return
	cs.call("start_case2", true)
	_assert(int(cs.get("active_case")) == 2, "active_case should be 2")
	_assert(not cs.call("can_seal_case2_report"), "Cannot seal Case 2 report before locking batches")

	cs.call("lock_batch", &"C2_BATCH_1")
	cs.call("lock_batch", &"C2_BATCH_2")
	_assert(cs.call("are_case2_batches_locked"), "Case 2 batches should be locked")
	_assert(not cs.call("can_seal_case2_report"), "All-honest report must not seal (needs bait)")

	# Absurd lie must trip Plausibility Valve
	cs.call("set_redaction_field", &"bait_key", &"REFRACTED_ABSURD")
	_assert(not bool(cs.get("plausibility_ok")), "Absurd lie must trip Plausibility Valve")
	_assert(float(cs.get("plausibility_risk")) > 0.65, "Absurd lie risk must exceed 0.65")
	_assert(not cs.call("can_seal_case2_report"), "Implausible draft must be blocked")

	# Valid subtle bait configuration
	cs.call("set_redaction_field", &"bait_key", &"REFRACTED_PLAUSIBLE")
	cs.call("set_redaction_field", &"bait_time_window", &"REDACTED")
	cs.call("set_redaction_field", &"bait_witness_lead", &"REFRACTED_PLAUSIBLE")
	_assert(bool(cs.get("plausibility_ok")), "Subtle 3-field bait should pass Plausibility Valve")
	_assert(float(cs.get("plausibility_risk")) <= Case2Database.PLAUSIBILITY_LIMIT, "Subtle bait risk is over the limit")
	_assert(cs.call("can_seal_case2_report"), "Valid Case 2 draft should be sealable")
	_assert(cs.call("seal_case2_forged_report"), "seal_case2_forged_report should succeed")
	_assert(cs.call("get_flag_name", &"bait_key") == &"UNRECOVERED", "bait_key flag should be UNRECOVERED")

	# Test 3D RedactionDesk API (one lens per report line + needle risk tracking)
	var desk_script := load("res://scenes/case2/redaction_desk.gd") as GDScript
	_assert(desk_script != null, "Failed to load redaction_desk.gd")
	if desk_script != null:
		var desk := desk_script.new() as Node3D
		desk.set("embedded_in_main", true)
		root.add_child(desk)
		var lenses: Array[StringName] = [&"RED", &"CLEAR", &"NONE"]
		desk.call("apply_redaction_state", lenses, 0.54, true, true)
		_assert(desk.call("get_line_lenses") == lenses, "3D RedactionDesk shows the wrong lenses: %s" % str(desk.call("get_line_lenses")))
		_assert(is_equal_approx(float(desk.call("get_needle_risk")), 0.54), "Needle risk did not update to 0.54")
		root.remove_child(desk)
		desk.free()
	print("  OK: Case 2 Plausibility Valve, modular bait tags & 3D RedactionDesk kinematics verified")


## Sterling only walks into the trap if the report hides it: the powder on B-14, and that you wait at 23:30.
## And three lies at once are one too many, so the risk number means something.
func _test_the_report_never_warns_marsh() -> void:
	var cs := root.get_node("CaseState")
	const MODES: Array[StringName] = [&"HONEST", &"REDACTED", &"REFRACTED_PLAUSIBLE", &"REFRACTED_ABSURD"]
	var fields: Array[Dictionary] = Case2Database.get_redaction_fields()
	var can_go: int = 0
	for a: StringName in MODES:
		for b: StringName in MODES:
			for c: StringName in MODES:
				cs.call("start_case2", true)
				cs.call("lock_batch", &"C2_BATCH_1")
				cs.call("lock_batch", &"C2_BATCH_2")
				var mix: Array[StringName] = [a, b, c]
				for i: int in range(3):
					cs.call("set_redaction_field", fields[i]["field_id"], mix[i])
				var warns: bool = a == &"HONEST" or b == &"HONEST"
				var silly: bool = &"REFRACTED_ABSURD" in mix or mix.count(&"REFRACTED_PLAUSIBLE") == 3
				var eval: Dictionary = Case2Database.evaluate_redaction_draft(cs.get("redaction_draft"))
				_assert(bool(cs.call("can_seal_case2_report")) == not (warns or silly), "%s: the report %s" % [mix, "can go out" if warns or silly else "can't go out"])
				var why: PackedStringArray = eval["warnings"]
				_assert((why.size() > 0) == (warns or silly), "%s: the game says %s" % [mix, why])
				if a == &"HONEST" and not silly:
					_assert(why[0].contains("line 1") and why[0].contains("powder"), "%s: it does not say that line 1 is about the powder: %s" % [mix, why])
				elif b == &"HONEST" and not silly:
					_assert(why[0].contains("line 2"), "%s: it does not name line 2: %s" % [mix, why])
				elif mix.count(&"REFRACTED_PLAUSIBLE") == 3:
					_assert(why[0].contains("3 lies"), "%s: it does not say that 3 lies are too many: %s" % [mix, why])
				can_go += 1 if cs.call("can_seal_case2_report") else 0
	_assert(can_go == 11, "%d reports can go out, not 11" % can_go)
	print("  OK: The report never warns Sterling")


func _test_case2_three_way_trap_and_breach() -> void:
	var cs := root.get_node_or_null("CaseState")
	if cs == null:
		return
	cs.call("reset_beat_integrity")
	var runner := DialogueRunner.new()
	var breach_fired: Array[bool] = []
	var end_tags: Array[StringName] = []
	runner.command_dispatched.connect(func(cmd: StringName, _args: Array) -> void:
		if cmd == &"trigger_case3_breach":
			breach_fired.append(true)
	)
	runner.dialogue_ended.connect(func(tag: StringName) -> void: end_tags.append(tag))

	runner.start(Case2Database.build_case2_trap_graph(&"bait_key"), &"start")
	runner.advance() # c2_slip_line
	runner.advance() # c2_trap_present
	var miss: Dictionary = runner.submit_three_way_trap(&"SLIP_KEY_UNRECOVERED", &"BAIT_WINDOW", &"TRUTH_UV_KEY")
	_assert(not bool(miss.get("matched", true)) and int(miss.get("wrong_count", 0)) == 1, "Expected 1 mismatch on partial 3-way trap")
	_assert(int(cs.get("integrity")) == 3, "Wrong 3-way trap should drop integrity to 3")
	runner.advance() # c2_wrong -> back to c2_trap_present

	var hit: Dictionary = runner.submit_three_way_trap(&"SLIP_KEY_UNRECOVERED", &"BAIT_KEY", &"TRUTH_UV_KEY")
	_assert(bool(hit.get("matched", false)) and int(hit.get("wrong_count", 9)) == 0, "Exact 3-way trap should match")
	runner.advance() # c2_break_2
	runner.advance() # c2_breach_cmd -> c2_obs_1
	_assert(not breach_fired.is_empty(), "Case 3 breach command should fire")
	runner.advance() # c2_obs_2
	runner.advance() # c2_obs_3
	runner.advance() # c2_end
	_assert(end_tags.has(&"CASE2_TRAP_SPRUNG"), "Case 2 bay should end with CASE2_TRAP_SPRUNG")
	_assert(cs.call("get_flag_bool", &"case2_trap_sprung"), "case2_trap_sprung flag missing")
	_assert(cs.call("get_flag_name", &"marsh_status") == &"IMMUNITY_REVOKED", "marsh_status should be IMMUNITY_REVOKED")
	print("  OK: Case 2 3-Way Trap Linker & Case 3 Glass Breach sequence verified")


func _test_save_load_roundtrip() -> void:
	var cs := root.get_node_or_null("CaseState")
	if cs == null:
		return
	var test_path: String = "user://test_redactors_save.json"
	_assert(cs.call("save_to_disk", test_path), "save_to_disk failed")
	_assert(cs.call("has_save", test_path), "has_save returned false")
	cs.call("reset_case")
	_assert(int(cs.get("active_case")) == 1, "reset_case should return to Case 1")
	_assert(cs.call("load_from_disk", test_path), "load_from_disk failed")
	_assert(int(cs.get("active_case")) == 2, "Loaded state should restore active_case=2")
	_assert(cs.call("get_flag_bool", &"case2_trap_sprung"), "Loaded state should restore case2_trap_sprung")
	_assert(cs.call("get_flag_name", &"bait_key") == &"UNRECOVERED", "Loaded state should restore bait_key")
	_assert(str(cs.call("get_breach_board_link_text")) == "D-01 <-> P-01", "Loaded state should restore board_links")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	cs.call("reset_case")
	print("  OK: JSON Save/Load round-trip verified")


func _test_new_ui_layouts() -> void:
	for sz: Vector2i in SIZES:
		var vp := SubViewport.new()
		vp.size = sz
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var bounds := Rect2(Vector2.ZERO, Vector2(sz))
		for path: String in [
			"res://scenes/ui/redaction_desk_hud.gd",
			"res://scenes/ui/overnight_sequence_modal.gd",
			"res://scenes/ui/pause_menu_modal.gd",
		]:
			var sc := load(path) as GDScript
			_assert(sc != null, "Failed to load UI: %s" % path)
			if sc == null:
				continue
			var ctrl := sc.new() as Control
			vp.add_child(ctrl)
			ctrl.visible = true
			if ctrl.has_method("open_desk"):
				ctrl.call("open_desk")
			elif ctrl.has_method("play_case1_overnight_leak"):
				ctrl.call("play_case1_overnight_leak")
			elif ctrl.has_method("focus_primary"):
				ctrl.call("focus_primary")
			await process_frame
			await process_frame
			_assert(bounds.grow(2.0).encloses(ctrl.get_global_rect()), "UI %s out of bounds at %s" % [path, str(sz)])
			_assert(vp.gui_get_focus_owner() != null, "Focus owner null for %s at %s" % [path, str(sz)])
			ctrl.visible = false
		vp.queue_free()
		await process_frame
	print("  OK: RedactionDeskHUD, OvernightSequenceModal & PauseMenuModal passed 3-resolution layout & focus checks")
