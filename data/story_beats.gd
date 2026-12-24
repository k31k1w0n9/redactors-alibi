class_name StoryBeats
extends RefCounted

## The story between the playable parts, told in a few short cards.
## Keep it plain: one thought per card, 20 words at most.


static func case1_opening() -> Array[Dictionary]:
	return [
		_card("CASE 1: WEDNESDAY 07:12", "Victor Lindholm is dead", "Victor kept the city's papers. This morning the caretaker unlocked Office 304 and found the body at the desk.", &"play_paper_rustle"),
		_card("WEDNESDAY 07:35", "The police say it was an accident", "Too many sleeping pills. Deputy Director Marsh closed the case in 23 minutes.", &"play_batch_lock"),
		_card("LAST NIGHT, 20:56", "Victor called you", "You are Hale. You check the people who work here. Victor's last call went to you. Nobody picked up.", &"play_scanner_blink"),
		_card("YOUR JOB", "Find out what really happened", "Look around. Question people. Write down the truth.", &"play_paper_rustle"),
	]


static func case1_night() -> Array[Dictionary]:
	return [
		_card("WEDNESDAY 22:14", "You send your report", "It has everything: the white dust, the 42 copied pages. Only the Review Board may read it.", &"play_batch_lock"),
		_card("THURSDAY 02:41", "The office is empty. Almost.", "In the mail room, a copy machine blinks twice. Behind the glass, someone walks away.", &"play_scanner_blink"),
		_card("THURSDAY 08:05", "Marsh wants to see you", "She has a letter in her hand. It takes you off the case.", &"play_glass_slide"),
	]


static func case2_opening() -> Array[Dictionary]:
	return [
		_card("CASE 2: THURSDAY 11:00", "Why did Victor die?", "Victor found Voucher 409. It proves that Marsh stole city money. Now it is hidden in basement locker B-14.", &"play_paper_rustle"),
		_card("THURSDAY 11:20", "Marsh reads your reports", "Someone on the Review Board copies them for her at night. You can use that.", &"play_scanner_blink"),
		_card("YOUR PLAN", "Send her a lie", "Write a false report. If Marsh believes it, she will open the locker tonight.", &"play_glass_slide"),
	]


## changed_lines: the lines the player hid or changed, as they stand in the report.
static func case2_night(changed_lines: PackedStringArray) -> Array[Dictionary]:
	var quoted: PackedStringArray = PackedStringArray()
	for line: String in changed_lines:
		quoted.append("\"%s\"" % line)
	return [
		_card("THURSDAY 22:00", "You send the false report", "It says:\n" + "\n".join(quoted), &"play_batch_lock"),
		_card("THURSDAY 22:30", "The copy machine blinks twice", "By 23:15 your report is on Marsh's desk.", &"play_scanner_blink"),
		_card("THURSDAY 23:36", "Someone opens locker B-14", "A glove touches the lock, and the powder on it.", &"play_glass_slide"),
	]


static func case2_ending() -> Array[Dictionary]:
	return [
		_card("FRIDAY 09:00", "Victor was right", "Marsh is caught, and you have Voucher 409. Now everyone will know: Victor's death was no accident.", &"play_batch_lock"),
		_card("ONE QUESTION IS LEFT", "Who is behind the glass?", "Someone reads your board. They know things you never told anyone.\n\nTo be continued in Case 3.", &"play_glass_crack"),
	]


static func _card(stamp: String, headline: String, body: String, sfx: StringName) -> Dictionary:
	return {"stamp": stamp, "headline": headline, "body": body, "sfx": sfx}
