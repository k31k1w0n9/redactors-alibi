class_name Case1Database
extends RefCounted


static func build_clues() -> Array[ClueResource]:
	var list: Array[ClueResource] = []
	list.append(_make_clue(&"P-01", &"CLUE_P01_TITLE", &"CLUE_P01_SUMMARY", ClueResource.Kind.PHYSICAL, &"ZONE_304", [&"D-01", &"P-07"], false))
	list.append(_make_clue(&"P-02", &"CLUE_P02_TITLE", &"CLUE_P02_SUMMARY", ClueResource.Kind.PHYSICAL, &"ZONE_304", [&"P-01", &"D-03"], false))
	list.append(_make_clue(&"P-03", &"CLUE_P03_TITLE", &"CLUE_P03_SUMMARY", ClueResource.Kind.PHYSICAL, &"ZONE_304", [&"D-03", &"P-05"], false))
	list.append(_make_clue(&"P-04", &"CLUE_P04_TITLE", &"CLUE_P04_SUMMARY", ClueResource.Kind.PHYSICAL, &"ZONE_304", [&"D-01"], false))
	list.append(_make_clue(&"P-05", &"CLUE_P05_TITLE", &"CLUE_P05_SUMMARY", ClueResource.Kind.PHYSICAL, &"ZONE_304", [&"P-08", &"D-06"], false))
	list.append(_make_clue(&"P-06", &"CLUE_P06_TITLE", &"CLUE_P06_SUMMARY", ClueResource.Kind.PHYSICAL, &"ZONE_302", [&"P-07", &"D-02"], false))
	list.append(_make_clue(&"P-07", &"CLUE_P07_TITLE", &"CLUE_P07_SUMMARY", ClueResource.Kind.PHYSICAL, &"ZONE_302", [&"P-01", &"P-06", &"D-02", &"D-05"], false))
	list.append(_make_clue(&"P-08", &"CLUE_P08_TITLE", &"CLUE_P08_SUMMARY", ClueResource.Kind.PHYSICAL, &"ZONE_305", [&"P-05", &"D-06", &"T-01"], false))
	list.append(_make_clue(&"D-01", &"CLUE_D01_TITLE", &"CLUE_D01_SUMMARY", ClueResource.Kind.PAPER, &"TERMINAL", [&"P-01", &"P-04"], true))
	list.append(_make_clue(&"D-02", &"CLUE_D02_TITLE", &"CLUE_D02_SUMMARY", ClueResource.Kind.DIGITAL, &"TERMINAL", [&"P-06", &"P-07"], true))
	list.append(_make_clue(&"D-03", &"CLUE_D03_TITLE", &"CLUE_D03_SUMMARY", ClueResource.Kind.DIGITAL, &"TERMINAL", [&"P-02", &"P-03"], true))
	list.append(_make_clue(&"D-04", &"CLUE_D04_TITLE", &"CLUE_D04_SUMMARY", ClueResource.Kind.DIGITAL, &"TERMINAL", [&"D-02"], false))
	list.append(_make_clue(&"D-05", &"CLUE_D05_TITLE", &"CLUE_D05_SUMMARY", ClueResource.Kind.PAPER, &"TERMINAL", [&"P-07"], false))
	list.append(_make_clue(&"D-06", &"CLUE_D06_TITLE", &"CLUE_D06_SUMMARY", ClueResource.Kind.PAPER, &"TERMINAL", [&"P-05", &"P-08"], true))
	list.append(_make_clue(&"T-01", &"CLUE_T01_TITLE", &"CLUE_T01_SUMMARY", ClueResource.Kind.TESTIMONY, &"BAY", [&"P-08", &"D-04"], false))
	return list


static func get_clue_by_id(clue_id: StringName) -> ClueResource:
	for clue: ClueResource in build_clues():
		if clue.clue_id == clue_id:
			return clue
	return null


