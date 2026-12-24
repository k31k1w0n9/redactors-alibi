class_name Case2Database
extends RefCounted

## Canonical Case 2 ("The Voucher Vault") database:
## - 8 clues (3 Publicly Known checked by the Plausibility Valve + 5 Private)
## - 2x3 Private Evidence Lock batches (must lock before Redaction Desk unlocks)
## - 3 Public Report fields with Honest / Fluted Redact / Crimson Bait / Absurd Lie modes
## - Plausibility Valve evaluator + dynamic 3-way trap interrogation graph

const PLAUSIBILITY_LIMIT: float = 0.65


static func build_clues() -> Array[ClueResource]:
	var list: Array[ClueResource] = []
	list.append(_make_clue(&"C2-01", &"CLUE_C2_01_TITLE", &"CLUE_C2_01_SUMMARY", ClueResource.Kind.PAPER, &"VAULT_ANNEX", [&"C2-04", &"C2-08"], true))
	list.append(_make_clue(&"C2-02", &"CLUE_C2_02_TITLE", &"CLUE_C2_02_SUMMARY", ClueResource.Kind.PAPER, &"VAULT_ANNEX", [&"C2-04", &"C2-08"], true))
	list.append(_make_clue(&"C2-03", &"CLUE_C2_03_TITLE", &"CLUE_C2_03_SUMMARY", ClueResource.Kind.DIGITAL, &"VAULT_ANNEX", [&"C2-07"], true))
	list.append(_make_clue(&"C2-04", &"CLUE_C2_04_TITLE", &"CLUE_C2_04_SUMMARY", ClueResource.Kind.PHYSICAL, &"ZONE_302", [&"C2-01", &"C2-05"], false))
	list.append(_make_clue(&"C2-05", &"CLUE_C2_05_TITLE", &"CLUE_C2_05_SUMMARY", ClueResource.Kind.TESTIMONY, &"IA_DESK", [&"C2-04", &"C2-06"], false))
	list.append(_make_clue(&"C2-06", &"CLUE_C2_06_TITLE", &"CLUE_C2_06_SUMMARY", ClueResource.Kind.PHYSICAL, &"VAULT_ANNEX", [&"C2-05", &"C2-08"], false))
	list.append(_make_clue(&"C2-07", &"CLUE_C2_07_TITLE", &"CLUE_C2_07_SUMMARY", ClueResource.Kind.DIGITAL, &"TERMINAL", [&"C2-03"], false))
	list.append(_make_clue(&"C2-08", &"CLUE_C2_08_TITLE", &"CLUE_C2_08_SUMMARY", ClueResource.Kind.DIGITAL, &"VAULT_ANNEX", [&"C2-02", &"C2-06"], false))
	return list


static func get_clue_by_id(clue_id: StringName) -> ClueResource:
	for clue: ClueResource in build_clues():
		if clue.clue_id == clue_id:
			return clue
	return null


