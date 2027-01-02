extends SceneTree

## Reads every text of the game and checks the facts in it: times, numbers and names.
## Whoever makes a text shorter or nicer later must not lose the one word that solves a case.
## - NEEDED: what a text must hold, because an answer, a right pair or another text depends on it
## - TIMES: every time that may be written anywhere, and what happens then. A new time has to be added here first.
##   America reads a clock of 12 hours. "AM" or "PM" may be left out where only one of the two is in this list, as people do in speech
## - GONE: old names and old facts that must not come back

const NEEDED: Dictionary = {
	# Case 1
	"CLUE_P01_SUMMARY": ["30 pills", "18", "yellow oil", "smooth glove"], "CLUE_P02_SUMMARY": ["pill dust", "spilled tea is clear"],
	"CLUE_P03_SUMMARY": ["visitor's chair"], "CLUE_P04_SUMMARY": ["gray hair", "blood", "lamp is clean"],
	"CLUE_P05_SUMMARY": ["damp", "narrow heel", "White stone dust"], "CLUE_P06_SUMMARY": ["only locks from outside", "with a key", "Victor's key hangs inside", "yellow oil"],
	"CLUE_P07_SUMMARY": ["Yellow oil", "Two keys lock 304: Victor's and MK-3", "rough cloth gloves"], "CLUE_P08_SUMMARY": ["shapes", "white stone alley", "back door", "Civic Club"],
	"CLUE_D01_SUMMARY": ["pills", "fall on the lamp", "locked", "accident", "Sterling"],
	"CLUE_D02_SUMMARY": ["7:30 PM Reyes leaves", "7:40 Victor enters 304", "8:18 Sterling leaves", "8:52-9:04 Novak in basement", "Hall tape: 8:48 lights off.", "Cut out until 9:08, lights on."],
	"CLUE_D03_SUMMARY": ["8:54", "Voucher 409", "8:56", "4-second call to your office", "9:01"], "CLUE_D04_SUMMARY": ["42 pages", "8:34-8:46", "Reyes"],
	"CLUE_D05_SUMMARY": ["Sterling to Novak", "hall light", "after 8:45 PM", "basement"], "CLUE_D06_SUMMARY": ["8:35", "8:24", "9:14", "10:20 signed", "Sterling"],
	"CLUE_T01_SUMMARY": ["9:02", "heels", "belted coat"],
	"CLUE_P08_TITLE": ["Door glass", "map"], "POST_BOX_NOTE": ["always full", "Whose is it?"],
	"C1_BAY_REYES_01": ["7:30"], "C1_BAY_REYES_02": ["back door", "before the rain"], "C1_BAY_REYES_03": ["9:02", "heels", "belted coat"],
	"C1_BAY_MARSH_B1_01": ["Locked from the inside", "pills", "fall on the lamp"], "C1_BAY_MARSH_B2_01": ["Civic Club", "10:20"], "C1_BAY_MARSH_B3_01": ["light", "Novak"],
	"C1_BAY_MARSH_B3_BRK": ["Voucher 409"], "C1_AMBUSH_MOVE_03": ["safe", "empty", "Review Board"], "C1_AMBUSH_SLIP_01": ["white dust", "forty-two"],
	"OPT_B1_C1_C": ["steel cabinet"], "OPT_B1_C2_A": ["8:56"], "OPT_B2_C1_C": ["MK-3"], "OPT_B2_C2_A": ["basement"], "OPT_B2_C3_B": ["copy"], "OPT_B3_C1_C": ["Corinne Sterling"],
	# Case 2
	"CLUE_C2_01_SUMMARY": ["safe is empty", "B-14 after 6:45", "K-14"], "CLUE_C2_02_SUMMARY": ["6:45 AM", "B-14"], "CLUE_C2_03_SUMMARY": ["11:30 PM", "15 minutes", "lights stay on all night"],
	"CLUE_C2_04_SUMMARY": ["K-14", "Wax", "Key list", "6:38 AM"], "CLUE_C2_05_SUMMARY": ["Sterling", "second key K-14", "missed the locker"],
	"CLUE_C2_06_SUMMARY": ["powder", "B-14", "blue"], "CLUE_C2_07_SUMMARY": ["10:30 PM", "11:15", "Sterling"], "CLUE_C2_08_SUMMARY": ["5 ounces", "B-14", "voucher"],
	"C2_RD_F1_HONEST": ["K-14", "powder", "B-14"], "C2_RD_F2_HONEST": ["11:30 PM"], "C2_RD_F2_BAIT": ["9 PM"], "C2_RD_F3_HONEST": ["Reyes", "second key"],
	"C2_BAY_MARSH_SLIP_WIN": ["9 PM"], "C2_OPT_B2_C1_B": ["11:15"], "C2_OPT_B2_C2_A": ["11:30 PM"], "HINT_C2_BAG": ["5 ounces"], "C2_OPT_B1_C1_B": ["B-14"],
	# Your own desk
	"MORNING_CALL_1": ["Novak"], "MORNING_CALL_2": ["Victor Lindholm", "dead", "304"], "MORNING_CALL_3": ["23 minutes", "No doctor came", "accident"], "MORNING_CALL_4": ["took Victor", "nothing else", "check"],
	"MORNING_CASE_2": ["Sterling"], "MORNING_NOTE_1": ["under our door"], "VICTORS_NOTE": ["missing", "call you tonight", "Victor"], "MORNING_CASE_1": ["Victor"], "MORNING_DOUBT_1": ["phone list", "8:56"],
	"REPORT_2": ["Victor Lindholm", "City Hall", "304", "0649 to 0712", "Blood test: in 6 weeks"], "BADGE_OFFICE": ["Department of Investigation", "City Hall"], "PERSON_HALE_JOB": ["Investigator", "Department of Investigation"],
	"PERSON_HALE_TEXT": ["police cases", "city money", "every city office", "must answer you", "Review Board, not the police"], "MORNING_JOB": ["The baker asks"], "C1_BAY_MARSH_00": ["must answer you"],
	"DESK_THOUGHT": ["can open a door", "can't bring back the dead"], "MORNING_THOUGHT_VICTOR": ["makes things go missing"], "PERSON_NOVAK_JOB": ["City Hall"], "PERSON_MARSH_TEXT": ["City Hall"],
	"PERSON_MARSH_JOB": ["Deputy Director of the police"], "PERSON_REYES_TEXT": ["7:30"], "LIST_LINE": ["M. Hale, 2211"], "LAMP_THOUGHT": ["police", "fell on this", "clean"], "CALENDAR": ["MARCH", " 2 4 5 "], "BADGE_NUMBER": ["2217"],
}

