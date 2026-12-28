# 2005 check: details for the sessions that build on (28 December)

Information from the 2005 thread. All four parts are built. The newest state is at the end of this page and in `handoff/sections/whole-game.md`.

## Numbers (run on the last version, 1d5ad61)
- 21 of 21 checks pass. A play script played both cases from the first minute to the end of Case 2: 0 problems (run on 5849e20; after that only the color of Victor's key changed).
- Words: Case 1 677 (689 with the club line), Case 2 470, first morning 206. No answer, right pair or hint works in another way.
- How busy: all rooms 2.8 or lower. Only the view straight at the hall map is 5.7. It was 5.2 before, because a map has text.
- Not tested: Windows .exe, laptop speed, sounds.

## Files
- `pictures/2005-check/`: 1 clue photos, 2 rooms before and now, 3 hall plan A and B, 4 beside Keiki's own pictures
- `story/changed-lines-2005-check.txt` (52 changes), `story/changes-for-the-story-doc.md` (with parts 3 and 4, for the story thread)
- `game-branch/look_rules-2005_after-a0aff7b.bundle`: branch look/rules-2005, 4 commits on top of the club's a0aff7b. Author and committer Keiki. Nothing pushed. The club and the faces have newer commits, so the branches still have to be joined.

## New since the list
- The list had one stair in the hall. That was not enough: an elevator never counts as a way out, and the work rule wants two ways far away from each other. Both versions have two stairs. Good for Case 1: Sterling must pass the door of 305 to reach the second one, so Reyes hears her heels and sees her shape.
- Version B needs a hall that is 2.6 m longer, and Room 303 is then across from 304, not beside it. One line in Case 5 of STORY.md would change.
- The map in the game already shows stairs at the north end. The real stairs come with part 4.

## On purpose different from Keiki's own pictures
Knob in place of the handle, number beside the door and not on it, no hat in Hale's room (picture 04 has one).

## For the club
- CLUE_D06_CLUB says 9:00 now, so the page in the club book must say 9:00 too.
- test_club_visit.gd line 494 forbids "20:56" in the club texts. It should also forbid "8:56".
- "Is she ill?" is British, Americans say "Is she sick?".
- The club bill is signed, not paid. Its photo is new.

## Weak proof
String envelopes (one shop page), hats in 2005 (one radio story), odd and even numbers (rules of two universities, a habit and not a law).

## After your three points (28 December, commit bea7d34, 21 of 21 checks pass)
1. Keys: the open ring head was on ALL keys of City Hall, not only on Victor's: the key board, MK-3 on Novak's table and photo P-07. The doors have round locks now, so all of them are flat keys with a filled head and one small hole. Victor's key is brighter, you can see it from the desk when you turn to the door. No tag, no clue card. No text changed.
2. The Newark source is in point 3 of `look/whole-game-check.md`. I read the page: City Hall and one more city building had knobs in all rooms. It shows no year of signing.
3. The second line of the hall plan is changed in `look/plan-scripts/hall.py`.
The bundle `look_rules-2005_after-a0aff7b.bundle` has 5 commits now. Nothing is joined. The hall waits for Keiki.

## The hall, version B (28 December, evening)
- Branch look/rules-2005 on GitHub. The numbers of the hall stand at the top of `scenes/world/office_304_builder.gd`, the light in `office_304_look.gd`, the models in `tools/blender/v2/american/american.py`, the map in `tools/pictures/city_hall.py`.
- All light comes from the four ceiling lamps. There is no hidden light any more, except one weak light behind the glass of 304 while you are inside with the door shut.
- Brightness beside Keiki's picture 03 (0 to 255): picture 58 in the middle, game 67. Dark parts 19 and 21, bright parts 108 and 123.
- How busy: normal views of the hall 2 to 4. Right beside the map 5.3 (5.7 straight at it), because a map has text. The map had double lines and boxes in boxes. It has one thin line for each wall now.
- Pictures: `pictures/2005-check/` 5 (before and now), 6 (light beside picture 03), 7 (close up).