static func build_ledger_batches() -> Array[LedgerBatchResource]:
	var b1 := LedgerBatchResource.new()
	b1.batch_id = &"C2_BATCH_1"
	b1.title_key = &"C2_BATCH_1_TITLE"
	b1.clause_keys = PackedStringArray(["C2_B1_C1", "C2_B1_C2", "C2_B1_C3"])
	b1.option_sets = [
		PackedStringArray(["C2_OPT_B1_C1_A", "C2_OPT_B1_C1_B", "C2_OPT_B1_C1_C"]),
		PackedStringArray(["C2_OPT_B1_C2_A", "C2_OPT_B1_C2_B", "C2_OPT_B1_C2_C"]),
		PackedStringArray(["C2_OPT_B1_C3_A", "C2_OPT_B1_C3_B", "C2_OPT_B1_C3_C"]),
	]
	b1.expected_option_ids = [&"C2_OPT_B1_C1_B", &"C2_OPT_B1_C2_C", &"C2_OPT_B1_C3_A"]

	var b2 := LedgerBatchResource.new()
	b2.batch_id = &"C2_BATCH_2"
	b2.title_key = &"C2_BATCH_2_TITLE"
	b2.clause_keys = PackedStringArray(["C2_B2_C1", "C2_B2_C2", "C2_B2_C3"])
	b2.option_sets = [
		PackedStringArray(["C2_OPT_B2_C1_A", "C2_OPT_B2_C1_B", "C2_OPT_B2_C1_C"]),
		PackedStringArray(["C2_OPT_B2_C2_A", "C2_OPT_B2_C2_B", "C2_OPT_B2_C2_C"]),
		PackedStringArray(["C2_OPT_B2_C3_A", "C2_OPT_B2_C3_B", "C2_OPT_B2_C3_C"]),
	]
	b2.expected_option_ids = [&"C2_OPT_B2_C1_B", &"C2_OPT_B2_C2_A", &"C2_OPT_B2_C3_C"]

	return [b1, b2]


## Specification of the 3 manipulable lines on the Official Bureau Audit Report.
static func get_redaction_fields() -> Array[Dictionary]:
	return [
		{
			"field_id": &"bait_key",
			"row_index": 0,
			"label_key": &"C2_RD_F1_LABEL",
			"public_guard_clue": &"C2-01",
			"options": [
				{
					"mode": &"HONEST",
					"lens": &"NONE",
					"short": "Clear Truth",
					"text_key": &"C2_RD_F1_HONEST",
					"risk": 0.0,
					"bait_value": &"",
					"contradiction": "",
				},
				{
					"mode": &"REDACTED",
					"lens": &"CLEAR",
					"short": "Fluted Redact",
					"text_key": &"C2_RD_F1_REDACT",
					"risk": 0.16,
					"bait_value": &"KEY_REDACTED",
					"contradiction": "",
				},
				{
					"mode": &"REFRACTED_PLAUSIBLE",
					"lens": &"RED",
					"short": "Crimson Bait",
					"text_key": &"C2_RD_F1_BAIT",
					"risk": 0.22,
					"bait_value": &"UNRECOVERED",
					"contradiction": "",
				},
				{
					"mode": &"REFRACTED_ABSURD",
					"lens": &"RED",
					"short": "Absurd Lie",
					"text_key": &"C2_RD_F1_ABSURD",
					"risk": 0.76,
					"bait_value": &"",
					"contradiction": "Contradicts PUBLIC RECORD C2-01 (Deputies inspected Office 301 safe at 07:00).",
				},
			],
		},
		{
			"field_id": &"bait_time_window",
			"row_index": 1,
			"label_key": &"C2_RD_F2_LABEL",
			"public_guard_clue": &"C2-03",
			"options": [
				{
					"mode": &"HONEST",
					"lens": &"NONE",
					"short": "Clear Truth",
					"text_key": &"C2_RD_F2_HONEST",
					"risk": 0.0,
					"bait_value": &"",
					"contradiction": "",
				},
				{
					"mode": &"REDACTED",
					"lens": &"CLEAR",
					"short": "Fluted Redact",
					"text_key": &"C2_RD_F2_REDACT",
					"risk": 0.14,
					"bait_value": &"WINDOW_REDACTED",
					"contradiction": "",
				},
				{
					"mode": &"REFRACTED_PLAUSIBLE",
					"lens": &"RED",
					"short": "Crimson Bait",
					"text_key": &"C2_RD_F2_BAIT",
					"risk": 0.20,
					"bait_value": &"20:30_TO_21:00",
					"contradiction": "",
				},
				{
					"mode": &"REFRACTED_ABSURD",
					"lens": &"RED",
					"short": "Absurd Lie",
					"text_key": &"C2_RD_F2_ABSURD",
					"risk": 0.72,
					"bait_value": &"",
					"contradiction": "Contradicts PUBLIC RECORD C2-03 (Sub-basement corridor lights stay ON all night).",
				},
			],
		},
		{
			"field_id": &"bait_witness_lead",
			"row_index": 2,
			"label_key": &"C2_RD_F3_LABEL",
			"public_guard_clue": &"C2-02",
			"options": [
				{
					"mode": &"HONEST",
					"lens": &"NONE",
					"short": "Clear Truth",
					"text_key": &"C2_RD_F3_HONEST",
					"risk": 0.0,
					"bait_value": &"",
					"contradiction": "",
				},
				{
					"mode": &"REDACTED",
					"lens": &"CLEAR",
					"short": "Fluted Redact",
					"text_key": &"C2_RD_F3_REDACT",
					"risk": 0.14,
					"bait_value": &"WITHHELD",
					"contradiction": "",
				},
				{
					"mode": &"REFRACTED_PLAUSIBLE",
					"lens": &"RED",
					"short": "Crimson Bait",
					"text_key": &"C2_RD_F3_BAIT",
					"risk": 0.18,
					"bait_value": &"NO_CORRIDOR_WITNESS",
					"contradiction": "",
				},
				{
					"mode": &"REFRACTED_ABSURD",
					"lens": &"RED",
					"short": "Absurd Lie",
					"text_key": &"C2_RD_F3_ABSURD",
					"risk": 0.72,
					"bait_value": &"",
					"contradiction": "Contradicts PUBLIC RECORD C2-02 (06:45 diplomatic pouch transfer is on public docket).",
				},
			],
		},
	]