const TIMES: Dictionary = {
	"7:30 PM": "Reyes leaves", "7:40 PM": "Victor enters 304", "8:18 PM": "Sterling leaves", "8:24 PM": "Sterling's water in the club", "8:34 PM": "Reyes copies", "8:35 PM": "the rain starts",
	"8:45 PM": "Novak may go to the light after this", "8:46 PM": "Reyes is done", "8:48 PM": "the hall is dark", "8:52 PM": "Novak is in the basement", "8:54 PM": "Victor types his last line",
	"8:56 PM": "Victor's call, and his death", "9:01 PM": "his computer goes off", "9:02 PM": "Reyes hears heels", "9:04 PM": "Novak comes back up", "9:08 PM": "the light is on",
	"9:14 PM": "Sterling's coffee", "10:20 PM": "Sterling signs the bill",
	"7:04 AM": "you come in", "7:12 AM": "the police leave, and Novak calls",
	"10:14 PM": "your real report goes out", "10:30 PM": "somebody copies it, on both nights", "5:30 AM": "304 is cleaned", "6:38 AM": "somebody takes key K-14", "6:45 AM": "the bag goes to B-14",
	"8:05 AM": "Sterling's letter", "11:00 AM": "Case 2 starts", "11:20 AM": "the plan", "10:00 PM": "the false report goes out", "11:15 PM": "Sterling has it", "11:30 PM": "the guards change", "11:36 PM": "B-14 is opened",
	"8:10 AM": "the last talk", "9:00 AM": "the end of Case 2",
	"8:40 PM": "wrong answer", "9:15 PM": "wrong answer", "3:00 AM": "wrong answer", "9:00 PM": "a lie in your report, and Mr. Varga's bout with the other mask",
}

## Old facts. "Director" alone would tell a secret, and so would the room and the day of the first page.
const GONE: Array[String] = ["Bureau", "Annex", "Compliance", "02:41", "police station", "The police opened my safe", "Officers did look", "12 pills", "No name given", "Compare with", "chief", "Audit", "AUDIT", "audit", "Inspector", "From Friday", "Marsh", "MARSH"]
const SECRET: Array[String] = ["303", "3/03", "March", "2211", "Director"]
const MAY_TELL: Array[String] = ["OPENING_DATE", "OPENING_ROOM", "LIST_LINE", "CALENDAR"]