static func build_ledger_batches() -> Array[LedgerBatchResource]:
	var b1 := LedgerBatchResource.new()
	b1.batch_id = &"BATCH_1"
	b1.title_key = &"BATCH_1_TITLE"
	b1.clause_keys = PackedStringArray(["BATCH_1_C1", "BATCH_1_C2", "BATCH_1_C3"])
	b1.option_sets = [
		PackedStringArray(["OPT_B1_C1_A", "OPT_B1_C1_B", "OPT_B1_C1_C"]),
		PackedStringArray(["OPT_B1_C2_A", "OPT_B1_C2_B", "OPT_B1_C2_C"]),
		PackedStringArray(["OPT_B1_C3_A", "OPT_B1_C3_B", "OPT_B1_C3_C"]),
	]
	b1.expected_option_ids = [&"OPT_B1_C1_C", &"OPT_B1_C2_A", &"OPT_B1_C3_B"]

	var b2 := LedgerBatchResource.new()
	b2.batch_id = &"BATCH_2"
	b2.title_key = &"BATCH_2_TITLE"
	b2.clause_keys = PackedStringArray(["BATCH_2_C1", "BATCH_2_C2", "BATCH_2_C3"])
	b2.option_sets = [
		PackedStringArray(["OPT_B2_C1_A", "OPT_B2_C1_B", "OPT_B2_C1_C"]),
		PackedStringArray(["OPT_B2_C2_A", "OPT_B2_C2_B", "OPT_B2_C2_C"]),
		PackedStringArray(["OPT_B2_C3_A", "OPT_B2_C3_B", "OPT_B2_C3_C"]),
	]
	b2.expected_option_ids = [&"OPT_B2_C1_C", &"OPT_B2_C2_A", &"OPT_B2_C3_B"]

	var b3 := LedgerBatchResource.new()
	b3.batch_id = &"BATCH_3"
	b3.title_key = &"BATCH_3_TITLE"
	b3.clause_keys = PackedStringArray(["BATCH_3_C1", "BATCH_3_C2", "BATCH_3_C3"])
	b3.option_sets = [
		PackedStringArray(["OPT_B3_C1_A", "OPT_B3_C1_B", "OPT_B3_C1_C"]),
		PackedStringArray(["OPT_B3_C2_A", "OPT_B3_C2_B", "OPT_B3_C2_C"]),
		PackedStringArray(["OPT_B3_C3_A", "OPT_B3_C3_B", "OPT_B3_C3_C"]),
	]
	b3.expected_option_ids = [&"OPT_B3_C1_C", &"OPT_B3_C2_B", &"OPT_B3_C3_A"]

	return [b1, b2, b3]


static func build_reyes_graph() -> Dictionary:
	return {
		&"start": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["reyes", "composed"],
			"next": &"r_line_1",
		},
		&"r_line_1": {
			"type": "line",
			"speaker": &"TOMAS REYES (Records clerk)",
			"line_key": &"C1_BAY_REYES_01",
			"next": &"r_present_1",
		},
		&"r_present_1": {
			"type": "present_evidence",
			"prompt_key": &"UI_PROMPT_EVIDENCE_REYES",
			"press_speaker": &"TOMAS REYES (Records clerk)",
			"press_line_key": &"C1_PRESS_REYES_01",
			"valid_pairs": [
				[&"D-02", &"D-04"],
			],
			"choices": [
				{
					"label": "Present: Turnstile Exit (D-02) + Copier Counter (D-04)",
					"next": &"r_evasive_cmd",
					"penalty": 0,
					"set_flags": {&"case1_reyes_testimony": true},
					"unlock_clue": &"T-01",
				},
				{
					"label": "Present: Precinct Intake (D-01) + Weather Log (D-06)",
					"next": &"r_wrong",
					"penalty": 1,
					"adjourn_next": &"r_adjourn",
				},
			],
		},
		&"r_wrong": {
			"type": "line",
			"speaker": &"TOMAS REYES (Records clerk)",
			"line_key": &"C1_REBUTTAL_REYES",
			"next": &"r_present_1",
		},
		&"r_adjourn": {
			"type": "command",
			"cmd": &"reset_integrity",
			"args": [],
			"next": &"r_line_1",
		},
		&"r_evasive_cmd": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["reyes", "evasive"],
			"next": &"r_line_2",
		},
		&"r_line_2": {
			"type": "line",
			"speaker": &"TOMAS REYES (Records clerk)",
			"line_key": &"C1_BAY_REYES_02",
			"next": &"r_trap_cmd",
		},
		&"r_trap_cmd": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["reyes", "trap_sprung"],
			"next": &"r_line_3",
		},
		&"r_line_3": {
			"type": "line",
			"speaker": &"TOMAS REYES (Records clerk)",
			"line_key": &"C1_BAY_REYES_03",
			"next": &"r_end",
		},
		&"r_end": {
			"type": "end",
			"end_tag": &"REYES_CLEARED",
		},
	}


