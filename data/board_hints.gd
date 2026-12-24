class_name BoardHints
extends RefCounted

## What right strings on the board give: one short question, written on the page of the case book it helps with.
## Strings are checked three at a time, see CaseState.
## A pair is right when the rest of the game joins the two clues as well: "Compare with" on a clue card, or a pair
## that breaks a lie in an interview. tests/test_case_book_and_board.gd keeps these lists the same.
## Several pairs can lead to the same thought.


static func for_case(case_number: int) -> Array[Dictionary]:
	if case_number == 2:
		return [
			_hint(&"C2_BAG", &"C2_BATCH_1", [[&"C2-01", &"C2-08"], [&"C2-02", &"C2-08"]]),
			_hint(&"C2_KEY", &"C2_BATCH_1", [[&"C2-01", &"C2-04"], [&"C2-02", &"C2-04"]]),
			_hint(&"C2_POWDER", &"C2_BATCH_1", [[&"C2-05", &"C2-06"], [&"C2-06", &"C2-08"]]),
			_hint(&"C2_TIME", &"C2_BATCH_2", [[&"C2-03", &"C2-07"]]),
			_hint(&"C2_LIE", &"C2_BATCH_2", [[&"C2-04", &"C2-05"]]),
		]
	return [
		_hint(&"C1_FALL", &"BATCH_1", [[&"P-04", &"D-01"], [&"P-02", &"P-04"]]),
		_hint(&"C1_CALL", &"BATCH_1", [[&"P-03", &"D-03"], [&"P-03", &"P-05"]]),
		_hint(&"C1_PILLS", &"BATCH_1", [[&"P-01", &"D-01"], [&"P-01", &"P-02"], [&"P-02", &"D-03"]]),
		_hint(&"C1_LOCK", &"BATCH_2", [[&"P-06", &"P-07"], [&"P-02", &"P-06"], [&"P-02", &"P-07"], [&"P-04", &"P-06"], [&"P-04", &"P-07"]]),
		_hint(&"C1_NOVAK", &"BATCH_2", [[&"P-01", &"P-07"], [&"P-06", &"D-02"], [&"P-07", &"D-02"]]),
		_hint(&"C1_REYES", &"BATCH_2", [[&"D-02", &"D-04"], [&"D-04", &"T-01"]]),
		_hint(&"C1_SHAPE", &"BATCH_3", [[&"P-08", &"T-01"]]),
		_hint(&"C1_BILL", &"BATCH_3", [[&"P-05", &"D-06"], [&"P-08", &"D-06"], [&"D-02", &"D-06"]]),
		_hint(&"C1_WAY", &"BATCH_3", [[&"P-05", &"P-08"], [&"P-05", &"D-02"]]),
		_hint(&"C1_PLAN", &"BATCH_3", [[&"D-05", &"P-07"], [&"D-05", &"D-02"], [&"D-05", &"T-01"], [&"D-05", &"P-04"]]),
	]


## The hint these two clues lead to, in any order. Empty when they don't belong together.
static func of_pair(a: StringName, b: StringName) -> StringName:
	for case_number: int in [1, 2]:
		for hint: Dictionary in for_case(case_number):
			for pair: Array in hint["pairs"]:
				if (pair[0] == a and pair[1] == b) or (pair[0] == b and pair[1] == a):
					return hint["id"]
	return &""


static func count_pairs(case_number: int) -> int:
	var count: int = 0
	for hint: Dictionary in for_case(case_number):
		count += (hint["pairs"] as Array).size()
	return count


static func get_hint(hint_id: StringName) -> Dictionary:
	for case_number: int in [1, 2]:
		for hint: Dictionary in for_case(case_number):
			if hint["id"] == hint_id:
				return hint
	return {}


## The page of the case book, as written on its tab.
static func page_of(hint_id: StringName) -> int:
	return int(String(get_hint(hint_id)["batch"]).right(1))


static func _hint(id: StringName, batch: StringName, pairs: Array) -> Dictionary:
	return {"id": id, "batch": batch, "text_key": StringName("HINT_%s" % id), "pairs": pairs}