var _errors: Array[String] = []
var _texts: Dictionary = {}                 # key or place -> text, as the player reads it


func _initialize() -> void:
	await process_frame
	_read_everything()
	for check: String in [
		"_check_every_text_has_its_facts", "_check_every_time_is_known", "_check_no_old_fact_comes_back", "_check_the_old_name_is_gone", "_check_nobody_tells_the_secret",
		"_check_both_police_reports_say_the_same", "_check_nobody_names_a_head_of_the_department", "_check_the_letter_leaves_time_for_the_trap", "_check_numbers_fit_together", "_check_times_fit_together", "_check_every_right_pair_can_be_seen", "_check_a_missing_fact_is_found",
	]:
		var before: int = _errors.size()
		call(check)
		print("  %s: %s" % ["OK" if _errors.size() == before else "FAILED", check.trim_prefix("_check_").replace("_", " ")])
	for e: String in _errors:
		printerr("FAIL: %s" % e)
	print("test_texts: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
	quit(0 if _errors.is_empty() else 1)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)


## The text files, the story cards, and every sentence that stands in the code of a screen.
func _read_everything() -> void:
	for file: String in ["case1_en", "case2_en", "opening_en"]:
		var csv := FileAccess.open("res://data/locale/%s.csv" % file, FileAccess.READ)
		csv.get_csv_line()
		while not csv.eof_reached():
			var row: PackedStringArray = csv.get_csv_line()
			if row.size() >= 2:
				_assert(not _texts.has(row[0]), "%s stands twice in the text files" % row[0])
				_texts[row[0]] = row[1].replace("\\n", "\n").replace("[", "").replace("]", "")
	var number: int = 0
	for cards: Array in [StoryBeats.case1_night(), StoryBeats.case2_opening(), StoryBeats.case2_night(PackedStringArray()), StoryBeats.case2_ending()]:
		for card: Dictionary in cards:
			number += 1
			_texts["card %d" % number] = "%s\n%s\n%s" % [card["stamp"], card["headline"], card["body"]]
	for case_number: int in [1, 2]:
		for person: Dictionary in StoryBeats.people(case_number):
			_texts["case %d, %s" % [case_number, person["name"]]] = "%s\n%s\n%s" % [person["job"], person["unknown"], person["known"]]
	var quoted := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for path: String in ["res://scenes/main.gd", "res://data/case1_database.gd", "res://data/case2_database.gd", "res://autoload/case_state.gd"] + _scripts("res://scenes/ui"):
		var line_number: int = 0
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			line_number += 1
			if line.strip_edges().begins_with("#"):
				continue
			for hit: RegExMatch in quoted.search_all(line.get_slice("\t## ", 0)):
				if hit.get_string(1).contains(" ") and not hit.get_string(1).begins_with("Present: "):
					_texts["%s:%d %s" % [path.get_file(), line_number, hit.get_string(1).left(12)]] = hit.get_string(1).c_unescape()


func _scripts(folder: String) -> Array:
	return Array(DirAccess.get_files_at(folder)).filter(func(f: String) -> bool: return f.ends_with(".gd")).map(func(f: String) -> String: return folder + "/" + f)


