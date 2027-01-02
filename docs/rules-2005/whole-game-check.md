# The Redactor's Alibi: the whole game checked against real life

America, October 2005. Made on 28 December 2026. Only a list: nothing in the game was changed. Spoilers inside.

**Which game I looked at:** the newest saved rooms (d7f4987) with all texts, all clue photos, all rooms and STORY.md, and the texts of the club version (a0aff7b). I looked at pictures and code. I did not play the game on a computer.

**Not in this list:** the fencing club with all its gear, and people's faces, hair, glasses and clothes. Two other jobs do these. What I saw by chance stands in part 7. Cases 3 to 5 are only in STORY.md, not in the game, so they are not checked here.

**The four marks:** RIGHT, WRONG, NO PROOF FOUND, ON PURPOSE.
**Size of a fix:** small = one line or one picture. Middle = one model that stands in many places, or a few pictures. Big = many lines, pictures and tests.
**Sources:** the numbers like [12] stand in part 9 with name and address. I opened every page there. Where only one page or only my own thinking stands behind a point, I say so.

**Result: 92 things in this list.** 25 wrong (1 of them is already fixed in the club version), 8 without proof, 46 right, 13 on purpose.

## Contents
1. The five that matter most
2. WRONG: 25 points, the most noticeable first
3. Needs Keiki's choice
4. NO PROOF FOUND
5. RIGHT
6. ON PURPOSE
7. For the club and for the faces
8. Good finds that nobody needs yet
9. Sources
10. If Keiki says yes: in which order

---

## 1. The five that matter most

1. **The clock.** Every time is a 24-hour time, like 20:56. Americans say 8:56.
2. **The death.** In America no police boss can close a death alone. A doctor for the dead decides, and the blood test takes 6 to 8 weeks.
3. **The doors.** The long handle with the old keyhole looks European. An old American office has a round knob and a small round lock.
4. **The bakery window.** It opens like a door. An American window slides up. It is the first puzzle, so everybody looks at it.
5. **The hall.** No stairs, no elevator, no red EXIT sign, no fire extinguisher. Nobody could leave this floor.

---

## 2. WRONG

### 1. All times are 24-hour times. BIG
- **Where:** every spoken time, every paper, the red clock (07:04, 07:12, 07:35, 23:41), the club bill, the cards between the cases ("WEDNESDAY 22:14"). About 50 lines: `opening_en.csv` 20, 39, 52, 90; `case1_en.csv` 23 lines; `case2_en.csv` 13 lines; `story_beats.gd` 10 to 38; `main.gd` 473, 475; `interrogation_hud.gd` 250. Photos D-02, D-03, D-05, D-06.
- **Real life:** Americans use the 12-hour clock almost everywhere, in speech, on tickets and on timetables [1] [2]. Only police, army, hospitals and science use 24 hours, and often without the two dots: "2056" [1] [3]. An old police book even wants A.M. and P.M. in reports [113]. American clock radios show 12 hours with AM and PM [4].
- **Fix:** "I left at 7:30." "At 9:02 I heard sharp heels." "Killed at 8:56." On a list write "Tuesday evening" once at the top, then only 7:30, 7:40, 8:18. So Case 1 does not get longer (its limit is 680 words and it is full). Red clock: 7:04 with a small light "AM", and 11:41 with a small light "PM" on the title page. The police report may keep police time: "0649 to 0712".
- **What else it touches:** no clue and no answer changes, only how the time is written. 23:41 on the title page is a clue in STORY.md (19 minutes before midnight): 11:41 PM works the same. 7 test files check the times. Hints with 19:30 and 50 minutes stay right.

### 2. A death is closed in 23 minutes, and nobody asks a doctor. MIDDLE (words)
- **Where:** `opening_en.csv` 32, 35, 36, 52, 87; Office 304 on the first morning.
- **Real life:** a sudden or strange death always goes to the medical examiner, a doctor for the dead [5] [6]. This doctor decides accident or murder, not the police [7] [8]. Blood tests for pills take 6 to 8 weeks. Until then the paper says "pending" (= still open) [7]. Police rules treat such a death as a possible murder first [9], photograph everything and leave the body alone [10] [11], and close the room for the medical examiner [12]. They also take the pills with them [11] [12].
- **In the game:** the case is closed at once, nobody says where Victor's body is, and the pills, the mug and the blood still stand in an open room. This is good for the story (Sterling hides something), but the player should learn that it is strange.
- **Fix, three short lines:**
  1. Novak on the phone: "They took him away. They took nothing else."
  2. Last line of the police report: "Blood test: in 6 weeks."
  3. A bit of torn yellow police tape on the door frame of 304.
- **What else it touches:** makes the first question ("Is this report true?") fairer, because the report itself shows that nobody can know yet. No answer changes. These lines stand in `opening_en.csv`, so the word limit of Case 1 (680) is not touched. Test `test_morning_desk.gd` reads the phone call.

### 3. Door handles and door locks. MIDDLE
- **Where:** `prop_door_304`, `prop_door_hall`, `prop_door_303`: a long plate with a lever and an old keyhole under it. The photos of Novak, Reyes and Victor show a round knob on the same kind of door, so the game does not even fit with itself.
- **Real life:** the American rule book for door parts of 1942 speaks only of round knobs, with long plates allowed. It never names levers [13]. Old office buildings kept knobs and plates with ribbed glass above [14]. Levers were less common until the law for disabled people in the early 1990s [15] [16]. The old big keyhole did exist, but the American standard for master keys (like MK-1 to MK-5) speaks of small round cylinder locks [54].
- **A real city hall as proof (added 28 December):** the US Department of Justice agreement with the city of Newark, New Jersey, Attachment K, says about City Hall, 920 Broad Street: "The doors throughout the building have knob hardware." And about the city's health office, 110 William Street: "Knob hardware is used throughout the facility." So old American city buildings still had knobs in all offices, years after the law of the early 1990s. The page shows no year of signing (the web page was made on 17 May 2013). https://archive.ada.gov/newarkattk.htm
- **Fix:** round knob, long plate, and a small round lock above the knob. Oil and scratch sit around this lock.
- **A better clue at the same time:** a normal American office lock has a button inside. You press it, close the door, and it is locked without any key. Then the clue "only MK-3" would be weak. A "classroom lock" has no button. Only a key from outside locks it, and from inside you can always walk out [17] [18]. So let the clue say: "It only locks from outside, with a key. Fresh scratch, yellow oil." Then "locked from inside by Victor" is clearly false.
- **What else it touches:** clue P-06 (text with 2 more words, and photo), photos `scene_door`, `scene_glass`, T-01, the handle that moves in the first minute, Hale's and Sterling's rooms. Right pairs and hints stay.