static func build_marsh_graph() -> Dictionary:
	return {
		&"start": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["marsh", "composed"],
			"next": &"m_must_answer",
		},
		&"m_must_answer": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_BAY_MARSH_00",
			"next": &"m_b1_line",
		},
		&"m_b1_line": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_BAY_MARSH_B1_01",
			"next": &"m_b1_present",
		},
		&"m_b1_present": {
			"type": "present_evidence",
			"prompt_key": &"UI_PROMPT_EVIDENCE_MARSH_B1",
			"press_speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"press_line_key": &"C1_PRESS_MARSH_B1",
			"valid_pairs": [
				[&"P-02", &"P-07"],
				[&"P-02", &"P-06"],
				[&"P-01", &"P-07"],
				[&"P-04", &"P-06"],
				[&"P-04", &"P-07"],
				[&"P-06", &"P-07"],
				[&"P-02", &"P-04"],
			],
			"choices": [
				{
					"label": "Present: Clear Tea Stain (P-02) + External MK-3 Spec (P-07)",
					"next": &"m_b1_cmd",
					"penalty": 0,
				},
				{
					"label": "Present: Intake Sheet (D-01) + Copier Log (D-04)",
					"next": &"m_b1_wrong",
					"penalty": 1,
					"adjourn_next": &"m_b1_adjourn",
				},
			],
		},
		&"m_b1_wrong": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_REBUTTAL_MARSH",
			"next": &"m_b1_present",
		},
		&"m_b1_adjourn": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_ADJOURN_MARSH",
			"next": &"m_b1_reset",
		},
		&"m_b1_reset": {
			"type": "command",
			"cmd": &"reset_integrity",
			"args": [],
			"next": &"m_b1_line",
		},
		&"m_b1_cmd": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["marsh", "evasive"],
			"next": &"m_b1_brk",
		},
		&"m_b1_brk": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_BAY_MARSH_B1_BRK",
			"next": &"m_b2_line",
		},
		&"m_b2_line": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_BAY_MARSH_B2_01",
			"next": &"m_b2_present",
		},
		&"m_b2_present": {
			"type": "present_evidence",
			"prompt_key": &"UI_PROMPT_EVIDENCE_MARSH_B2",
			"press_speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"press_line_key": &"C1_PRESS_MARSH_B2",
			"valid_pairs": [
				[&"D-02", &"P-05"],
				[&"D-02", &"D-06"],
				[&"D-06", &"P-05"],
				[&"D-06", &"P-08"],
				[&"P-05", &"P-08"],
			],
			"choices": [
				{
					"label": "Present: Basement Cage Log (D-02) + Limestone Heels (P-05/D-06)",
					"next": &"m_b2_cmd",
					"penalty": 0,
				},
				{
					"label": "Present: Bakelite Phone (P-03) + Copier Log (D-04)",
					"next": &"m_b2_wrong",
					"penalty": 1,
					"adjourn_next": &"m_b2_adjourn",
				},
			],
		},
		&"m_b2_wrong": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_REBUTTAL_MARSH",
			"next": &"m_b2_present",
		},
		&"m_b2_adjourn": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_ADJOURN_MARSH",
			"next": &"m_b2_reset",
		},
		&"m_b2_reset": {
			"type": "command",
			"cmd": &"reset_integrity",
			"args": [],
			"next": &"m_b2_line",
		},
		&"m_b2_cmd": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["marsh", "deception"],
			"next": &"m_b2_brk",
		},
		&"m_b2_brk": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_BAY_MARSH_B2_BRK",
			"next": &"m_b3_line",
		},
		&"m_b3_line": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_BAY_MARSH_B3_01",
			"next": &"m_b3_present",
		},
		&"m_b3_present": {
			"type": "present_evidence",
			"prompt_key": &"UI_PROMPT_EVIDENCE_MARSH_B3",
			"press_speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"press_line_key": &"C1_PRESS_MARSH_B3",
			"valid_pairs": [
				[&"D-05", &"T-01"],
				[&"D-05", &"P-04"],
				[&"D-05", &"D-02"],
				[&"D-05", &"P-07"],
			],
			"choices": [
				{
					"label": "Present: Work Order #304-L (D-05) + Reyes Coat (T-01/P-04)",
					"next": &"m_b3_cmd",
					"penalty": 0,
					"set_flags": {&"case1_marsh_cornered": true},
				},
				{
					"label": "Present: Vesperin Bottle (P-01) + Weather Log (D-06)",
					"next": &"m_b3_wrong",
					"penalty": 1,
					"adjourn_next": &"m_b3_adjourn",
				},
			],
		},
		&"m_b3_wrong": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_REBUTTAL_MARSH",
			"next": &"m_b3_present",
		},
		&"m_b3_adjourn": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_ADJOURN_MARSH",
			"next": &"m_b3_reset",
		},
		&"m_b3_reset": {
			"type": "command",
			"cmd": &"reset_integrity",
			"args": [],
			"next": &"m_b3_line",
		},
		&"m_b3_cmd": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["marsh", "trap_sprung"],
			"next": &"m_b3_brk",
		},
		&"m_b3_brk": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_BAY_MARSH_B3_BRK",
			"next": &"m_end",
		},
		&"m_end": {
			"type": "end",
			"end_tag": &"MARSH_CORNERED",
		},
	}


