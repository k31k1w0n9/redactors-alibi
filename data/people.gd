class_name People
extends RefCounted

## The people of the story, and who is tied to whom. PeopleBoard shows the ones the player has met.
## A person who is not in the list that the board gets leaves nothing behind: no frame, no string, no "?".
##
## Nobody on this board stands above Sterling, and no text here asks who does. Keep it that way.
## Hale's own department has no head, and nobody asks why. No text may name one.
## People never say "he" or "she" about the player.

const HALE: StringName = &"hale"
## In the order the player meets them. "at" is the middle of the photo on the board (1920 x 1080), "turn" in degrees.
const ALL: Dictionary = {
	&"hale": {"photo": &"face_hale", "at": Vector2(770.0, 806.0), "turn": -0.8},
	&"novak": {"photo": &"face_novak", "at": Vector2(262.0, 322.0), "turn": -2.0},
	&"victor": {"photo": &"face_victor", "at": Vector2(770.0, 296.0), "turn": 1.0},
	&"leah": {"photo": &"face_leah", "at": Vector2(262.0, 800.0), "turn": 1.8},
	&"marsh": {"photo": &"face_marsh", "at": Vector2(1262.0, 306.0), "turn": 1.6},
	&"reyes": {"photo": &"face_reyes", "at": Vector2(1262.0, 798.0), "turn": -1.7},
	&"varga": {"photo": &"face_varga", "at": Vector2(1016.0, 838.0), "turn": 1.2},
}
## Red strings between two people, with a few words on a small paper. The number says where the paper hangs, if not in the middle.
const TIES: Array = [
	[&"novak", &"victor", "TIE_NOVAK_VICTOR"], [&"victor", &"hale", "TIE_VICTOR_HALE"], [&"leah", &"hale", "TIE_LEAH_HALE"],
	[&"marsh", &"victor", "TIE_MARSH_VICTOR"], [&"reyes", &"victor", "TIE_REYES_VICTOR", 0.62],
	[&"varga", &"marsh", "TIE_VARGA_MARSH", 0.44],
]
## Everybody you meet at your own desk. Reyes comes when you question him, Mr. Varga in the fencing club.
const AT_YOUR_DESK: Array[StringName] = [&"hale", &"novak", &"victor", &"leah", &"marsh"]


static func has(id: StringName) -> bool:
	return ALL.has(id)


## "name", "job" or "text": what stands on the paper beside the board.
static func words(id: StringName, part: String) -> String:
	return String(TranslationServer.translate("PERSON_%s_%s" % [String(id).to_upper(), part.to_upper()])).replace("\\n", "\n")


## The name under the photo. Your own photo only says "You".
static func short_name(id: StringName) -> String:
	return String(TranslationServer.translate("PERSON_YOU")) if id == HALE else words(id, "name")


static func tie_words(tie: Array) -> String:
	return String(TranslationServer.translate(tie[2])).replace("\\n", "\n")


## The strings between these people.
static func ties_between(ids: Array[StringName]) -> Array:
	return TIES.filter(func(tie: Array) -> bool: return ids.has(tie[0]) and ids.has(tie[1]))


## Every line on the board, for the checks.
static func all_words() -> PackedStringArray:
	var out := PackedStringArray()
	for id: StringName in ALL:
		out.append_array([words(id, "name"), words(id, "job"), words(id, "text")])
	for tie: Array in TIES:
		out.append(tie_words(tie))
	return out