## Evaluates the player's current Redaction Desk draft against publicly known facts.
static func evaluate_redaction_draft(draft: Dictionary) -> Dictionary:
	var risk: float = 0.0
	var warnings: PackedStringArray = PackedStringArray()
	var bait_tags: Dictionary[StringName, StringName] = {}
	var clear_row: int = -1
	var red_row: int = -1
	var has_contradiction: bool = false

	for field: Dictionary in get_redaction_fields():
		var fid: StringName = field["field_id"]
		var row_idx: int = int(field["row_index"])
		var chosen_mode: StringName = StringName(str(draft.get(fid, &"HONEST")))
		var options: Array = field["options"] as Array
		for opt_v: Variant in options:
			var opt := opt_v as Dictionary
			if opt["mode"] == chosen_mode:
				risk += float(opt["risk"])
				var lens_kind: StringName = opt["lens"]
				if lens_kind == &"CLEAR":
					clear_row = row_idx
				elif lens_kind == &"RED":
					red_row = row_idx
				var contra: String = str(opt["contradiction"])
				if not contra.is_empty():
					has_contradiction = true
					warnings.append(contra)
				var bval: StringName = opt["bait_value"]
				if bval != &"":
					bait_tags[fid] = bval
				break

	var clamped_risk: float = clampf(risk, 0.0, 1.0)
	var plausible: bool = (not has_contradiction) and (clamped_risk <= PLAUSIBILITY_LIMIT)
	if not plausible and warnings.is_empty():
		warnings.append("Cumulative risk exceeds Plausibility Valve threshold (65%).")
	return {
		"risk": clamped_risk,
		"plausible": plausible,
		"warnings": warnings,
		"bait_tags": bait_tags,
		"clear_row": clear_row,
		"red_row": red_row,
	}


static func pick_primary_bait_field(bait_tags: Dictionary) -> StringName:
	if bait_tags.has(&"bait_key") and bait_tags[&"bait_key"] == &"UNRECOVERED":
		return &"bait_key"
	if bait_tags.has(&"bait_time_window") and bait_tags[&"bait_time_window"] == &"20:30_TO_21:00":
		return &"bait_time_window"
	if bait_tags.has(&"bait_witness_lead") and bait_tags[&"bait_witness_lead"] != &"":
		return &"bait_witness_lead"
	if bait_tags.has(&"bait_key") and bait_tags[&"bait_key"] != &"":
		return &"bait_key"
	if bait_tags.has(&"bait_time_window") and bait_tags[&"bait_time_window"] != &"":
		return &"bait_time_window"
	return &"bait_key"