static func build_ambush_graph() -> Dictionary:
	return {
		&"start": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["marsh", "composed"],
			"next": &"a_move_1",
		},
		&"a_move_1": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_AMBUSH_MOVE_01",
			"next": &"a_move_2",
		},
		&"a_move_2": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_AMBUSH_MOVE_02",
			"next": &"a_move_3",
		},
		&"a_move_3": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_AMBUSH_MOVE_03",
			"next": &"a_deception_cmd",
		},
		&"a_deception_cmd": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["marsh", "deception"],
			"next": &"a_slip",
		},
		&"a_slip": {
			"type": "line",
			"speaker": &"CORINNE STERLING (Deputy Director of the police)",
			"line_key": &"C1_AMBUSH_SLIP_01",
			"next": &"a_mark_cmd",
		},
		&"a_mark_cmd": {
			"type": "command",
			"cmd": &"set_flag",
			"args": ["case1_leak_exposed", true],
			"next": &"a_end",
		},
		&"a_end": {
			"type": "end",
			"end_tag": &"CASE1_LEAK_EXPOSED",
		},
	}


static func get_all_dialogue_line_keys() -> PackedStringArray:
	return PackedStringArray([
		"C1_BAY_REYES_01",
		"C1_BAY_REYES_02",
		"C1_BAY_REYES_03",
		"C1_BAY_MARSH_00",
		"C1_BAY_MARSH_B1_01",
		"C1_BAY_MARSH_B1_BRK",
		"C1_BAY_MARSH_B2_01",
		"C1_BAY_MARSH_B2_BRK",
		"C1_BAY_MARSH_B3_01",
		"C1_BAY_MARSH_B3_BRK",
		"C1_AMBUSH_MOVE_01",
		"C1_AMBUSH_MOVE_02",
		"C1_AMBUSH_MOVE_03",
		"C1_AMBUSH_SLIP_01",
		"C1_PRESS_REYES_01",
		"C1_PRESS_MARSH_B1",
		"C1_PRESS_MARSH_B2",
		"C1_PRESS_MARSH_B3",
		"C1_REBUTTAL_REYES",
		"C1_REBUTTAL_MARSH",
		"C1_ADJOURN_MARSH",
	])


static func _make_clue(
	id: StringName,
	title: StringName,
	summary: StringName,
	kind: ClueResource.Kind,
	zone: StringName,
	links: Array[StringName],
	pub_known: bool
) -> ClueResource:
	var res := ClueResource.new()
	res.clue_id = id
	res.title_key = title
	res.summary_key = summary
	res.kind = kind
	res.zone_id = zone
	res.linked_ids = links
	res.is_public_known = pub_known
	return res
