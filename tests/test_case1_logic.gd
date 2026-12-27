extends SceneTree

var _errors: Array[String] = []


func _initialize() -> void:
	await process_frame
	_ensure_translation()
	_test_clues_and_locale()
	_test_ledger_batch_lock()
	_test_dialogue_graphs_validation()
	_test_full_case1_simulation()

	if _errors.is_empty():
		print("test_case1_logic: ALL CHECKS PASSED")
		quit(0)
	else:
		for e: String in _errors:
			printerr("FAIL: %s" % e)
		print("test_case1_logic: %d FAILURE(S)" % _errors.size())
		quit(1)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)


func _ensure_translation() -> void:
	var path: String = "res://data/locale/case1_en.en.translation"
	if ResourceLoader.exists(path):
		var tr_res := load(path) as Translation
		if tr_res != null:
			TranslationServer.add_translation(tr_res)
			TranslationServer.set_locale("en")
	else:
		_errors.append("Compiled translation missing: %s" % path)


func _test_clues_and_locale() -> void:
	var clues: Array[ClueResource] = Case1Database.build_clues()
	_assert(clues.size() == 15, "Expected 15 clues (P-01..08, D-01..06, T-01), got %d" % clues.size())
	var required_ids: Array[StringName] = [
		&"P-01", &"P-02", &"P-03", &"P-04", &"P-05", &"P-06", &"P-07", &"P-08",
		&"D-01", &"D-02", &"D-03", &"D-04", &"D-05", &"D-06", &"T-01",
	]
	var found: Dictionary[StringName, bool] = {}
	for c: ClueResource in clues:
		found[c.clue_id] = true
		var title_t: String = tr(String(c.title_key))
		var sum_t: String = tr(String(c.summary_key))
		_assert(title_t != String(c.title_key) and not title_t.is_empty(), "Untranslated title key: %s" % String(c.title_key))
		_assert(sum_t != String(c.summary_key) and not sum_t.is_empty(), "Untranslated summary key: %s" % String(c.summary_key))
	for req: StringName in required_ids:
		_assert(found.has(req), "Missing required clue ID: %s" % String(req))

	var line_keys: PackedStringArray = Case1Database.get_all_dialogue_line_keys()
	for lk: String in line_keys:
		var text: String = tr(lk)
		_assert(text != lk and not text.is_empty(), "Untranslated dialogue key: %s" % lk)
		_assert(text.length() <= 120, "Dialogue line exceeds 120 chars (%d): %s -> %s" % [text.length(), lk, text])
	print("  OK: clues=%d, dialogue_keys=%d (all <=120 chars)" % [clues.size(), line_keys.size()])


func _test_ledger_batch_lock() -> void:
	var batches: Array[LedgerBatchResource] = Case1Database.build_ledger_batches()
	_assert(batches.size() == 3, "Expected 3 batches, got %d" % batches.size())
	for b: LedgerBatchResource in batches:
		var exp: Array[StringName] = b.expected_option_ids
		_assert(exp.size() == 3, "Batch %s expected 3 clauses" % String(b.batch_id))
		_assert(b.evaluate_batch(exp) == 0, "Batch %s should pass exact match" % String(b.batch_id))
		_assert(b.is_batch_valid(exp), "Batch %s is_batch_valid failed" % String(b.batch_id))
		var one_wrong: Array[StringName] = exp.duplicate()
		one_wrong[0] = &"WRONG_OPT"
		_assert(b.evaluate_batch(one_wrong) == 1, "Batch %s 1-wrong mismatch expected 1" % String(b.batch_id))
		_assert(not b.is_batch_valid(one_wrong), "Batch %s should reject 1-wrong" % String(b.batch_id))
		var two_wrong: Array[StringName] = exp.duplicate()
		two_wrong[0] = &"WRONG_A"
		two_wrong[2] = &"WRONG_C"
		_assert(b.evaluate_batch(two_wrong) == 2, "Batch %s 2-wrong mismatch expected 2" % String(b.batch_id))
		_assert(b.evaluate_batch([&"X", &"Y", &"Z"]) == 3, "Batch %s 3-wrong mismatch expected 3" % String(b.batch_id))
	print("  OK: 3x3 batch lock strictly rejects 1/2/3 mismatches and accepts exact 3/3")


func _test_dialogue_graphs_validation() -> void:
	var r_errs: PackedStringArray = DialogueRunner.validate_graph(Case1Database.build_reyes_graph(), &"start")
	var m_errs: PackedStringArray = DialogueRunner.validate_graph(Case1Database.build_marsh_graph(), &"start")
	var a_errs: PackedStringArray = DialogueRunner.validate_graph(Case1Database.build_ambush_graph(), &"start")
	for e: String in r_errs:
		_errors.append("Reyes graph: %s" % e)
	for e: String in m_errs:
		_errors.append("Sterling graph: %s" % e)
	for e: String in a_errs:
		_errors.append("Ambush graph: %s" % e)
	print("  OK: validate_graph passed (Reyes=%d, Sterling=%d, Ambush=%d errors)" % [r_errs.size(), m_errs.size(), a_errs.size()])