## Builds the dynamic Friday 08:10 Glass Bay 3-Way Trap encounter tailored to the player's planted bait tags.
static func build_case2_trap_graph(primary_bait: StringName) -> Dictionary:
	var slip_key: StringName = &"C2_BAY_MARSH_SLIP_KEY"
	var expected_slip: StringName = &"SLIP_KEY_UNRECOVERED"
	var expected_bait: StringName = &"BAIT_KEY"
	var expected_truth: StringName = &"TRUTH_UV_KEY"

	if primary_bait == &"bait_time_window":
		slip_key = &"C2_BAY_MARSH_SLIP_WIN"
		expected_slip = &"SLIP_2330_WINDOW"
		expected_bait = &"BAIT_WINDOW"
		expected_truth = &"TRUTH_ROTATION_DUST"
	elif primary_bait == &"bait_witness_lead":
		slip_key = &"C2_BAY_MARSH_SLIP_WIT"
		expected_slip = &"SLIP_NO_WITNESS"
		expected_bait = &"BAIT_WITNESS"
		expected_truth = &"TRUTH_REYES_RADIATOR"

	var slips: Array[Dictionary] = [
		{"id": &"SLIP_IMMUNITY", "label": "Live Claim: \"My immunity still stands—I stayed home.\""},
		{"id": &"SLIP_KEY_UNRECOVERED", "label": "Live Slip: \"Your office couldn't recover Key K-14 before Monday.\""},
		{"id": &"SLIP_2330_WINDOW", "label": "Live Slip: \"You only watch 20:30–21:00; 23:30 is unmonitored.\""},
		{"id": &"SLIP_NO_WITNESS", "label": "Live Slip: \"Zero corridor witnesses & routine 06:45 pouch.\""},
	]
	# Present 3 crisp options: the active live slip + 2 plausible distractors
	var shown_slips: Array[Dictionary] = [slips[0]]
	for s: Dictionary in slips:
		if s["id"] == expected_slip:
			shown_slips.append(s)
	for s: Dictionary in slips:
		if shown_slips.size() >= 3:
			break
		if s["id"] != &"SLIP_IMMUNITY" and s["id"] != expected_slip:
			shown_slips.append(s)

	var baits: Array[Dictionary] = [
		{"id": &"BAIT_KEY", "label": "Public Bait (Line 1): Key #K-14 unrecovered / B-14 untouched"},
		{"id": &"BAIT_WINDOW", "label": "Public Bait (Line 2): 20:30–21:00 focus / 23:30 unmonitored"},
		{"id": &"BAIT_WITNESS", "label": "Public Bait (Line 3): Witness withheld / 06:45 routine filing"},
	]
	var truths: Array[Dictionary] = [
		{"id": &"TRUTH_UV_KEY", "label": "Private Truth: Key #K14-B wax imprint + UV dust on B-14 latch"},
		{"id": &"TRUTH_ROTATION_DUST", "label": "Private Truth: Mole leaks by 23:15 -> 23:30 shift + B-14 UV dust"},
		{"id": &"TRUTH_REYES_RADIATOR", "label": "Private Truth: Reyes note on radiator key blank + B-14 UV dust"},
	]

	return {
		&"start": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["marsh", "composed"],
			"next": &"c2_open",
		},
		&"c2_open": {
			"type": "line",
			"speaker": &"CORINNE MARSH (#ADM-04) — FRI 08:10",
			"line_key": &"C2_BAY_MARSH_OPEN",
			"next": &"c2_evasive_cmd",
		},
		&"c2_evasive_cmd": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["marsh", "deception"],
			"next": &"c2_slip_line",
		},
		&"c2_slip_line": {
			"type": "line",
			"speaker": &"CORINNE MARSH (#ADM-04) — FRI 08:10",
			"line_key": slip_key,
			"next": &"c2_trap_present",
		},
		&"c2_trap_present": {
			"type": "trap_three_way",
			"prompt_key": &"UI_PROMPT_TRAP_THREE_WAY",
			"press_speaker": &"CORINNE MARSH (#ADM-04)",
			"press_line_key": &"C2_BAY_MARSH_PRESS",
			"slips": shown_slips,
			"baits": baits,
			"truths": truths,
			"expected_slip": expected_slip,
			"expected_bait": expected_bait,
			"expected_truth": expected_truth,
			"success_next": &"c2_trap_cmd",
			"wrong_next": &"c2_wrong",
			"adjourn_next": &"c2_adjourn",
			"penalty": 1,
		},
		&"c2_wrong": {
			"type": "line",
			"speaker": &"CORINNE MARSH (#ADM-04)",
			"line_key": &"C2_BAY_MARSH_WRONG",
			"next": &"c2_trap_present",
		},
		&"c2_adjourn": {
			"type": "line",
			"speaker": &"CORINNE MARSH (#ADM-04)",
			"line_key": &"C2_BAY_MARSH_ADJOURN",
			"next": &"c2_reset",
		},
		&"c2_reset": {
			"type": "command",
			"cmd": &"reset_integrity",
			"args": [],
			"next": &"c2_slip_line",
		},
		&"c2_trap_cmd": {
			"type": "command",
			"cmd": &"glass_state",
			"args": ["marsh", "trap_sprung"],
			"next": &"c2_break_1",
		},
		&"c2_break_1": {
			"type": "line",
			"speaker": &"CORINNE MARSH (#ADM-04)",
			"line_key": &"C2_BAY_MARSH_BREAK",
			"next": &"c2_break_2",
		},
		&"c2_break_2": {
			"type": "line",
			"speaker": &"CORINNE MARSH (#ADM-04)",
			"line_key": &"C2_BAY_MARSH_FALL",
			"next": &"c2_breach_cmd",
		},
		&"c2_breach_cmd": {
			"type": "command",
			"cmd": &"trigger_case3_breach",
			"args": [],
			"next": &"c2_obs_1",
		},
		&"c2_obs_1": {
			"type": "line",
			"speaker": &"THE OBSERVER (BEHIND HUD GLASS)",
			"line_key": &"C2_BREACH_OBSERVER_01",
			"next": &"c2_obs_2",
		},
		&"c2_obs_2": {
			"type": "line",
			"speaker": &"THE OBSERVER (BEHIND HUD GLASS)",
			"line_key": &"C2_BREACH_OBSERVER_02",
			"format_board_link": true,
			"next": &"c2_obs_3",
		},
		&"c2_obs_3": {
			"type": "line",
			"speaker": &"THE OBSERVER (BEHIND HUD GLASS)",
			"line_key": &"C2_BREACH_OBSERVER_03",
			"next": &"c2_end",
		},
		&"c2_end": {
			"type": "end",
			"end_tag": &"CASE2_TRAP_SPRUNG",
		},
	}


static func get_all_dialogue_line_keys() -> PackedStringArray:
	return PackedStringArray([
		"C2_BAY_MARSH_OPEN",
		"C2_BAY_MARSH_SLIP_KEY",
		"C2_BAY_MARSH_SLIP_WIN",
		"C2_BAY_MARSH_SLIP_WIT",
		"C2_BAY_MARSH_PRESS",
		"C2_BAY_MARSH_WRONG",
		"C2_BAY_MARSH_ADJOURN",
		"C2_BAY_MARSH_BREAK",
		"C2_BAY_MARSH_FALL",
		"C2_BREACH_OBSERVER_01",
		"C2_BREACH_OBSERVER_02",
		"C2_BREACH_OBSERVER_03",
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