func _missing(texts: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in NEEDED:
		if not texts.has(key):
			out.append("%s is gone" % key)
			continue
		for fact: String in NEEDED[key]:
			if not String(texts[key]).replace("\n", " ").contains(fact):
				out.append("%s does not say '%s' any more: '%s'" % [key, fact, texts[key]])
	return out


func _check_every_text_has_its_facts() -> void:
	for m: String in _missing(_texts):
		_assert(false, m)


func _check_every_time_is_known() -> void:
	var clock := RegEx.create_from_string("\\b(\\d{1,2}):(\\d{2})\\b( [AP]M)?|\\b(\\d{1,2})( [AP]M)\\b")
	var seen: Dictionary = {}
	for key: String in _texts:
		for hit: RegExMatch in clock.search_all(_texts[key]):
			var hour: String = hit.get_string(1) + hit.get_string(4)
			_assert(not hour.begins_with("0") and int(hour) >= 1 and int(hour) <= 12, "%s says %s. That is not how a clock of 12 hours says it: '%s'" % [key, hit.get_string(), _texts[key]])
			var time: String = "%s:%s" % [hour, hit.get_string(2) if hit.get_string(4) == "" else "00"]
			var half: String = hit.get_string(3) + hit.get_string(5)
			var meant: Array = TIMES.keys().filter(func(t: String) -> bool: return t == time + half or (half == "" and t.get_slice(" ", 0) == time))
			if half == "" and meant.size() == 2 and key == "CLUE_D06_CLUB":
				meant = ["9:00 PM"] # the club book has no page for the morning
			_assert(meant.size() == 1, "%s says %s. %s: '%s'" % [key, hit.get_string(), "Nobody knows what happens then" if meant.is_empty() else "Morning or evening", _texts[key]])
			for t: String in meant:
				seen[t] = true
	for time: String in TIMES:
		_assert(seen.has(time), "%s (%s) is not in any text any more" % [time, TIMES[time]])


func _check_no_old_fact_comes_back() -> void:
	for key: String in _texts:
		for old: String in GONE:
			_assert(not String(_texts[key]).contains(old), "%s says '%s' again: '%s'" % [key, old, _texts[key]])


## The killer was called Marsh until 27 December. A real fencer has that name, so Keiki chose Corinne Sterling.
## Ids, node names and file names may keep the old one ("C1_BAY_MARSH_00", "MarshRig", "face_marsh"). A word of its own may not, not even in a comment.
func _check_the_old_name_is_gone() -> void:
	var old_name := RegEx.create_from_string("\\b(Marsh|MARSH)\\b")
	var read: int = 0
	for folder: String in ["res://data", "res://autoload", "res://scenes"]:
		for path: String in _files_in(folder):
			if path.get_extension() in ["gd", "tscn", "tres", "csv"]:
				read += 1
				for hit: RegExMatch in old_name.search_all(FileAccess.get_file_as_string(path)):
					_assert(false, "%s still says %s: '%s'" % [path, hit.get_string(), FileAccess.get_file_as_string(path).substr(maxi(hit.get_start() - 30, 0), 70).replace("\n", " ")])
	_assert(read > 50, "Only %d files were read" % read)
	_assert(_all_text().contains("Corinne Sterling") and String(_texts["REPORT_SIGNED"]) == "Sterling", "The new name is missing")


func _files_in(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f: String in DirAccess.get_files_at(folder):
		out.append(folder + "/" + f)
	for d: String in DirAccess.get_directories_at(folder):
		out.append_array(_files_in(folder + "/" + d))
	return out


func _check_nobody_tells_the_secret() -> void:
	for key: String in _texts:
		if key in MAY_TELL:
			continue
		var text: String = String(_texts[key]).replace("Deputy Director", "")
		for secret: String in SECRET:
			_assert(not text.contains(secret), "%s says '%s': '%s'" % [key, secret, _texts[key]])


## Leah lays the same report on your desk that lies in your clues.
func _check_both_police_reports_say_the_same() -> void:
	var on_the_desk: String = String(_texts["REPORT_2"]).replace("\n", " ")
	var quote: String = String(_texts["CLUE_D01_SUMMARY"]).get_slice("'", 1)
	_assert(quote.length() > 20, "The clue does not quote the police report")
	for sentence: String in quote.split(".", false):
		_assert(on_the_desk.contains(sentence.strip_edges() + "."), "The report on your desk does not say '%s'" % sentence.strip_edges())
	_assert(not quote.contains("Voucher"), "The police report knows the voucher")


## The department has no head, and nobody asks why. That is the big secret.
func _check_nobody_names_a_head_of_the_department() -> void:
	var named: int = 0
	for key: String in _texts:
		var text: String = String(_texts[key]).replace("\n", " ").to_lower()
		named += 1 if text.contains("department") else 0
		if text.contains("department") or text.contains("your boss") or text.contains("review board"):
			for word: String in ["head of", "leads", "empty chair", "used to", "no boss", "who runs", "your old", "former"]:
				_assert(not text.contains(word), "%s says '%s': '%s'" % [key, word, _texts[key]])
		if text.contains("boss"):
			_assert(text.contains("your boss is the city's review board"), "%s names another boss: '%s'" % [key, _texts[key]])
	_assert(named == 2, "The department stands in %d texts: your badge and your own card are enough" % named)


## The letter gives Hale time until Friday noon, so every scene of Case 2 on Friday must be earlier.
func _check_the_letter_leaves_time_for_the_trap() -> void:
	var beats: Array = StoryBeats.case1_night()
	var letter: String = beats[-1]["body"]
	_assert(letter.contains("letter from the Review Board") and letter.contains("until Friday noon") and letter.contains("your case is closed"), "The letter says: %s" % letter)
	var fridays: int = 0
	for hit: RegExMatch in RegEx.create_from_string("FRIDAY (\\d{1,2}:\\d\\d [AP]M)").search_all(_all_text()):
		fridays += 1
		_assert(_minutes(hit.get_string(1)) < _minutes("12:00 PM"), "%s is after the time in the letter" % hit.get_string())
	_assert(fridays >= 2, "Only %d scenes on Friday" % fridays)


func _check_numbers_fit_together() -> void:
	var there := RegEx.create_from_string("(\\d\\d)(\\d\\d) to (\\d\\d)(\\d\\d)").search(_texts["REPORT_2"]) # police time: 24 hours, without the two dots
	_assert(there != null and int(there.get_string(3)) * 60 + int(there.get_string(4)) - int(there.get_string(1)) * 60 - int(there.get_string(2)) == 23 and String(_texts["MORNING_CALL_3"]).contains("23 minutes"), "The police did not stay 23 minutes")
	var said: int = 0
	for key: String in _texts:
		said += 1 if String(_texts[key]).contains("23 minutes") else 0
	_assert(said == 1, "'23 minutes' stands in %d texts" % said)
	_assert(_all_text().contains("42 copied pages") and String(_texts["C1_AMBUSH_SLIP_01"]).contains("forty-two"), "Sterling and your report do not know the same number of pages")
	for word: String in ["Voucher 409", "B-14", "K-14", "MK-3"]:
		_assert(_all_text().count(word) >= 2, "'%s' stands in one text only" % word)
	for hit: RegExMatch in RegEx.create_from_string("[Vv]oucher (\\d+)").search_all(_all_text()):
		_assert(hit.get_string(1) == "409", "Another voucher is named: %s" % hit.get_string(1))


func _check_times_fit_together() -> void:
	var copied: int = _all_text().count("10:30 PM")
	_assert(copied >= 3, "The copying at 10:30 PM stands in %d texts: both nights and the helper's routine" % copied)
	for order: Array in [["8:18 PM", "8:24 PM"], ["8:34 PM", "8:35 PM"], ["8:48 PM", "8:56 PM"], ["8:56 PM", "9:01 PM"], ["9:02 PM", "9:14 PM"], ["10:14 PM", "10:30 PM"], ["10:00 PM", "10:30 PM"], ["10:30 PM", "11:15 PM"], ["11:15 PM", "11:30 PM"], ["11:30 PM", "11:36 PM"], ["6:38 AM", "6:45 AM"]]:
		_assert(_minutes(order[0]) < _minutes(order[1]), "%s is not before %s" % order)
	_assert(_minutes("11:36 PM") - _minutes("11:30 PM") < 15, "Sterling is not there while the guards change")


## The clues of every right answer in a talk must share something that a player can read.
func _check_every_right_pair_can_be_seen() -> void:
	var reyes: Array = Case1Database.build_reyes_graph()[&"r_present_1"]["valid_pairs"]
	for pair: Array in reyes:
		var both: String = _clue_text(pair[0]) + _clue_text(pair[1])
		_assert(both.count("Reyes") >= 2, "Not both clues against Reyes name him: %s" % [pair])


## Without this, nobody knows whether the check above can fail at all.
func _check_a_missing_fact_is_found() -> void:
	var worse: Dictionary = _texts.duplicate()
	worse["CLUE_D04_SUMMARY"] = "42 pages copied, 8:34-8:46."
	_assert(_missing(worse).size() == _missing(_texts).size() + 1, "A lost name is not found")


func _clue_text(id: StringName) -> String:
	return String(_texts[String(Case1Database.get_clue_by_id(id).summary_key)])


func _all_text() -> String:
	return "\n".join(_texts.values())


## "8:56 PM" -> minutes after midnight
func _minutes(time: String) -> int:
	return (int(time.get_slice(":", 0)) % 12 + (12 if time.ends_with("PM") else 0)) * 60 + int(time.get_slice(":", 1))