func _test_full_case1_simulation() -> void:
	var cs := root.get_node_or_null("CaseState")
	_assert(cs != null, "CaseState autoload missing")
	if cs == null:
		return
	cs.call("reset_case")

	# Lock Batch 1 first to confirm adjourn resets integrity without dropping locked batches
	cs.call("lock_batch", &"BATCH_1")
	_assert(cs.call("is_batch_locked", &"BATCH_1"), "BATCH_1 should be locked")

	var runner := DialogueRunner.new()
	var seen_states: Array[StringName] = []
	runner.command_dispatched.connect(func(cmd: StringName, args: Array) -> void:
		if cmd == &"glass_state" and args.size() >= 2:
			var st: StringName = StringName(str(args[1]).to_upper())
			if not seen_states.has(st):
				seen_states.append(st)
	)

	# Reyes warm-up: wrong choice penalizes -1, loops safely, then right choice unlocks T-01
	runner.start(Case1Database.build_reyes_graph(), &"start")
	runner.advance() # r_line_1 -> r_present_1
	runner.select_choice(1) # wrong pair -> -1 integrity
	_assert(int(cs.get("integrity")) == 3, "Expected integrity 3 after wrong Reyes choice, got %d" % int(cs.get("integrity")))
	runner.advance() # r_wrong -> r_present_1
	runner.select_choice(0) # correct pair -> unlocks T-01
	_assert(cs.call("has_clue", &"T-01"), "T-01 should be unlocked by Reyes")
	_assert(cs.call("get_flag_bool", &"case1_reyes_testimony"), "case1_reyes_testimony flag should be true")
	runner.advance() # r_line_2 -> r_trap_cmd -> r_line_3
	runner.advance() # r_line_3 -> r_end

	# Sterling 3-beat: exhaust integrity 3 -> 0 to test adjourn reset preserving BATCH_1
	seen_states.clear()
	runner.start(Case1Database.build_marsh_graph(), &"start")
	runner.advance() # m_must_answer -> m_b1_line
	runner.advance() # m_b1_line -> m_b1_present
	runner.select_choice(1) # 3 -> 2
	runner.advance()
	runner.select_choice(1) # 2 -> 1
	runner.advance()
	runner.select_choice(1) # 1 -> 0 -> m_b1_adjourn
	runner.advance() # m_b1_adjourn -> m_b1_reset -> m_b1_line
	_assert(int(cs.get("integrity")) == 4, "Adjourn should restore integrity to 4, got %d" % int(cs.get("integrity")))
	_assert(cs.call("is_batch_locked", &"BATCH_1"), "Adjourn must preserve locked BATCH_1")

	# Clear all 3 Sterling beats and verify all 4 glass states emitted
	runner.advance() # m_b1_present
	runner.select_choice(0) # evasive -> m_b1_brk
	runner.advance() # m_b2_line
	runner.advance() # m_b2_present
	runner.select_choice(0) # deception -> m_b2_brk
	runner.advance() # m_b3_line
	runner.advance() # m_b3_present
	runner.select_choice(0) # trap_sprung -> m_b3_brk
	runner.advance() # m_end
	for expected_state: StringName in [&"COMPOSED", &"EVASIVE", &"DECEPTION", &"TRAP_SPRUNG"]:
		_assert(seen_states.has(expected_state), "Sterling run missed glass state: %s" % String(expected_state))

	# Honest filing & Case 1 -> Case 2 Modular Bait Tags
	cs.call("lock_batch", &"BATCH_2")
	cs.call("lock_batch", &"BATCH_3")
	_assert(cs.call("are_all_batches_locked"), "All 3 batches should be locked")
	cs.call("complete_case1_honest_filing")
	_assert(cs.call("get_flag_bool", &"case1_report_leaked"), "case1_report_leaked missing")
	_assert(cs.call("get_flag_name", &"reyes_status") == &"RECANTED_BY_LEAK", "reyes_status mismatch")
	_assert(cs.call("get_flag_name", &"marsh_status") == &"IMMUNITY_ACTIVE", "marsh_status mismatch")
	_assert(cs.call("get_flag_name", &"b14_voucher_state") == &"MISSING_IN_TRANSIT", "b14_voucher_state mismatch")
	_assert(cs.call("get_flag_name", &"mole_channel_exposed") == &"REVIEW_BOARD_OUTBOX", "mole_channel_exposed mismatch")
	print("  OK: Reyes/Sterling simulations, adjourn preservation, 4 glass states & 5 bait tags verified")
