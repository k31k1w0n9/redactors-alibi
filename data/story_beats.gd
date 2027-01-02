class_name StoryBeats
extends RefCounted

## The story between the playable parts, told in a few short cards. The start of Case 1 is a scene: MorningDesk.
## Keep it plain: one thought per card, 20 words at most.


static func case1_night() -> Array[Dictionary]:
	return [
		_card("WEDNESDAY 10:14 PM", "You send your report", "It has everything: the white dust, the 42 copied pages. Only the Review Board may read it.", &"play_batch_lock"),
		_card("WEDNESDAY 10:30 PM", "The office is empty. Almost.", "In the mail room, a copy machine blinks twice. Behind the glass, someone walks away.", &"play_scanner_blink"),
		_card("THURSDAY 8:05 AM", "Sterling wants to see you", "She has a letter from the Review Board. You have until Friday noon. Then your case is closed.", &"play_glass_slide"),
	]


## Between Reyes and Sterling: the way to the Civic Club.
static func to_the_club() -> Array[Dictionary]:
	return [_card(TranslationServer.translate("CLUB_CARD_TIME"), TranslationServer.translate("CLUB_CARD_PLACE"), TranslationServer.translate("CLUB_CARD_WAY"), &"play_paper_rustle")]


static func case2_opening() -> Array[Dictionary]:
	return [
		_card("CASE 2: THURSDAY 11:00 AM", "Why did Victor die?", "Victor found Voucher 409. It proves that Sterling stole city money. Now it is hidden in basement locker B-14.", &"play_paper_rustle"),
		_card("THURSDAY 11:20 AM", "Sterling reads your reports", "Someone on the Review Board copies them for her at night. You can use that.", &"play_scanner_blink"),
		_card("YOUR PLAN", "Send her a lie", "Write a false report. If Sterling believes it, she will open the locker tonight.", &"play_glass_slide"),
	]


## changed_lines: the lines the player hid or changed, as they stand in the report.
static func case2_night(changed_lines: PackedStringArray) -> Array[Dictionary]:
	var quoted: PackedStringArray = PackedStringArray()
	for line: String in changed_lines:
		quoted.append("\"%s\"" % line)
	return [
		_card("THURSDAY 10:00 PM", "You send the false report", "It says:\n" + "\n".join(quoted), &"play_batch_lock"),
		_card("THURSDAY 10:30 PM", "The copy machine blinks twice", "By 11:15 your report is on Sterling's desk.", &"play_scanner_blink"),
		_card("THURSDAY 11:36 PM", "Someone opens locker B-14", "A glove touches the lock, and the powder on it.", &"play_glass_slide"),
	]


static func case2_ending() -> Array[Dictionary]:
	return [
		_card("FRIDAY 9:00 AM", "Victor was right", "Sterling is caught, and you have Voucher 409. Now everyone will know: Victor's death was no accident.", &"play_batch_lock"),
		_card("ONE QUESTION IS LEFT", "Who is behind the glass?", "Someone reads your board. They know things you never told anyone.\n\nTo be continued in Case 3.", &"play_glass_crack"),
	]


## The people on the first pages of the case book. "known" is printed once the question in "batch" is answered.
static func people(case_number: int) -> Array[Dictionary]:
	if case_number == 2:
		return [
			_person("Corinne Sterling", "Deputy Director of the police", &"face_marsh", &"C2_BATCH_2", "How do I catch her?", "She will open locker B-14."),
			_person("Victor Lindholm", "Kept the city's papers", &"face_victor", &"", "", "Killed by Sterling."),
			_person("Tomas Reyes", "Records clerk", &"face_reyes", &"", "", "Quit. But he left you a note."),
			_person("Someone", "On the Review Board", &"face_someone", &"", "", "Copies your reports for Sterling. Who?"),
		]
	return [
		_person("Victor Lindholm", "Kept the city's papers", &"face_victor", &"BATCH_1", "Dead. But how?", "Killed at 8:56, during the call."),
		_person("Bram Novak", "Looks after City Hall", &"face_novak", &"BATCH_2", "Where was he?", "Was in the basement."),
		_person("Tomas Reyes", "Records clerk", &"face_reyes", &"BATCH_2", "What did he do here?", "Came back to copy papers."),
		_person("Corinne Sterling", "Deputy Director of the police", &"face_marsh", &"BATCH_3", "Why close the case so fast?", "The killer."),
	]


static func _person(full_name: String, job: String, face: StringName, batch: StringName, unknown: String, known: String) -> Dictionary:
	return {"id": StringName(String(face).trim_prefix("face_")), "name": full_name, "job": job, "face": face, "batch": batch, "unknown": unknown, "known": known}


static func _card(stamp: String, headline: String, body: String, sfx: StringName) -> Dictionary:
	return {"stamp": stamp, "headline": headline, "body": body, "sfx": sfx}