### 4. The bakery window opens like a door. SMALL
- **Where:** photo `report_window.png`, the first puzzle (True or False).
- **Real life:** the American window has two frames that slide up and down [19] [20]. Windows that swing into the room are European [19] [21].
- **Fix:** new photo: the lower half is pushed up, the curtain blows out, flour on the window sill.
- **What else it touches:** nothing. The answer stays "False", and a window that is pushed up is even easier to see.

### 5. Nobody could leave the 3rd floor. MIDDLE
- **Where:** the hall of 304. Closed wall in the north, Novak's closet in the south.
- **Real life:** a work floor needs two ways out [22], a door that opens from inside without a key [22], and red EXIT signs with light [23] [24]. Halls also need battery lamps for a dark hall [25] [26], and a fire extinguisher within 75 feet [27]. (These work rules are written for companies. City workers get them by state law or fire law [28].)
- **Added when I drew the plan (28 December):** an elevator never counts as a way out: "Elevators, escalators and moving walks shall not be used as a component of a required means of egress" (Washington State building code 1003.7, https://lawfilesext.leg.wa.gov/Law/WACArchive/2024/htm/WAC%20%2051%20-%2050%20%20CHAPTER/WAC%20%2051%20-%2050%20-1003.htm). And [22] wants the two ways "as far away as practical from each other". So the hall needs TWO stairs, the second one near the closet. Elevator: call button 42 inches high (ADA Standards 1991, 4.10.3, https://www.corada.com/documents/1991ADAStandards/4-10). Extinguisher: handle 3 1/2 to 5 feet high, often near exit doors (https://www.osha.gov/etools/evacuation-plans-procedures/emergency-standards/portable-extinguishers/placement).
- **Fix:** at the north end a door with a red EXIT sign ("STAIRS"), beside it a closed elevator door. One fire extinguisher at the wall near the closet. That is all, so the hall stays calm.
- **A hole this opens:** when Novak turns off the hall light, a battery lamp would switch on by itself [25]. So put the old battery lamp on Novak's shelf with a tag: "Waiting for a battery." This also makes Sterling's plan smarter. The EXIT sign is red and weak, so Hale and the camera still see only shapes.
- **What else it touches:** the plan of the hall, the map P-08, the camera picture, one test for the hall.
- **BUILT on 28 December (version B).** Rules opened for it: elevator fire sign, right above the call button, at least 2.5 x 10 inches, letters half an inch, needed since 1 October 1985 (https://www.nyc.gov/assets/buildings/rules/1_RCNY_27-01.pdf). Stair doors close alone and are never locked (New York 27-371, https://codelibrary.amlegal.com/codes/newyorkcity/latest/NYCadmin/0-0-0-49546). Glass in a stair door at most 100 square inches, with wire (safti.com, size limits for vision panels). Fire alarm box within 5 feet of each exit, handle 3 1/2 to 4 1/2 feet high (ecmag.com, about the NFPA 72 text of 2007). Elevator: number of the floor on both sides of the frame, buttons 3/4 inch, lamp over the door (access-board.gov, ADA guide chapter 4). A door that could be taken for a way out needs its name on it (29 CFR 1910.37). Photos seen: elevator hall of a county courthouse, 1932 (images.chicagohistory.org/asset/120139), an office hall with a small red EXIT sign (exhibits.lib.ttu.edu, item 40815).
- **Weak proof:** the fire alarm height is from a text of 2007, not of 2005. The New York rules are only one city's rules, and our city has no name.

### 6. The pill bottle looks like an old jar. SMALL
- **Where:** clue P-01: brown jar, white screw cap, a label with only "30".
- **Real life:** pills from an American drugstore come in an orange see-through plastic tube [29]. Since April 1974 the cap must be hard to open for children [29] [30]. The label must show the drugstore, a number, the date, the doctor, and usually the name and how to take it [31] [32].
- **Fix:** orange tube, white cap, white label: "V. LINDHOLM", "Take 1 at night", "Qty 30", a made-up drugstore.
- **What else it touches:** photos P-01, P-02, P-03, `photo_2` on the report. The clue stays: 30 on the label, 18 inside, oil on the cap. The oil shows better on white.

### 7. British words. SMALL
- **caretaker** (`opening_en.csv` 30, 77): British. In America: janitor or custodian [33] [34]. The city of Los Angeles used the title "Custodian" in March 2005 [35]. Fix: "It's Novak, the janitor." (easier word), or "custodian" (official word). Use one of them everywhere.
- **grey** (`case1_en.csv` 12): American "gray" [36].
- **pay papers** (`case1_en.csv` 104): Americans say "payroll" [37] [38]. Fix: "I copied payroll papers." Also in STORY.md: "42 payroll pages".
- **City Papers** on the hall map P-08: fits better as "City Records", because Reyes is a records clerk. My own opinion, no rule.
- **What else it touches:** texts, the map picture, STORY.md, 1 or 2 tests. "Bill" for the club can stay.

### 8. The key in the wax is a key from an old castle. SMALL
- **Where:** photo C2-04.
- **Real life:** steel lockers have small round locks with a flat key [39]. Copying a key from wax works only with simple keys, so a small flat locker key fits [40].
- **Fix:** new photo: a small flat key with teeth, and its shape in the wax.
- **What else it touches:** nothing.

### 9. The work order shows a round bulb. SMALL
- **Where:** photo D-05. But the hall has flat ceiling lights with long tubes, and in the closet lies the burst part of such a tube light (P-07).
- **Real life:** in American work buildings, about 77 of 100 lamps were tubes [41]. The part that burst belongs only to tube lights [42].
- **Fix:** a long white tube beside the paper in the photo.
- **What else it touches:** nothing. It helps the player to connect "The part is in the basement" with the closet.

### 10. Room 303 has no phone and no computer. SMALL to MIDDLE, Keiki's choice (part 3)
- **Where:** `first_minute_3d.gd`. A room of the head of a city department, March 2005, with a dip pen and an ink pot, no phone, no computer. The light switch is outside in the hall. The number sign is on the hinge side.
- **Real life:** in October 2003, 80 of 100 managers and 69 of 100 government workers used a computer at work [43]. Dip pens went away with the ballpoint pen after 1938 [44]. A light switch sits beside the door on the handle side, inside the room, so you see the light that you turn on [45] [46]. The number sign goes on the handle side, 60 inches high [47].
- **Fix:** a phone and a small dark computer screen on the side of the desk. Switch inside. Sign on the handle side. The pen set can stay as a present or an old family thing.
- **What else it touches:** the first minute (you see the room only through the door), Case 5.

### 11. Offices 304 and 305 have no number at the door. SMALL
- **Real life:** since the early 1990s, a sign on the wall at the handle side, 60 inches high, with letters you can feel [47] [48]. Older buildings painted the number on the glass in gold [14], but Keiki wants no text on glass.
- **Fix:** the same small sign as at 303, for 304 and 305. Never a sign for 303. STORY.md already plans one for 301.
- **What else it touches:** good for the secret: a player can now notice that 303 is missing.

### 12. The clue sits on the wrong doors too. SMALL
- **Where:** the yellow oil and the fresh scratch of clue P-06 are also on Hale's own door and on Sterling's door, because `city_hall_set.gd` line 16 uses the model `door_304`.
- **Why wrong:** not history, but logic. A careful player thinks that these doors were locked by the killer too.
- **Fix:** use the clean model `door_hall` there. One line.

### 13. 142 grams. SMALL
- **Where:** clue C2-08 and its photo ("142 g"), hint `HINT_C2_BAG`, STORY.md (about 28 pages).
- **Real life:** America weighs mail and paper in ounces. 142 g = 5.0 ounces [49]. An American page weighs 4.54 g (0.16 ounce) [50], so this is 31 pages, not 28.
- **Fix:** photo "5.0 oz". Text: "5 ounces in B-14, like a voucher." Hint: "What weighs 5 ounces and is missing?" STORY.md: "one voucher and about 30 more pages".
- **What else it touches:** the planned line "27 more pages. Not for this case." becomes "30 more pages".

### 14. The door log knows too much. SMALL to MIDDLE
- **Where:** clue D-02. The photo shows a paper on a clipboard, but it knows when Victor went into 304 and when the hall light went off. A guard can't know that.
- **Real life:** a log per door needs an electric lock and a card reader [51]. City workers in Bend, Oregon got such cards in about 2003 [52]. In Fresno's City Hall, people who came after 6 PM showed a badge and signed the guard's list, going in and going out [53].
- **Fix:** photo: a long computer print with holes at both sides. One small black card reader beside the door of 304 and at the front door. The back door has none: that explains why the log misses Reyes and Sterling.
- **What else it touches:** makes the wrong answer "locked with a staff card" believable. Photo D-02. The light times fit better under "Hall tape".

### 15. "Only MK-3 locks 304 from outside." SMALL
- **Where:** `case1_en.csv` 22.
- **Real life:** every office lock has its own small key, and the MK key (master key) opens many doors [54] [55]. So Victor also had a key.
- **Fix:** "Victor's key was in his pocket. Only MK-3 also locks 304."
- **What else it touches:** clue P-07 gets about 5 more words (22 of 24 allowed). Case 1 is full (680 words), so 5 words must go in other lines. The answer (MK-3) gets stronger.

### 16. The hall map mixes two floors. SMALL
- **Where:** map P-08: Office 304, the back door and the alley are on one plan. But 304 means 3rd floor [56] [57], and an alley is on the ground.
- **Fix:** two small plans on one map: "3rd floor" (304, 305, stairs) and "1st floor" (back door, alley, club).
- **What else it touches:** clue text P-08 stays: "a white stone alley from the back door to the Civic Club".

### 17. No wall sockets, no phone plugs. SMALL
- **Where:** all rooms. Computer, fax, phones and lamps have cables that end nowhere. The light switch plates are 11 x 18 cm.
- **Real life:** American sockets have two flat holes and one round one, two sockets on one plate [58]. A normal plate is 7 x 11.4 cm, the biggest common one 9 x 14 cm [59].
- **Fix:** two double sockets per room near the floor and one small phone plug. Make the switch plate normal (`office_304_builder.gd`, size 1.35 to 1.0).
- **What else it touches:** nothing. Keeps the rooms calm because they are small and low.

### 18. The shape of the paper. SMALL
- **Where:** the Case 2 report has the shape of European A4 (1448 x 2048). The police reports are nearly square (980 x 1000 and 980 x 1180).
- **Real life:** American paper is 8.5 x 11 inches [50] [60]. For every 100 wide it is 129 high. The government uses it since the early 1980s [50] [60].
- **Fix:** Case 2: 1583 x 2048. Reports: 980 x 1268, with empty space or a small form line at the bottom.
- **What else it touches:** where the texts sit on the desk picture.

### 19. Papers in a cloth sack. SMALL
- **Where:** photo C2-02 shows a round sack with a knot, like a bag of coins. But inside is paper, and photo C2-08 shows flat envelopes.
- **Real life:** American offices send papers in big envelopes with a string and a button, which they use again and again [61]. One source.
- **Fix:** photo: such an envelope with the tag "B-14". The word "bag" in the text can stay, or "One envelope".
- **What else it touches:** `case2_en.csv` 6 and 64, STORY.md.

### 20. The club bill says PAID. SMALL
- **Real life:** in private American clubs nobody pays at the table. Members sign, and a bill comes once a month [62] [63].
- **Fix:** "10:20 signed" and on the photo Sterling's signature in place of PAID.
- **What else it touches:** clue D-06 and the later club line. Her alibi gets better, because it is her own hand.

### 21. Only seven tapes from March, in October. SMALL
- **Where:** shelf in Novak's closet: 059 to 065 without 062.
- **Real life:** hall tapes were used again after about a month, not more than 12 times [64]. Banks kept them 3 to 6 months [65].
- **Fix:** keep the seven tapes, and put closed boxes beside them: "001-100", "101-200", "201-284". Novak keeps every day, that is his character. One line for him later: "I never throw one away."
- **What else it touches:** the secret of 062 stays.

### 22. "Nobody opened locker B-14." SMALL
- **Where:** `case2_en.csv` 4. But a bag went in at 06:45 on the same day (C2-02).
- **Fix:** "Nobody opened locker B-14 after 6:45." STORY.md already plans this.

### 23. The same hat and umbrella in two rooms. SMALL
- **Where:** Victor's and Hale's coat stands.
- **Real life:** people often say that American men stopped wearing such hats around 1961. In January 2005 the radio even had a story about it [66]. One source.
- **Fix:** Victor is old, he keeps his hat. Hale's stand has only a coat or a bag. This also follows "each room = its person".

### 24. 304 and 305 are on the same side of the hall. MIDDLE, not a law
- **Real life:** in American buildings, odd numbers are on one side and even numbers on the other [56] [57]. These are rules of single universities, so it is a habit, not a law.
- **Fix, only if Keiki likes it:** 302 (closet) and 304 on one side, 301 and 305 on the other, and between 301 and 305 a long empty wall. That empty wall is Room 303. The player can find the secret alone.
- **What else it touches:** the plan of the hall, map P-08, where Reyes stood. All answers stay.
- **BUILT on 28 December (version B).** West side: 301, the long empty wall, 305. East side: elevator, 302, 304, second stairs. The closet has a name and no number.

### 25. The calendar in Office 304. SMALL, ALREADY FIXED
- 1 March was a Saturday in the calendar. In 2005 it was a Tuesday (I calculated it). The club version already has the right one. Only make sure that this version wins.

---

## 3. Needs Keiki's choice

Here real life and one of Keiki's own pictures or decisions pull in two directions.

- **The clock (point 1).** I would change all times to American times. Only the police report keeps "0649 to 0712", as real police write it.
- **Room 303 (point 10).** Keiki's picture 5 shows an old, warm room. I would keep the room exactly so and only add a phone and a small screen.
- **The hanging lamp in the offices.** Keiki wanted the old lamp back. Most offices had tube lights [41], but old buildings often kept or got back their old lamps, and the government's own advice for its old buildings is to put the old lamps back where possible [67]. I would keep the lamp.
- **How many new things in the hall (point 5).** Keiki wants calm rooms. I would add only three: EXIT door, elevator, fire extinguisher.
- **Room 305 on the other side (point 24).** A nice secret, but only a habit in real life. I would do it only together with the new hall.

**Good news:** the reel tape recorder on Victor's desk can stay. I wanted to call it too old. But in February 2005 the archive of the state of Vermont still had 2,270 such tapes and "its last couple" of players [68]. Victor keeps the city's papers, so it fits him.

---

## 4. NO PROOF FOUND

1. **Damp shoe marks** (P-05), about 11 hours after the rain. I found no page that says how long a wet mark stays. My own thinking: it is dry by then, but the white dust stays. Safer text: "Two marks from a narrow heel. White stone dust, dry now." Hint `HINT_C1_WAY` says "Wet shoes, white dust", that can stay.
2. **Guards change at 23:30 and leave for 15 minutes.** The rules I read say that the new guard talks to the old one first [69]. An empty basement for 15 minutes is possible, but I have no page that shows it. Usual American times are 11 PM or midnight, that is also only my knowledge.
3. **A scale inside a locker.** I found nothing like it. Easier: Hale weighs the envelope on a mail scale.
4. **"Now the police must open the case again."** Real review boards mostly give advice, they can't give the police an order [70]. City investigators check city workers and city money [71] [72]. But Hale's department is invented, so it may have more power. Softer line: "Now the police must look again."
5. **A 4-second call inside the house on the phone list.** Office phone systems did print lists of calls [73], but this page does not say if calls inside the house or calls without an answer are on it.
6. **Smoke alarm and fire alarm in the hall.** In the one state rule I read, only bigger buildings need them [74]. So I can't call it wrong that there is none.
7. **A report that is typed, signed and on Hale's desk 23 minutes after the police left.** Possible, but very fast. It fits Sterling's hurry.
8. **The hall light in a door log.** See point 14.

---

## 5. RIGHT

| What and where | Real life | Sources |
|---|---|---|
| Department of Investigation, title Investigator | New York has one since 1873, with this name since 1938 | [71] [75] |
| "City workers must answer you" and "I must answer you" | New York's order of 1978: every city worker must answer | [75] [76] |
| "You may enter every city office" | A boss may search a work office for a good reason, Supreme Court 1987 | [77] |
| Boss is the Review Board, not the police | New York's department works independently and reports to the mayor and the city council, not to the police | [72] |
| Deputy Director of the police | Memphis had a police director and a deputy director in 2003 and 2004 | [78] [79] |
| Police boss with an office in City Hall | Minneapolis: police at City Hall, Room 130 | [80] |
| Records clerk, city records office | New York has a Department of Records | [81] |
| Black-out as part of Hale's job | The FBI did it with a felt pen on a copy | [82] |
| Voucher 409, stealing city money with vouchers | Normal city paper for paying bills | [81] [83] |
| Typed police reports in 2005 | New York police still paid for typewriters in 2007 to 2009 | [84] |
| Work order for a lamp | Normal paper. No page needed | own knowledge |
| Date 3/03, month first | American order | [1] |
| Calendar starts with Sunday | American habit | [1] |
| Room number 303, 304 = 3rd floor | First number = floor | [56] [57] |
| Office door with ribbed glass, wood below | Old American office halls | [14] [85] |
| Door 92 x 207 cm | Fits the American 80 inch height | [86] |
| Light switch with a small lever, 1.20 m high | 48 inches | [45] |
| Ceiling lights with tubes in the hall | Most common in work buildings | [41] |
| Yellow oil from the burst lamp part (P-07) | Old parts from before July 1979 can leak "a yellow, oily liquid" | [42] |
| Key hooks MK-1 to MK-5 | MK = master key | [54] [55] |
| Blinds with flat strips | In American offices since about 1900 | [87] |
| Desk lamp with glass shade and pull chain | Patented in America in 1909. Green is usual, other colors exist | [88] |
| Red tape around old papers | American offices really used it | [89] |
| File cabinets of steel | Common office thing, 52 x 15 inches for 4 drawers | [90] |
| Gray phone with 12 buttons | From 1968, very common in offices | [91] |
| Thick tube screen and gray computer | Government offices still used them in 2003. Flat screens sold more from 2004 | [92] [93] |
| Fax machine | 1.5 million sold in America in 2004 | [94] [95] |
| Computer shows when it was turned off | Windows writes this down since Windows 2000 | [96] |
| Copy machine with a staff code | You type a 4-digit number first | [97] |
| Hall camera with video tapes | Police still used video tapes in 2006 | [98] [64] |
| Reel tape recorder | See part 3 | [68] |
| No phone picture, no smartphone | Fits 2005 (checked before, in `questions-because-of-2003.md`) | that file |
| Powder that glows blue on the hand | Sold to the police, one kind is "Brilliant Blue" | [99] [100] |
| Key copied from wax | Works with simple keys | [40] |
| Lie in the report to catch her | Police may lie to a suspect, Supreme Court 1969 | [101] |
| Too many pills, then a fall | Good as a false story: pills make sleepy. 12 pills alone hardly ever kill | [102] [103] |
| 12 pills missing from a bottle of 30 | Investigators count the pills | [11] [104] |
| Hair and blood on the cabinet, clean lamp | Exactly what a real scene check looks for | [11] [105] |
| Civic Club for rich members | Such clubs exist, with house rules | [62] |
| Hot tea at work | Less common than coffee, but normal | [106] |
| 11, 12, 13, 14 October = Tuesday to Friday | Calculated for 2005 | own calculation |
| 3 March = day 62 | Calculated: 31 + 28 + 3 | own calculation |
| Daylight at 7:35 in the morning | Sunrise about 7:02 in New York, 6:57 in Chicago (summer time until 30 October) | own calculation, [107] |
| Dark at 8:48 in the evening | Sunset about 6:22 in New York | own calculation, [107] |
| Name badge with photo and number | City workers have numbered photo cards | [52] [53] |
| "Fix the hall light", "basement", "work order", "locker" | American words | own knowledge |

---

## 6. ON PURPOSE (stays)

1. The pen and all it does.
2. People who vanish, and photos that lose a face.
3. The title page and the lines "Nobody started the game."
4. Leah's lines to the player, and the 4th wall.
5. The missing day, 3 March.
6. The city, the Civic Club, Mill Street and all names of people.
7. The Review Board as Hale's boss, and that it can close a case on Friday noon.
8. Hale checks police cases and city money together.
9. Room 303 that nobody names.
10. The report desk in Case 2 with "Truth slip" and "Plausibility valve".
11. The red strings on the board and the paper slips.
12. The red shade of Victor's lamp, the red sofa, the blue rooms (the look of the game).
13. No brand names, no year.

---

## 7. For the club and for the faces (seen by chance, not worked on)

- **Club text** "Is she ill?" (`club_en.csv` 65): Americans say "Is she sick?" It is also in STORY.md.
- **Club times** "On Tuesday I fenced her myself, at 21:00." (56) and the book "Tuesday, 21:00" (57): 9:00, like point 1.
- **Club** "Writes every fight in his book." (36): fencers say "bout". Easy word: keep "fight".
- **Club bill:** see point 20, members sign and pay once a month.
- **Faces:** the photos of Novak and Victor show hats. See point 23: fine for old Victor, a cap fits Novak.
- **Faces:** the door behind Novak, Reyes and Victor has a round knob. If point 3 is built, these photos are right and can stay.

---

## 8. Good finds that nobody needs yet

- **Rubber stamp instead of a signature.** In 2005 New York's own Records Department approved buying papers with signature stamps. The city's checkers told them to stop [81]. Voucher 409 could carry such a stamp: anybody could have used it.
- **Words that you were forced to say.** If a city worker must answer or lose the job, these words can't be used in court (Garrity, 16 January 1967) [76] [108]. Sterling knows this. "I must answer you. So ask." is then not weak but clever.
- **A police director without police power.** On 1 November 2005 a New Jersey court said that a civilian police director is not a police officer [109].
- **The hat line.** Doctors look where the wound is. Above the line of a hat it is more often a hit than a fall [105]. Could be one line from the medical examiner in Case 2.
- **Time of death** is never one minute, only a range of hours [110]. So the 4-second call really matters.
- **"Ghost employee"** is a real American word for a name on the payroll that does not work there [38]. Good for the 300 names. In Indiana, a state investigator was accused of such a trick in 2005 [37].
- **Reason beside the black line.** In a government manual of 2011, the reason must stand beside every black-out, as a small number [112]. For 2005 I have no proof. Idea: Hale's normal black lines have such a number, the pen's lines have none.
- **The see-through pen.** The FBI used a pen that the boss could still read through. Only the copy came out black [82].
- **Typewriters were used for property vouchers**, the lists of things the police took away [84].
- **The office envelope with a string** [61] often has lines for names: you cross out the last one and write the next. (The names are my own knowledge, not on that page.) A nice clue card: the last name shows who had it.
- **Monday, 10 October 2005** was a holiday (Columbus Day), and city offices were closed [111]. So Tuesday was Victor's first work day of the week.
- **The yellow oil can be poison** (PCB). The rule of today says special gloves [42]. Novak's rough cloth gloves are a clue, so keep them.
- **Posters:** offices have many law posters. I could not open the page that lists them, so no proof. Keiki wants calm walls anyway.
- **Room numbers in gold on the glass** are real [14], only not wanted here.

---

## 9. Sources (name, year, address)

1. Date and time notation in the United States, Wikipedia: https://en.wikipedia.org/wiki/Date_and_time_notation_in_the_United_States
2. Is It a.m. or p.m.?, VOA Learning English: https://learningenglish.voanews.com/a/is-it-a-m-or-p-m-/6657587.html
3. Massachusetts police crash report manual, Time (four digits, 0000 to 2359): https://masscrashreportmanual.com/driver/time/
4. Sony clock radio manuals C218 and C112 ("12-hour system"): https://manualmachine.com/sony/c218/541839-user-manual and https://www.manualslib.com/manual/161600/Sony-Icf-C112.html?page=2
5. Maryland medical examiner law, CDC: https://www.cdc.gov/phlp/publications/coroner/maryland.html
6. Minnesota law 390.11, 2006 version: https://www.revisor.mn.gov/statutes/2006/cite/390.11
7. Connecticut Chief Medical Examiner, questions and answers: https://portal.ct.gov/-/media/ocme/faq/faq.pdf
8. San Diego County Medical Examiner, questions and answers: https://www.sandiegocounty.gov/content/sdc/me/faqs/faq.html
9. Alexandria police, Death Cases 11.6, 2017: https://media.alexandriava.gov/docs-archives/police/directives/policedirective1106public.pdf
10. New York police, Detective Guide: Homicide or Suspicious Death, 1981: https://www.prisonlegalnews.org/news/publications/nypd-detective-guide-investigation-of-homicide-or-suspicious-death-1981
11. Death Investigation: A Guide for the Scene Investigator, US Department of Justice, 1999: https://www.ojp.gov/pdffiles/167568.pdf
12. Cleveland police, Dead Body Investigations 6.2.03, since 1 March 2002: https://www.clevelandohio.gov/sites/clevelandohio/files/policies-procedures/6.2.03%20Dead%20Body%20Investigations.pdf
13. Builders' Hardware Manual, US War Production Board, 1942: https://www.govinfo.gov/content/pkg/GOVPUB-P32_4800-569524a141e8464f757af83e3f80168e/html/GOVPUB-P32_4800-569524a141e8464f757af83e3f80168e.htm
14. Historic corridor doors and glazing, US National Park Service (buildings of 1895 and 1896): https://www.nps.gov/orgs/1739/upload/tech-note-interiors-03-corridor-doors-glazing.pdf
15. Knobs, Latches and Levers, Today's Homeowner: https://todayshomeowner.com/blog/guides/knobs-latches-and-levers
16. A History of Locksmithing 1939-2004, Locksmith Ledger: https://www.locksmithledger.com/article/10290213/a-history-of-locksmithing-1939-2004
17. Back to basics: Lock functions, iDigHardware, 2013: https://idighardware.com/2013/09/back-2-basics-lock-functions/
18. Tech tips: Lock functions, Locksmith Ledger: https://www.locksmithledger.com/locks/article/21258351/tech-tips-lock-functions
19. European windows and American windows, House Digest: https://www.housedigest.com/1852460/european-windows-vs-american-difference
20. Sash window, Wikipedia: https://en.wikipedia.org/wiki/Sash_window
21. Tilt and Turn, 99% Invisible: https://99percentinvisible.org/article/tilt-turn-ingenious-three-one-window-security-breezes-egress/
22. Exit routes, US work rule 1910.36: https://www.law.cornell.edu/cfr/text/29/1910.36
23. Exit signs, US work rule 1910.37, 2002 edition: https://www.govinfo.gov/content/pkg/CFR-2002-title29-vol5/html/CFR-2002-title29-vol5-sec1910-37.htm
24. New York City building code, exit signs 27-385 (red letters): https://codelibrary.amlegal.com/codes/newyorkcity/latest/NYCadmin/0-0-0-49768
25. Emergency lighting: what's required, Consulting-Specifying Engineer: https://www.csemag.com/emergency-lighting-whats-required-and-how-its-designed/
26. New York City buildings office, emergency lighting memo, 1987: https://www.nyc.gov/assets/buildings/pdf/el3.pdf
27. Fire extinguishers, US work rule 1910.157: https://www.osha.gov/laws-regs/regulations/standardnumber/1910/1910.157
28. State Plans, questions and answers, OSHA: https://www.osha.gov/stateplans/faqs
29. Why prescription bottles are orange, Mental Floss: https://mentalfloss.com/posts/why-prescription-bottles-are-orange
30. Poison Prevention Packaging guide, US product safety office, 2005 edition: https://pharmacy.buffalo.edu/content/dam/pharmacy/pdfs/pharmacy-law/Poison%20Prevention%20Packaging,%20A%20Guide%20for%20Healthcare%20Professionals.pdf
31. US law on drug labels, 21 USC 353(b)(2): https://www.govinfo.gov/content/pkg/USCODE-2010-title21/html/USCODE-2010-title21-chap9-subchapV-partA-sec353.htm
32. Maryland law on drug labels, 21-221: https://law.justia.com/codes/maryland/health-general/title-21/subtitle-2/part-iii/section-21-221/
33. caretaker, Oxford Learner's Dictionaries: https://www.oxfordlearnersdictionaries.com/definition/english/caretaker
34. caretaker, Merriam-Webster: https://www.merriam-webster.com/simple/caretaker
35. City of Los Angeles, job page Custodian 3156, 10 March 2005: https://personnel.lacity.gov/perspecs/3156.pdf
36. Gray or grey, Merriam-Webster: https://merriam-webster.com/grammar/gray-vs-grey-usage-difference
37. Indiana Inspector General, report of 1 September 2005: https://www.in.gov/ig/files/2005030182DOL_Ghost_Emp.pdf
38. Keep Ghosts Off the Payroll, Journal of Accountancy, December 2002: https://www.journalofaccountancy.com/issues/2002/dec/keepghostsoffthepayroll.html
39. How cam locks keep lockers secure, Make Locks: https://www.cnmfrs.com/news/makelocks/news/how-cam-locks-keep-lockers-secure-a-look-inside-the-design-and-function.html
40. Copying keys with wax molds, Straight Dope forum, December 2006 (only a forum): https://boards.straightdope.com/t/movie-cliche-copying-keys-with-wax-molds/382531
41. US lighting count, Department of Energy, September 2002: https://www1.eere.energy.gov/buildings/publications/pdfs/ssl/lmc_report_tables.pdf
42. PCB in old tube light parts, US environment office: https://19january2017snapshot.epa.gov/pcbs/polychlorinated-biphenyl-pcb-containing-fluorescent-light-ballasts-flbs-school-buildings_.html
43. Computer and Internet Use at Work in 2003, US labor office, 2 August 2005: https://www.bls.gov/news.release/history/ciuaw_08022005.txt
44. Dip pen, Wikipedia: https://en.wikipedia.org/wiki/Dip_pen
45. Where should light switches be located?, Engineer Fix: https://engineerfix.com/where-should-light-switches-be-located/
46. ASHRAE 90.1 space control (text of 2010): https://leeduser.buildinggreen.com/node/54199
47. ADA Standards 1991, 4.30.6 room signs: https://www.corada.com/documents/1991ADAStandards/4-30-6
48. Guide to signs, US Access Board: https://www.access-board.gov/ada/guides/chapter-7-signs
49. Weights and measures table, NIST Handbook 133: https://nist.gov/document/14-app-e-14-hb133-finalpdf
50. Letter (paper size), Wikipedia: https://en.wikipedia.org/wiki/Letter_(paper_size)
51. Door security system audit trail, US patent 7,019,614 (1995 to 2006): https://patents.google.com/patent/US7019614
52. City cards in Bend, Oregon, American City & County: https://www.americancityandcounty.com/?p=8650
53. City of Fresno, access to City Hall when it is locked, 1 December 1998: https://www.fresno.gov/wp-content/uploads/2023/04/AO86AccesstoCityHallWhentheBuildingisLocked.pdf
54. American standard for master keys, ANSI/BHMA A156.28, 2000: https://webstore.ansi.org/preview-pages/BHMA/preview_ANSI+BHMA+A156.28-2000.pdf
55. Master keying, Wikipedia: https://en.wikipedia.org/wiki/Master_keying
56. Room numbering, Wright State University: https://www.wright.edu/facility-operations/standards-of-design/room-numbering-requirements
57. Room numbering, Northwestern University: https://northwestern.edu/facilities/docs/01-0000-nu-room-numbering.pdf
58. American double socket NEMA 5-15R, Leviton: https://leviton.com/products/5320-sw
59. Electrical faceplate dimensions, Archtoolbox: https://archtoolbox.com/electrical-faceplate-types-and-dimensions
60. Standard paper sizes, ANSI blog: https://blog.ansi.org/ansi/standard-paper-sizes-iso-ansi-a-a4/
61. String-and-button envelopes, Uline: https://www.uline.com/Product/Detail/S-10018/Paper-Office-Envelopes/String-and-Button-Inter-Department-Envelopes-10-x-13
62. House rules of the Capitol Hill Club: https://capitolhillclub.org/About/House_Rules
63. Business: Charge It, Please, Time magazine: https://time.com/archive/6616962/business-charge-it-please
64. Video security guidelines, SWGDE, 2015: https://www.swgde.org/documents/published-complete-listing/15-v-001-swgde-recommendations-and-guidelines-for-using-video-security-systems/
65. Saving security camera tapes, BankersOnline, 5 March 2001: https://bankersonline.com/qa/guidelines-saving-security-camera-tapes
66. Hatless Jack, NPR radio, 15 January 2005: https://www.npr.org/2005/01/15/4286210/hatless-jack-tracks-the-demise-of-the-fedora
67. Guidelines for old government rooms, US General Services Administration: https://gsa.gov/real-estate/historic-preservation/historic-preservation-policy-tools/preservation-tools-resources/technical-procedures/gsa-alteration-guidelines-for-interiors
68. Vermont archive, report on sound tapes, 15 February 2005: https://outside.vermont.gov/dept/sos/VSARA/About/Reports/vermontlegislativereport_legislativeaudio_2005.pdf
69. Louisiana, rules for guards of state buildings: https://wwwcfprd.doa.louisiana.gov/osp/lapac/agency/pdf/8822201-02.pdf
70. Citizen Review of Police, US Department of Justice, March 2001: https://www.ojp.gov/txtfiles1/nij/184430.txt
71. New York City Department of Investigation, Wikipedia: https://en.wikipedia.org/wiki/New_York_City_Department_of_Investigation
72. Department of Investigation, mission: https://www.nyc.gov/site/doi/about/mission.page
73. Phone system call list (SMDR), Avaya: https://support.avaya.com/elmodocs2/merlin/r1_5/html/features/smdr/1.htm
74. Fire alarms in offices, Minnesota: https://dps.mn.gov:443/divisions/sfm/fire-code/Documents/Fire-Code-Information-Sheets/Fire-Alarm-Systems-Business-Occupancies.pdf
75. Department of Investigation, orders since 1978: https://www.nyc.gov/site/doi/about/legal-executive-authority.page
76. Garrity v. New Jersey, 16 January 1967: https://www.law.cornell.edu/supremecourt/text/385/493
77. O'Connor v. Ortega, 31 March 1987: https://en.wikipedia.org/wiki/O%27Connor_v._Ortega
78. Memphis police director ordered to resign, Action News 5, 16 August 2004: https://www.actionnews5.com/story/2179435/memphis-police-director-ordered-to-resign/
79. City of Memphis v. Civil Service Commission, Tennessee court, 2007: https://caselaw.findlaw.com/court/tn-supreme-court/1059828.html
80. Minneapolis police, chief and administration: https://www.minneapolismn.gov/government/departments/police/police-chief-administration/
81. Audit of New York's Records Department for 2005, 26 June 2006: https://comptroller.nyc.gov/reports/audit-report-on-the-small-procurement-and-vouchering-practices-of-the-department-of-records-and-information-services
82. How papers are blacked out, US Department of Justice, 1985: https://www.justice.gov/archives/oip/blog/foia-update-mechanics-foia-processing
83. Checking payment vouchers, New York State: https://www.osc.ny.gov/files/local-government/publications/pdf/claimsauditing.pdf
84. NYPD Still Using Typewriters, Police Magazine, 17 July 2009: https://www.policemag.com/technology/news/15343890/nypd-still-using-typewriters
85. Keeping corridor features, US National Park Service: https://www.nps.gov/orgs/1739/upload/its-31-retaining-corridor-features.pdf
86. Standard commercial door specs, Stanley: https://www.stanleyaccess.com/insights/standard-commercial-door-heights-widths-specs-and-requirements
87. History of Venetian blinds, Blinds.com: https://blinds.com/blog/venetian-history
88. Banker's lamp, Wikipedia: https://en.wikipedia.org/wiki/Banker%27s_lamp
89. From Red Tape to Grommets, US National Archives, 2021: https://prologue.blogs.archives.gov/2021/10/21/holding-it-together-from-red-tape-to-grommets/
90. Steel file cabinet with 4 drawers, Staples: https://www.staples.com/hon-310-series-4-drawer-vertical-file-cabinet-locking-letter-gray-26-5-d-hon314pq/product_HON314PQ
91. Model 500 telephone (with the 2500), Wikipedia: https://en.wikipedia.org/wiki/Model_500_telephone
92. CRTs still score big, Route Fifty, January 2003: https://route-fifty.com/digital-government/2003/01/crts-have-their-drawbacks-but-still-score-big/285447
93. Lean toward LCDs, BizTech, December 2005: https://biztechmagazine.com/article/2005/12/lean-toward-lcds
94. Fax machines, Taipei Times, 27 March 2005: https://www.taipeitimes.com/News/biz/archives/2005/03/27/2003247985
95. The Fax Machine Stays Alive, Techdirt, March 2005: https://archive.techdirt.com/articles/20050327/234235.shtml
96. When was a computer on or off, NirSoft (Windows 2000 and later): https://www.nirsoft.net/utils/computer_turned_on_times.html
97. Copier manual with access numbers, Minolta CF910: https://www.manualslib.com/manual/644118/Minolta-Cf910.html?page=27
98. Digital recording of police interviews, July 2006: https://www.ojp.gov/ncjrs/virtual-library/abstracts/whats-new-interviews-digital-technology-taking-seat-next-criminals
99. Theft powder catalog, Sirchie (UV202 "Brilliant Blue"): https://www.sirchie.com/media/resourcecenter/item/2/2/22_theft_fraud_detection.pdf
100. Invisible thief detection powder, Tritech: https://tritechforensics.com/invisible-thief-detection-powder-2oz/
101. Frazier v. Cupp, 22 April 1969: https://en.wikipedia.org/wiki/Frazier_v._Cupp
102. 344 cases of too many sleeping pills (zolpidem), 1994: https://pubmed.ncbi.nlm.nih.gov/8057398/
103. Dangers of newer sleeping pills, 2013: https://pubmed.ncbi.nlm.nih.gov/23404347/
104. Washington DC medical examiner, death scene rules, 2016: https://ocme.dc.gov/sites/default/files/dc/sites/ocme/publication/Death%20scene%20protocol.pdf
105. Falls and blows in head wounds, Journal of Forensic Sciences, 2008: https://ojp.gov/ncjrs/virtual-library/abstracts/discrimination-falls-and-blows-blunt-head-trauma-systematic-study
106. American tea culture, Wikipedia: https://en.wikipedia.org/wiki/American_tea_culture
107. Daylight time, US Naval Observatory: https://aa.usno.navy.mil/faq/daylight_time
108. Garrity warning, Wikipedia: https://en.wikipedia.org/wiki/Garrity_warning
109. Jordan v. Harvey, New Jersey court, 1 November 2005: https://law.justia.com/cases/new-jersey/appellate-division-published/2005/a0202-04-opn.html
110. Estimating the Time of Death, Law and Order, March 2007: https://ojp.gov/ncjrs/virtual-library/abstracts/estimating-time-death
111. City of Alexandria, Columbus Day 2005: https://media.alexandriava.gov/archives/news/2005/10-05/20051005-6f7dcc/archive.html
112. FOIA manual of the US labor board, October 2011: https://www.nlrb.gov/sites/default/files/attachments/pages/node-174/foia-manual0.pdf
113. Basic Police Report Writing, 1961: https://archive.org/download/basicpolicerepor00gammrich/basicpolicerepor00gammrich.pdf

---

## 10. If Keiki says yes: in which order

Work on the newest version that has the club in it, or changes get lost.

1. **Words** (points 1, 2, 7, 12, 13, 15, 22): only texts, the red clock, one line of code, tests. Biggest effect for the player.
2. **Photos** (points 4, 6, 8, 9, 13, 14, 19, 20, and the four photos with times): nine clue photos new.
3. **Rooms** (points 3, 5, 10, 11, 14, 16, 17, 18, 21, 23): doors, hall, signs, sockets. First a top view of the hall for Keiki.
4. **Only if wanted:** point 24.

After each step: all answers and right pairs of Case 1 and Case 2 must be the same as before, Case 1 at most 680 words, and all checks run.
