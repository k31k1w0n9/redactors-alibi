# Code guide: The Redactor's Alibi

For the AI that builds this game next. Read HANDOFF.md first: it has the rules and the order of the work.

Everything here comes from the files of test-11. If a file and this guide differ, the file is right. Tell Keiki where they differ.

1. [Open, run, check, export](#1-open-run-check-export)
2. [Which file does what](#2-which-file-does-what)
3. [How a game runs, step by step](#3-how-a-game-runs-step-by-step)
4. [Recipes](#4-recipes)
5. [Traps](#5-traps)
6. [Models, faces and pictures](#6-models-faces-and-pictures)
7. [Not finished, not tested, weak](#7-not-finished-not-tested-weak)

---

## 1. Open, run, check, export

### What you need

- **Godot 4.8 stable**, the normal version (not .NET). Renderer: Forward+. The picture is 1920 x 1080 and stretches to the window.
- For the Windows build: the **export templates for 4.8** (in Godot: Editor > Manage Export Templates). They are not in the repo.
- For pictures without a graphics card: a software Vulkan driver (Mesa lavapipe) and `xvfb-run`. It works, but slowly.
- For new models only: Blender. For the photos on the clue cards: Python with numpy and Pillow.
- No plugins. No add-ons. No internet.

What is left out of git, and how to get it back, is a table in README.md. The game runs without any of it.

### Open and run

1. Import `project.godot` in Godot 4.8. The first import takes a minute.
2. Press F5. The first scene is `scenes/main.tscn`.

If something looks old or a class is "not found", run the import once from the command line. Do this after **every** new script with a `class_name`, every changed `.csv` and every new picture:

```bash
godot --headless --path . --import
```

### Run every check

`godot` stands for your Godot 4.8 program. Run them from the top folder.

```bash
for t in check_scripts_compile compile_shaders test_glb_assets test_case1_logic test_ui_layout \
  test_first_minute test_morning_desk test_title_page test_people_board test_case_book_and_board \
  test_questioning test_core_loop_fixes test_gameplay_systems test_texts test_text_size test_office_look \
  test_questioning_rooms test_hall_and_closet test_fencing test_club_bout test_club_visit; do
  godot --headless --path . --script res://tests/$t.gd || echo "FAILED: $t"
done
godot --headless --path . --fixed-fps 60 --quit-after 30
```

- **A pass** ends with `<name>: ALL CHECKS PASSED` and exit code 0. The first two end with `failed=0` instead.
- **A fail** prints a line with `FAIL:` and exit code 1.
- Lines about something "leaked at exit" are harmless. Every other `ERROR` line is not.
- The slow ones play the real game with real key presses: `test_first_minute`, `test_morning_desk`, `test_questioning`, `test_core_loop_fixes`, `test_people_board`, `test_title_page`, `test_case_book_and_board`. Give each one some minutes.
- In most of these files you can run single checks. Put their names after `--`:

```bash
godot --headless --path . --script res://tests/test_core_loop_fixes.gd -- _check_goals
```

| Check | What it looks at |
|---|---|
| `check_scripts_compile`, `compile_shaders`, `test_glb_assets` | Every script, shader and main model loads |
| `test_case1_logic` | 15 clues, 3 pages, the talks of Case 1 have no dead end |
| `test_gameplay_systems` | Case 2: the false report, the trap, saving, old saves |
| `test_core_loop_fixes` | Goals, key presses, story cards, word limits, hard words |
| `test_texts` | Every text keeps the facts that solve the case. Every clock time is known. No text tells the secret, and no text names a head of Hale's department |
| `test_text_size` | Nothing on any screen is smaller than 18 px |
| `test_first_minute`, `test_morning_desk`, `test_title_page` | The start of the game |
| `test_people_board`, `test_case_book_and_board`, `test_questioning` | These three screens |
| `test_hall_and_closet` | The camera, the seven post boxes, the missing tape, the broken recorder and the key board. A person can reach everything in the closet, and nothing new is a clue card |
| `test_office_look` | Office 304 and the hall: the door opens and shuts, every clue can be reached, the things of the room are there, drawers and the bookcase can open. When a thing moves, change this check too |
| `test_ui_layout` | Three window sizes, and the keyboard stays inside an open window |

### Play both cases by itself

This script plays the whole game with real keys and clicks: title page, first minute, desk, Case 1, Case 2. It takes about a minute without a window.

```bash
godot --headless --path . --script res://tools/play/play_both_cases.gd -- run=all minute=1
```

A pass ends with `PLAY DONE problems=0`. Every problem is a line with `!!`. It does not look at pictures, so look at the screens yourself too.

### Make the Windows build

```bash
mkdir -p ../build
python3 tools/build/not_in_the_zip.py          # or: ... not_in_the_zip.py <path of godot>
godot --headless --path . --export-release "Windows" ../build/TheRedactorsAlibi.exe
```

- You get an `.exe` and a `.pck` (about 260 MB). Both must stay in one folder.
- **Always run `not_in_the_zip.py` first.** It leaves out the files that nothing in the game uses (about 500 files, 210 MB), and writes them into `export_presets.cfg`. It deletes nothing. If you forget it after you added something old, that thing is missing in the build. So play the packed game to the end, see below.
- `tests/`, `tools/`, `docs/` and `art_source/` are left out (see `export_presets.cfg`).
- `.md` files are not packed. STORY.md tells the ending, so check it after every change to the export settings: search the `.pck` for a sentence from STORY.md. You must find nothing.
- The `.exe` is not signed, so Windows may show a warning.
- To play the packed game with the script above: `godot --headless --main-pack ../build/TheRedactorsAlibi.pck --script <full path>/tools/play/play_both_cases.gd -- run=all minute=1`

---

## 2. Which file does what

### Words and facts (`data/`)

| File | Holds |
|---|---|
| `locale/opening_en.csv` | Title page, first minute, your desk, people, key lines |
| `locale/case1_en.csv`, `locale/case2_en.csv` | Clues, questions and answers, talks, hints |
| `case1_database.gd`, `case2_database.gd` | The clues, the blanks of the case book, the talks, the false report of Case 2 |
| `board_hints.gd` | Which strings are right, and which hint they give |
| `people.gd` | Who hangs on the people board, where, and their strings |
| `story_beats.gd` | The story cards, and the short facts about people in the case book |
| `dialogue_runner.gd` | Runs a talk, step by step |
| `clue_resource.gd`, `ledger_batch_resource.gd` | What one clue is, what one page of blanks is |

### Always there (`autoload/`)

| File | Does |
|---|---|
| `case_state.gd` | **The memory of the game:** clues found, pages solved, strings, people met, the report of Case 2, saving and loading. Screens listen to its signals |
| `screen_stack.gd` | Which window is on top, and what Esc closes |
| `speed_panel.gd` | F3 speed, F5 High/Low, F11 full screen |
| `audio_manager.gd` | Makes every sound in code. There are no sound files |

### Screens (`scenes/ui/`)

| File | Is |
|---|---|
| `title_screen.gd`, `title_page.gd` | Title page: the buttons and rules, and the drawn paper |
| `first_minute.gd`, `first_minute_page.gd` | The first minute: the steps, and the page with the ink |
| `morning_desk.gd` | Your desk on Wednesday: badge, small report, phone, Leah, Victor's report |
| `desk_paper.gd` | Everything written on badge, reports, notes and Victor's list |
| `people_board.gd`, `people_web.gd` | The stop for a new person, and the photos with strings (also used in the case book) |
| `private_ledger_modal.gd` | The case book [Tab]: clues, people, questions |
| `deduction_board_modal.gd` | The board with red strings [B] |
| `clue_card.gd`, `clue_inspect_modal.gd` | A small photo card, and the close look at it |
| `interrogation_hud.gd`, `warrant_meter.gd`, `slant_card.gd` | Questioning [I] |
| `redaction_desk_hud.gd` | The buttons of the report desk in Case 2 [R] |
| `overnight_sequence_modal.gd` | Shows the story cards |
| `hud_controller.gd` | The bar at the top, the goal, short messages |
| `key_tips.gd`, `typed_slip.gd` | The key lines of Case 1 |
| `hand_line.gd`, `hand_ink.gd`, `stroke_letters.gd` | Handwriting and typed letters, drawn as strokes |
| `pause_menu_modal.gd`, `settings_rows.gd` | The menu [Esc] and the settings |
| `paper_look.gd` | Paper, pen and photo look for all of them. It also loads the photos |
| `audit_terminal_modal.gd` | **Old. Nothing opens it.** The Clues tab took its place |

Hale's thoughts in Office 304 are not in a file of their own: `_think()` in `scenes/main.gd` writes them, and `_think_at_victors_desk()` shows the most important one once in a game.

### Rooms (`scenes/`)

| File | Builds |
|---|---|
| `main.gd`, `main.tscn` | **The conductor:** keys, which screen opens when, what follows what. The bar at the top says where you stand (`place_name` in the builder) |
| `world/office_304_builder.gd` | Office 304 and the places of all standard office pieces, the hall (`_build_hall`, `_build_hall_doors`, `_build_hall_things`), Novak's closet (`_build_closet`), and the boxes around the clues |
| `world/office_304_look.gd` | **All light numbers** of Office 304 |
| `world/city_hall_set.gd` | **What every room of the building shares:** wall, floor, skirting, ceiling height, hanging lamp, window, door |
| `world/written_cards.gd` | Words on small cards in a room: name cards, tape labels, key labels. The blank cards are parts of the model with the names `Card0`, `Card1` ... |
| `world/interrogation_bay_3d.gd`, `interrogation_bay_look.gd` | The room with Reyes, both people who sit there, and the light on their faces |
| `world/marsh_office_3d.gd` | Sterling's office around her. It stands in the same place as the room with Reyes, and only one of them shows |
| `world/first_minute_3d.gd`, `morning_desk_3d.gd`, `title_desk_3d.gd` | The rooms of the start. Leah blinks and talks in `morning_desk_3d.gd` (`_live`) |
| `world/player_controller.gd` | Walking, looking, what you aim at |
| `world/clue_interactable_3d.gd`, `desk_paper_3d.gd` | A clue in the room, a paper in the room |
| `case2/redaction_desk.gd` | The 3D report desk of Case 2 |

Shaders are in `fx/`: the ribbed glass (3D and flat), film grain, ink, tea steam, the lens of Case 2. Colours of the buttons are in `ui/bureau_theme.tres`.

### Where the game writes

Only in Godot's own user folder:

- `user://redactors_alibi_save.json`: the saved game
- `user://progress.cfg`: what stays between games (first minute seen, keys used, Case 2 reached, settings)

---

## 3. How a game runs, step by step

All of this is in `scenes/main.gd`.

1. `show_title()`: the title page.
2. `start_new_game()` > `_start_first_minute()`: the page, the pen, the door.
3. `_start_morning()`: your desk. People board stops for Hale, Novak and Victor, Leah, Sterling.
4. `_open_eyes()`: Office 304. The player finds 8 clues in the room. 6 papers are there from the start, and Reyes's words are number 15.
5. **[I]** opens the talk with Reyes first, and with Sterling after that. The case book has three pages of blanks. The player can do both in any order.
6. When all 3 pages are right and Sterling is caught in her lies, the case book has the button to send the report.
7. `_on_report_filed()` plays `StoryBeats.case1_night()`: three cards. The last one says that Sterling has a letter. Then comes `_enter_interrogation(&"ambush")`, Thursday 08:05.
8. The ambush sets the flag `case1_leak_exposed`. The player leaves the talk and stands in Office 304 again. The goal says: "Go to your desk [R]". **[R]** calls `_start_case2_flow()`, and that plays `StoryBeats.case2_opening()` ("Thursday 11:00").
9. Case 2: 8 clues from the start, 2 pages of blanks, the false report at the desk, the night cards, Sterling again, the ending.

**For Step 1 in HANDOFF.md:** the best place is `_leave_interrogation()` in `main.gd`. The end of Case 2 starts there already, once, with the flag `case2_ending_seen`. Do the same for Case 1 with `case1_leak_exposed` and a new flag of its own. Look at `_start_first_minute` for a scene that fills the whole screen. An old save that is already in Case 2 never comes through this place, so there nobody is missing.

---

## 4. Recipes

After each recipe, run the checks named there. Before you say "done", run all of them.

### Change a text

1. Find the key in one of the three `.csv` files and change the text. A comma in the text needs quote marks around the whole text.
2. Run the import. The game reads the made `.translation` files, not the `.csv`.
3. Run `test_texts`, `test_text_size`, `test_core_loop_fixes`, and the check of that screen.

Limits, all checked:

- Case 1 has at most 680 words, Case 2 at most 460, a story card 20, a goal 14. The whole morning at the desk has at most 206
- No hard words. The list is `HARD_WORDS` in `test_core_loop_fixes.gd`
- A line in a talk has at most 120 letters
- The door log has 7 lines. That is the most that fits on the paper in the case book, on the board and in a talk
- If a text holds a fact that solves the case, the word is in `NEEDED` in `test_texts.gd`
- A new clock time goes into `TIMES` in `test_texts.gd` first, with what happens then

Not every word is in the `.csv` files. Story cards are in `story_beats.gd`, goals are in `case_state.gd` (`get_phase_objective`), and many button names stand in the script of their screen.

### Add a clue

1. `case1_database.gd`, `build_clues()`: one more `_make_clue(id, title key, text key, kind, zone, linked ids, public)`.
2. The two texts in `case1_en.csv`: `CLUE_<ID>_TITLE`, `CLUE_<ID>_SUMMARY`. The text says what you see, never what it means.
3. A photo, 448 x 336: `assets/ui/photos/<id>.png`. The name is exactly the id, like `P-04.png`.
4. In the room: `office_304_builder.gd`, `_add_clue_box(id, prompt key, place, size)`, and the prompt text in the `.csv`. For a paper that is there from the start: add the id to `INITIAL_DIGITAL_CLUES` in `case_state.gd`.
5. Strings and hints: see the next recipe.
6. The number 15 stands in `hud_controller.gd` ("Clues %d/15"), `test_case1_logic.gd`, `test_case_book_and_board.gd` and `test_questioning.gd`. Case 2 has 8 clues.
7. Room on the screens: the board lays out 5 columns by itself, but the photo row in questioning fits exactly 15 cards (`CARD` in `interrogation_hud.gd`). A 16th needs smaller cards.

Checks: `test_case1_logic`, `test_case_book_and_board`, `test_questioning`, `test_texts`, `test_text_size`.

### Add a right string and its hint

1. `data/board_hints.gd`: add the pair to a hint, or add a new `_hint(id, page, [[a, b]])`.
2. The same pair must join in the game too: in `linked_ids` of one of the two clues, or as a pair that breaks a lie in a talk (`valid_pairs`). A check compares the lists.
3. A new hint needs the text `HINT_<ID>`: one short question. It never gives the answer.
4. The player must be able to see why the pair is right from the two texts alone (`test_texts`).

Check: `test_case_book_and_board`, `test_texts`.

### Add a person to the people board

1. `data/people.gd`: one more line in `ALL` (photo name, place, turn) and one in `TIES` for each string.
2. Texts in `opening_en.csv`: `PERSON_<ID>_NAME`, `_JOB`, `_TEXT`, and the `TIE_...` text.
3. The photo: `assets/ui/photos/face_<id>.png`, 312 x 400.
4. The place in the case book: `PEOPLE_AT` in `private_ledger_modal.gd`.
5. When they appear: `NEW_PEOPLE` in `morning_desk.gd` for the desk, or `_introduce([id], then)` in `main.gd` for any other moment.

To take a person **out** (HANDOFF.md, Step 1): remove the id from `CaseState.people_met`. The photo and its strings are gone then, on the board and in the case book. A pin hole that stays is new work. The short facts in `StoryBeats.people()` and the photos in the talks don't look at `people_met` yet.

Check: `test_people_board`, `test_morning_desk`, `test_text_size`.

### Change Hale's job, or any word that is in many places

The job stands in texts, on the badge, on the wall map and on the report in Case 2. The last two are pictures inside 3D models:

1. `opening_en.csv`: `BADGE_JOB`, `BADGE_OFFICE`, `PERSON_HALE_JOB`, `PERSON_HALE_TEXT`, and the lines where people say the job. Also `C1_REBUTTAL_MARSH` and `C2_BREACH_OBSERVER_01`.
2. `tools/pictures/city_hall.py` draws the map and the report head and puts them into the models. Then import.
3. The clue photo of the map, `P-08.png`, shows these words too. Take it again (part 6).
4. `test_texts`, `test_people_board` and `test_morning_desk` know the words.

### Add a story card or a scene

- **A card:** one more `_card(time, headline, text, sound)` in `story_beats.gd`. At most 20 words. The sound is the name of a method in `audio_manager.gd`.
- **A scene:** make a `Control` that fills the screen and sends a signal when it is over. Then open and close it from `main.gd`, as `_start_morning` and `_close_morning` do. If the scene can be skipped, remember it in `progress.cfg` like `has_seen_morning`.
- Add it to `play_both_cases.gd`, or the script gets stuck there.

Check: `test_core_loop_fixes`, `test_texts`, and a new test file for a new scene.

### Build a room in City Hall (the City Hall set)

Keiki, 26 December, about Sterling's first office with dark wooden walls: "But aren't her room looks quite different from victor and hales room won't that be odd?" So this is the rule:
**The building is the same everywhere. Only a few pieces of furniture tell who is better paid.**

Take these from `scenes/world/city_hall_set.gd`, and don't make your own:

- **Walls and ceiling:** `wall()`, the blue plaster of Office 304. The ceiling is at `CEILING`, 2.655 m
- **Floor:** `floor_tiles()`
- **Skirting:** `skirting()`, dark blue, as high as `SKIRTING` says
- **Lamp:** `hang_lamp()`, the old metal lamp with its cold light. It lights nothing above its edge, so the ceiling stays dark. `stronger_to` = the way to the owner of the room, who gets more of its light
- **Light through an open door:** `door_light()` makes it, `shine_through_door(light, amount)` sets it. 0 = the door is shut
- **Window:** `prop_window_grey_blinds`, one in a room is enough
- **Door:** `prop_door_304`, with ribbed glass in its top half. For any other room take `prop_door_hall`: the same door without the scratch and the oil, because those are a clue. `ribbed_panes()` puts the glass in
- **Hall:** `dress_hall_wall()` paints a wall in two tones of blue with a thin dark rail, and `flat_light()` hangs a flat light in the ceiling. Offices don't get the rail

Then add at most 5 or 6 pieces that belong to the person. Sterling has a wooden desk, a red sofa, a taller bookcase of Victor's kind, a tea set and her framed honour. That is the whole list.
Then put a picture of the room beside a picture of Office 304. Would a new player believe that it is one building? If not, take one thing out.
The room behind door 303 is the only warm room, on purpose.

**Same rank, same office.** Keiki, 26 December: "If they are the same rank they should hv similar layout rooms right?" Hale and Victor have the same rank, so Hale's room is Office 304 once more: 4.8 x 5.2 m, and every standard piece is the same model in the same place. The places are constants at the top of `office_304_builder.gd` (`BOOKCASE_AT`, `CABINETS_AT`, `FAX_AT`, `NOTICE_BOARD_AT` and so on). `MorningDesk3D` reads them through `like_victors()`. Move a piece there, and it moves in both rooms.

- Only personal things differ: papers, lamp on the desk, phone, stamp, badge, clock with red digits, tape recorder, framed certificate, jacket
- **The door is beside the window, and it opens on the visitor's chair.** Keiki, 27 December: "open door should first see visitors chair in sight than first see working desk". So you come in, you see the chair, and behind it the desk with its front to you
- In Office 304 all furniture hangs under one node, `Furniture304`, with the transform `FURNITURE`. The constants are written as you see the room **from the door**: x to the right, z towards you. The door, the window, the light switch and everything in the hall are written in the house. `like_victors()` turns a furniture place into Hale's room, `like_in_the_house()` does it for a thing at the wall to the hall
- The door of 304 stands open when the game starts there, falls shut behind you, and then the shadow comes back to its glass
- The name cards on the post boxes have one letter size (`one_size` in `written_cards.gd`): the longest name sets it for all
- Both clocks in Hale's room show the same minute (`set_minutes()`). Hale's phone line (`PhoneLine`) goes over the edge of the desk and under the red carpet
- Never put a thing on the wall right behind Leah's head. The quiet wall between the window and the door is for her. `test_morning_desk` measures it
- Leah comes in through the door (`LEAHS_WAY`, `walk_leah_in()`). Her legs are a small model of their own, `prop_leah_legs`. The piece of hall behind the door is only there while the door is open
- The higher the rank, the bigger the room: Hale and Victor 25 m2, Sterling 42 m2, Room 303 45 m2

**Each room shows its person.** Keiki, 27 December: "each room should hv their own characteristics derived from their personality", and "Build all" to these 8 quiet signs. They are no clue cards, nobody speaks about them, and nothing in the game points at them:

| Sign | Where | In the code |
|---|---|---|
| The red lamp. You can look at it: "The police say he fell on this. It is clean." | Office 304 | `LAMP` in `office_304_builder.gd`, `NO_CLUES` in `key_tips.gd` |
| A calendar that goes from 2 March to 4 March | Office 304, the wall behind Victor's chair: you see it from the door, and you can read it from his side of the desk | `VictorsCalendar`, drawn by `desk_paper.gd` |
| A photo of six people and one empty chair. Only Hale can see it, a visitor sees its back | Hale's desk | `PhotoOfSix`, made by `tools/pictures/photo_of_six.gd` |
| Steel scissors right beside the pen. The last case needs them: `ScissorsA` and `ScissorsB` turn round the pin | Hale's desk | `Scissors` |
| A pale place with a nail, where Victor has his certificate | Hale's room | `PalePlace` |
| A small safe: shut on Wednesday, open and empty after your report | Sterling's room, under the frame | `open_marshs_safe()` in `interrogation_bay_3d.gd` |
| A second lock, and it is new | The door of 305, from the hall | `SecondLock` |
| A thin blue sheet of copy paper looks out of Leah's case book | In her arms, and on Hale's desk | `BlueCopy` |

Hale's desk is straight: every own thing on it stands at a right angle. Only the photo is turned, towards the chair.

**Room 303** (`first_minute_3d.gd`, `ROOM`): only the right part can be seen through the door in the first minute. The left part, with the sofa, two soft chairs and a low table, waits for Case 5. `test_first_minute` measures that nobody sees it from the hall.

**The hall** (`HALL`, 14.2 m long). Keiki, 28 December: "Version B". Odd numbers are on the west side (301, 305), even numbers on the east side (302, 304), as in most American houses. So 303 is missing: between 301 and 305 there are 7 m of empty wall. No door, no sign, no number and no word about it, also not on the map. `test_hall_and_closet` keeps this.

- **What a real office floor needs** (the pages stand in `look/whole-game-check.md` of the project files): two ways out far from each other (`StairDoor1` at the north end, `StairDoor2` near the closet), a red EXIT sign over each that shines from its own battery, an elevator that never counts as a way out, one fire extinguisher, a fire alarm box beside each way out, and a sign on the closet, because nobody may take it for a way out.
- **The second stairs are across from 305 on purpose.** Who leaves here must pass the glass of Reyes's door. So he hears the heels at 9:02 and sees somebody tall. If you move one of them, move both.
- **The map beside 305 is a clue** (P-08), so it must be this hall. When a door moves: change the numbers in `tools/pictures/city_hall.py`, run it with `map`, import, and make the photo P-08 again (`photos.gd`, `mkphotos.py`).
- **Light:** every light and every shadow in the hall comes from a lamp in the ceiling (`HALL_LIGHTS`, one `HallSpot` under each). Two more lights only make the glass of door 304 pale. They are on while you are in the office and its door is shut (`light_the_glass()`), or the camera would throw a shadow that no lamp explains.
- The bounced light comes from two boxes (`_bake_box`) that go into each other by 1.4 m, or you see a line on the wall where one ends.

**The hall and Novak's closet** have small things that belong to the big story: the camera, the post box with an empty card, the gap where tape 062 is missing, and the key with no label. They are no clue cards. Nobody in the game talks about them, except one line in the door log and Novak's note on the full box. Never write 303, a date or a month on them. The recorder has a dark screen because it has been broken since the tape was cut (STORY.md).

**Where the furniture stands.** Keiki, 26 December: "The sofa shouldnt be sticking close to the book shelves seems odd, and the coffee table should be in front of sofa not next to". Look at how a real office is set up first, draw the room from above, show it, then build. In metres:

| What | Free floor |
|---|---|
| Behind a desk, so that the chair can roll back | 1.07 or more |
| Between two big pieces, to walk | 0.75, never less than 0.60 |
| Sofa to the low table **in front of it**, long side along the sofa | 0.35 to 0.45 |
| Sofa to a bookcase | 0.90 or more. They have a wall each |
| Before the drawers of a file cabinet | 0.55 or more |
| Where a door swings | all of it |

Books stand behind the chair of the person who works there.
`tests/plan_view.gd` measures all this from above: `covers(piece)` is the floor under a piece, `between(a, b)` is the free floor between two.

For the closet: 0.60 m of free floor from the door to the table, the shelf and the key board, and the keys hang between hip and eye height. The door opens into the hall.

Checks: `test_questioning_rooms` compares her room with Victor's and measures where each piece stands. `test_office_look` does the same for Office 304 and looks at the hall, `test_hall_and_closet` for the closet, `test_first_minute` for room 303, `test_morning_desk` for Hale's room.

### Add something to the saved game

1. A new variable in `case_state.gd`. Clear it in `reset_case()`.
2. Write it in `save_to_disk()` and read it in `load_from_disk()` **with a value for old saves**, because Keiki has old saves.
3. For a simple yes or no, use `CaseState.set_flag(name, true)`. Flags are saved already.

Check: `test_gameplay_systems`. Then open a save from an older version by hand.

---

## 5. Traps

### Looks wrong, but is on purpose

- **Office 304 has only one door**, with ribbed glass in its top half. File cabinets stand where the target picture has a second door, because it must be a locked room.
- **The shadow** behind the glass has no hat, and its hair is up like Sterling's. Sterling has no belt. The phone is grey, the mug is white. Keiki chose these.
- **Two kinds of letters.** Typed = somebody else, often Leah. Slanted handwriting on the screen = Hale's thoughts. Straight pencil = Victor. Never mix them.
- **"Not now."** on Victor's list, and that the list is no clue.
- **Wrong strings cost nothing**, and the slip never says which one is wrong.
- **No photo and no string goes up from Sterling.** It is no clue any more, but a check still looks at it (`_check_nobody_points_up_from_marsh`).
- **Hale's department has no head, and nobody asks why.** No text may name one or hint at one before Case 5 (`_check_nobody_names_a_head_of_the_department`). "Your boss is the city's Review Board" is all the player gets.
- **Nobody says "he" or "she" about Hale.** People say "Investigator" or "you".
- **No help text in the first minute.** The pen shows the way after 4 quiet seconds.
- After the first minute, the room number and the date of that night are never written again. `test_texts` looks for them (`SECRET`).

### Breaks easily

- **The shut door of Office 304** stops the feet, not the eyes: its block is on `PlayerController.LAYER_FEET`. On the normal layer it hides the lock, and then one clue can't be clicked.
- **Scripts started with `--script`** must not name classes that use the autoloads. Load scenes with `load()` after the first frame, like the tests do.
- **A picture used in `_draw()`** must be kept in a variable of the script. If not, it can be freed before it is drawn.
- **A `Label` with automatic line breaks** gets its text last, after font size and width. If not, its height is wrong.
- **Handwriting has only the letters it needs.** `HAND` and `TYPED` in `stroke_letters.gd` hold the letters. A new line may need a new letter. The checks find a missing one (`StrokeLetters.missing`). A thought can have two rows, with `\n` in the `.csv`.
- **The bones** of the models have small names: `head`, `neck_01`, `upperarm_l`. Always turn them from their rest pose.
- **Red light near the blue walls** makes them purple. Keep red lights small and narrow.
- **`art_source/.gdignore`** must stay. Without it, Godot imports all raw files.
- **The number of shader settings is checked:** 8 in `fluted_glass_3d`, 10 in `fluted_glass_ui`, 3 in `film_grain`.
- **`.gitignore` skips every file with "secret" or "token" in its name.** Don't name a game file like that.
- The other old technical rules are in `HANDOFF_TO_CLAUDE.md`, "12 Technical Gotchas". Keiki said: "Keep the fixes listed under Technical Gotchas." The rest of that file is old. It describes a game from before test-1.

### Old saves

Saves since test-1 must open. `load_from_disk()` fills in what an old save doesn't have, for example the people met.

### Sizes

- `assets/` is bigger than the `.pck` (about 260 MB), because old files stay in the repo but not in the build. The biggest file is `char_marsh_1968.glb` (47 MB).
- GitHub takes no file over 100 MB.
- 82 old files (78 MB) from before test-11 are not used by the game any more, and more since the new look. The list is in `docs/unused-files-list.txt`. **Don't delete them until Keiki asks.** One check (`test_glb_assets`) still opens some of them.
- `char_marsh_1968.glb` looks unused, but it isn't: it is the shadow behind the glass in Office 304. The code hides its long hair and puts a round head with a knot there, because Sterling wears her hair up now.

---

## 6. Models, faces and pictures

Every model is CC0 or made for this game. `ASSETS_LICENSES.md` has the list. Add a line there for everything new.

### Sterling, Reyes and Leah

- **Sterling was called Marsh until 27 December.** Every text, sign and comment has the new name. File names, folders, node names and ids keep the old one (`char_marsh_office.glb`, `face_marsh.png`, `C1_BAY_MARSH_00`), and that is fine: no player sees them. `_check_the_old_name_is_gone` in `test_texts.gd` looks for the old name as a word of its own.
- Files: `assets/characters/char_marsh_office.glb` (hair up, grey jacket), `char_marsh_1968_v2.glb` (before 26 December), `char_reyes_1968_v2.glb`, `char_leah_1968.glb`.
- The head starts from the CC0 MakeHuman head. Then the shape is changed, and the skin is painted by code: every light and dark plane is a shape with corner points in a Python file.
- The scripts: `tools/blender/v2/marsh_second/`, `marsh_third/` (her new hair and jacket), `reyes/`, `leah/`. They run with Blender's Python module (`bpy`) and numpy.
- **Weak point:** the scripts have fixed paths to my work folder (`/home/user/work`, `/tmp/mm`). You must change these paths before you can run them. There is no `.blend` file for the new models.
- For a small change of colour, it is easier to change the texture inside the `.glb` in Blender.
- `relight` in the script names means: the paint is corrected for the lamp in the room, so that it looks as painted. If you change the light in the room, the faces change too.

### The things in the hall and the closet

`tools/blender/v2/novak_closet/novak_closet.py` makes the camera, the post boxes, the tapes, the recorder, the key board, the breaker box, the broom and the table with the oil. `tools/blender/v2/lived304/lived304.py doorhall` makes the door for other rooms. `tools/blender/v2/american/american.py` makes the stair door, the EXIT signs, the elevator, the extinguisher, the fire alarm box and Novak's old battery lamp (`stairs exit elevator extinguisher alarm battery`), with no fixed paths. They have the same weak point: fixed paths.

### Victor and Novak

They have no body in the game, only a photo.

- Photos: `assets/ui/photos/face_victor.png`, `face_novak.png`. They were taken in the game's own interview room: the head sat in Reyes's place in a copy of the game. Then `tools/pictures/mkfaces.py` cut them.
- Scripts: `tools/blender/v2/victor_novak/`. They use the scripts of Reyes.
- The two 3D heads are not in the repo, because the game doesn't use them. Keiki has them in the project files, folder `redactors-alibi/art-source/`. They can be used for the photo of six people later.

### Photos on the clue cards

They are pictures from inside the game, taken with a second camera and a small lamp, then made grey-blue. The camera places are in `tools/pictures/photos.gd`, the colours in `tools/pictures/mkphotos.py`. Papers and Case 2 photos are drawn by the same Python file.

To take only some of them again, write their names: `ONLY=P-07,P-08` for both scripts. Without it, the Python file makes every photo, the paper and the board again.

The wall map and the head of the Case 2 report are drawn by `tools/pictures/city_hall.py`, the damp shoe marks on the red rug by `tools/pictures/shoe_marks.py`.

### Pictures for Keiki

Take them from the running game at 1920 x 1080. Never show a Blender picture or an AI picture as a game picture. Write on every picture where it comes from.

Without a graphics card:

```bash
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver vulkan --rendering-method forward_plus \
  --audio-driver Dummy --resolution 1920x1080 --script <your script>.gd
```

---

## 7. Not finished, not tested, weak

### Not tested

- The `.exe` on a real Windows computer
- The speed on Keiki's laptop (RTX 4060, 8 GB). Goal: smooth at 1920 x 1080
- The sounds, by ear. They are made in code and nobody has listened to all of them
- A real person with a real mouse. All tests send mouse events by code

### Not finished

- Sterling and Reyes sit still. Only Leah moves (`_live` in `morning_desk_3d.gd`)
- Case 3, 4 and 5 don't exist. F8 shows an early test of the broken glass for Case 3
- The end of Case 1 with the pen (HANDOFF.md, Step 1)

### Weak

- **English only.** Many words stand in the scripts and not in the `.csv` files: story cards, goals, button names, people facts in the case book. Move them first if the game gets a second language
- **`main.gd` knows every screen.** Every new scene makes it longer (over 600 lines now)
- **`private_ledger_modal.gd`, `deduction_board_modal.gd` and `interrogation_hud.gd` are long** (750 to 880 lines), and each of them draws and decides
- **People facts stand in two places:** `people.gd` with the `.csv`, and `StoryBeats.people()`. Change both
- **Right pairs stand in three places:** `linked_ids`, `valid_pairs` and `board_hints.gd`. A check compares them
- **Old labels:** the talks still hold "choices" with old names like "Present: Work Order #304-L". No screen shows them
- **Old words in the docs:** `docs/` and the old handoff still say "Auditor". They are old plans, and the game is right
- **Old words on the desk model** of Case 2: "PRIVATE LEDGER" and "PLAUSIBILITY VALVE" are painted on the 3D model
- **Leah's face and hands** look a little stiffer than Sterling's
- **Only two graphics settings**, High and Low
