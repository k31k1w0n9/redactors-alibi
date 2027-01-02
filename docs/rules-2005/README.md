# Whole game: real rules, America in October 2005, and the new hall

Read `KEIKIS-CHECKLIST.md` first: before the work, and again before Keiki sees a picture.

**GitHub:** branch `look/rules-2005`. It starts from commit `a0aff7b` of the club branch, so the club (without its newest light), all rooms and both cases are inside. Nothing is in `main`. No pull request.
All pages and pictures named here are in `docs/rules-2005/` on the branch, also a copy of `KEIKIS-CHECKLIST.md` from 28 December.

## What Keiki wants (their own words)
- "Be strict on obeying rules and history backgrounds for everything in the future"
- "do deep research on every area that relates to the topic, prefer more but useless than less but under research"
- "Not just fencing stuff but for everything in general for the game"
- Which of the 25 wrong things to fix: "All of them"
- Which hall: "Version B"

## The strict rules, in short
1. Find the official rule first (law, standard, handbook). Write the page down.
2. Everything must exist in America by October 2005. Two sources where you can.
3. No proof? Tell Keiki. Don't guess.
4. The game never shows a year, a real brand or a real city name. No text may say "303" between the first minute and Case 5, and no text may hint at a head of the department before Case 5.
5. Rooms stay calm. No text on glass. Nobody can look into a private office.
6. A fix must not change an answer, a right pair on the board or a hint. If it does, stop and ask.
7. Words are short and simple. Keiki is not a native speaker, and players may not be either.

## What the branch has

| Part | What is new | Where |
|---|---|---|
| Words | AM and PM, ounces, janitor, payroll, a police report like a real one, keys, the door log. 52 changes | `data/locale/*.csv`, list: `changed-lines-2005-check.txt` |
| Clue photos | 12 new photos (orange pill bottle, letter paper, locker key, envelope ...), then P-07 and P-08 once more | `assets/ui/photos/`, made by `tools/pictures/photos.gd` and `mkphotos.py` |
| Doors and rooms | round knobs and locks, flat keys, number signs beside the doors, card reader, sockets, tape boxes, Victor's key on its hook | `scenes/world/city_hall_set.gd`, `office_304_builder.gd` |
| Hall, version B | odd numbers on the west side (301, 305), even numbers on the east side (302, 304), two stairs with red EXIT signs, a shut elevator, fire extinguisher, fire alarm boxes, a sign on the closet, a battery lamp without a battery | top of `office_304_builder.gd` (all places are numbers there) |
| Light in the hall | comes only from the four lamps on the ceiling, like in Keiki's picture 03 | `office_304_look.gd` |
| Map on the wall | shows this hall. It is a clue, so it must always be right | `tools/pictures/city_hall.py map` |

**The secret of the hall:** between 301 and 305 the wall is too long. Room 303 was there. The game never says it before Case 5. Don't put a sign, a door or a text there.

## How to run it
Godot 4.8 (normal version). From the top folder:

```
godot --headless --path . --import
godot --path .
```

- Import again after every changed `.csv`, picture or model.
- One check: `godot --headless --path . --script res://tests/test_hall_and_closet.gd`. All checks: `CODE-GUIDE.md`, part 1. There are 21.
- Play both cases with a script, in under 10 minutes and without a picture: `godot --headless --path . --script res://tools/play/play_both_cases.gd -- run=all minute=1`. It ends with `PLAY DONE problems=0`. With a picture (no `--headless`, `shots=1`) it needs about 7 GB of memory and a graphics card. On a slow computer its time limits are too short.
- New models of the hall: `python3 tools/blender/v2/american/american.py <name>` with Blender as a Python package (`bpy`). Its first lines say how.
- A clue photo again: run `tools/pictures/photos.gd` with `ONLY=P-08`, then `ONLY=P-08 python3 tools/pictures/mkphotos.py`, then import.

## What is tested, and what is not
- **21 of 21 checks pass** on the newest version (28 December, evening).
- **The script played both cases from the title page to the end of Case 2 on this version, with the new hall: 0 problems.** This run was without a picture (`--headless`). With a picture it came as far as the bout in the club, then the cloud computer was too slow.
- The hall was looked at in the real game: normal size, close up, beside Keiki's picture 03, in colour and in black and white.
- **Not tested:** the Windows .exe, the speed on a laptop, sounds.

## What waits on Keiki
1. Keiki has not seen the finished hall yet. Pictures: `5_`, `6_` and `7_` in `docs/rules-2005/`.
2. Two things were not on the plan. The rules ask for them: a fire alarm box beside each way out, and a sign on the closet.
3. No word yet on the words, photos and rooms shown on 28 December.
4. Different from Keiki's own pictures on purpose: knobs, the number beside the door, no hat for Hale.
5. One new clue can be used against Sterling later: "No doctor came. They took Victor, nothing else." Two places are possible. See `changes-for-the-story-doc.md`, point 2.

## What comes next
1. Put `changes-for-the-story-doc.md` into `STORY.md` and the story document. It says which lines are not right any more (for example: Room 303 is now across from Victor's office, not next to it).
2. Join the four branches: `look/rules-2005`, `club/fencing-hall`, `look/bodies`, `look/faces`. I tried `look/rules-2005` with each of the other three: Git finds no conflict. Nobody has run the joined game yet. After joining: import, all checks, play both cases.
3. In the club: its book must say 9:00 (the words say so already), and `tests/test_club_visit.gd` should also forbid "8:56" in club texts. "Is she ill?" is British, Americans say "Is she sick?".
4. In Case 5, the door of Room 303 must come into the empty part of the wall, north of the post boxes.

## Weak proof, so be careful
- Odd and even numbers on two sides: a habit in many buildings, not a law.
- The height of the fire alarm boxes is from a text of 2007.
- Many sizes come from New York or from federal law for companies. Our city has no name, so its own rules are not known.
- Envelopes with a string: one shop page. Hats in 2005: one radio story.

## The second door in the film
Keiki asked why a second door stands behind the open door. I looked at it in the real game: when Leah comes in, there is one door, and the hall behind it. Only the film had two rooms in one place. The page `bodies.md` has the details. In the new hall no door stands behind another door.

## What I learned
- An elevator never counts as a way out. A floor needs two stairs, far from each other.
- When one lamp looks wrong, look for hidden lights first. Two hidden lights made wrong shadows in the hall.
- On a cloud computer, two programs that draw pictures at the same time can use up the memory. Then the play script gets stopped in the middle. Run only one.

## Rules for this work
- Commits: author and committer are Keiki, no other name in the message. No push to `main`, no pull request, nothing deleted, before Keiki asks.
- No free model, tool or skill from the internet before Keiki says yes.
