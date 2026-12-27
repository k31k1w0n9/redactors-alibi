# The Redactor's Alibi — Case 1 Vertical Slice (Godot 4.8 `Forward+` 3D)

Playable **Godot 4.8 (`Forward+`)** vertical slice for **Case 1: Office 304 ("The Quiet Filing")** in our **Slate-Blue & Vivid Crimson Fluted Privacy Glass** art direction.

> **New here? Read these three files in this order:** [HANDOFF.md](HANDOFF.md) (what to do and the rules), [CODE-GUIDE.md](CODE-GUIDE.md) (how the code works, all checks, traps), [STORY.md](STORY.md) (the whole secret story, never show it to test players). [HANDOFF_TO_CLAUDE.md](HANDOFF_TO_CLAUDE.md) is old. Only its "12 Technical Gotchas" still count.

## Provenance & Originality Notice
All shipped `.glb` assets under `res://assets/` and textures under `res://assets/environment/textures/` derive exclusively from **100% CC0 1.0 Universal (Public Domain)** sources (**Poly Haven** `1k` glTF models & PBR textures + **MPFB v2.0.18** / MakeHuman CC0 `01`-series/Toigo rigged characters) or original project-built **Blender 4.2.23 LTS** / procedural assets (zero CC-BY/NC/proprietary assets, zero AI-generated 3D meshes). See [ASSETS_LICENSES.md](ASSETS_LICENSES.md) for the full provenance log.

## Opening & Running in Godot 4.8
1. Clone this repository to a local folder.
2. Open **Godot 4.8** (`Forward+`), click **Import**, and select `project.godot`.
3. Wait once for Godot to regenerate `.godot/` and import assets (15–45 seconds).
4. Press **F5** to play.

## The title page
The game opens on your own desk at night, with a typed page: **Nobody started the game.**, **Settings**, **Nobody quit.**, and **Nobody continued.** when there is a saved game. Mouse, or the arrow keys and **`Enter`**. Every line is true when you read it. The black pen draws over the whole line you choose, and then it was never true. It is the rule of the whole game: what you black out never happened. In the texts, the part for the pen stands in `[ ]`.
- **Settings** has sound, picture quality, full screen and clearer glass. The menu in the game shows the same rows (`settings_rows.gd`).
- **Title page** in the menu of the game saves first. The intro is not a game yet, so nothing is saved there.
- A saved game that does not open says so on a paper slip. **Nobody started a new game.** still works.

## The first minute
A new game starts with one page and a pen. Hold the left mouse button and draw over a line: the ink follows, and what the line said stops being true. It takes about half a minute. Then two lines in the dark, in your own handwriting, say what the pen does.
- There is no help text on purpose. The pen rests on the start of the line, and after 4 quiet seconds it shows the way in the air.
- **`Esc`** opens the menu the first time. Once you have seen the scene, **`Esc`** skips it.
- The game keeps the date and time of your very first black line (`first_line_at`, in the save and in `user://progress.cfg`). It keeps nothing else about you or your computer.

## Your desk
Seven months later, at your own desk: Wednesday, 07:04. This scene has to answer three questions.
1. **What is my job?** Put on your badge ("M. Hale, 2217", Investigator, Department of Investigation, City Hall). The board with people says who you are: you check police cases and city money, you may enter every city office, city workers must answer you, and your boss is the city's Review Board, not the police. Then a baker asks for your help: read a small police report and look at its photo. The report says that the window was shut. The photo shows it open. **`1`** = True, **`2`** = False. A wrong answer costs nothing. After the stamp, a slip says that the police must open the case again.
2. **Why Victor?** The police were in Office 304 from 06:49 to 07:12. Then Novak calls you: they stayed 23 minutes, please check it. At 07:35 their report is on your desk, already closed. It shows the pill bottle before anybody says "sleeping pills", and Leah gives one plain reason to doubt it.
3. **What about the pen?** You black out names in reports, that is part of your job. But this pen lies here, empty since that night. Victor's own note says that something is missing from his papers.

**`E`** or a click does the rest. All words are in `data/locale/opening_en.csv`.
- **`Esc`** opens the menu the first time. Once you have seen the scene, **`Esc`** skips it. **Restart Case 1** in the menu starts here.
- Three hands, and the player can tell them apart: typed = somebody else, slanted handwriting on the screen = what you think, straight pencil = Victor.
- After the first minute, nobody names that room or that day again, or says what the page was. Keep it that way.
- The department has no head, and nobody asks why. Keep that too: `test_texts.gd` looks for it.

## The board with people
Everybody new stops the game for a moment: the photo comes close, is pinned to the board and gets red strings to the people they know. The paper on the right says the name, the job and one thing to remember (`scenes/ui/people_board.gd`, `data/people.gd`).
- At your desk: you, Novak and Victor together after the call, Leah, Sterling. Reyes comes when you question him for the first time.
- **`E`**, a click or **`Esc`** goes on. The first press finishes the moving photo, the second one closes the board. After that, everybody hangs in the case book, tab **People** (**`P`**). Both use `people_web.gd`.
- Who hangs here is only a list (`people_met` in the save). Take a name out, and the photo and its strings are gone without a trace.
- No photo and no string goes up from Sterling, nobody names a head of your own department, and Leah is only "your assistant". Keep it that way.

## The key lines
In Case 1, each key is shown once, right when you need it: walk, look closer, case book, blank, board, string (`scenes/ui/key_tips.gd`). A line goes away when you use the key and never comes back (`known_keys` in `user://progress.cfg`). A key that you already used is never shown.
- They are drawn in typed letters, like Leah's notes. That is on purpose: do not type other things in these letters, and do not write these lines by hand.
- When you stand at Victor's desk for the first time, Hale thinks once: "My pen can open a door. It can't bring back the dead." It is the most important rule of the pen.
- On Victor's desk, a list looks out of the folder. You can look at it with **`E`**, and Hale only thinks "Not now." It is no clue: no string, no hint, and the case book never speaks about it.

## Controls
- **`WASD` / Arrow Keys** + **Mouse Look**: First-person free-walk across Office 304, East Corridor, Utility Closet 302, and Office 305.
- **`E` / Left Click**: Inspect aimed clue hotspot (`P-01`..`P-08`, unguided — zero glowing outlines).
- **`B`**: Open **Your board**: every clue is a pinned photo. Drag from one photo to another to join them with a red string, a click on the string cuts it. Strings are checked in threes: a paper slip says how many of the 3 are wrong, never which one. When all 3 are right they stay, and the case book gets their hints.
- **`Tab` / `L`**: Open the **case book** where you left it. Tabs: Clues, People, then one question per spread with blanks to fill in. `PageUp` / `PageDown` turn the page.
- **`T`** / **`P`**: Open the case book at **Clues** or **People**. The same key closes it.
- **Right click** on a photo of a clue or a person: look at it from close up.
- **`I`**: Switch to **3D Glass Interrogation Bay** (Reyes Warm-Up, Sterling 3-Beat, Thu `08:05` Ambush). Your clues lie on the table as photos: click two that show a lie. In Case 2, pick one paper from each of the three rows.
- **`F8`**: Toggle Case 3 Fourth-Wall **Breach Glass** overlay preview.
- **`Esc`**: Pop active modal, return from Glass Bay, or release/recapture cursor.

## Directory Map
- `project.godot` — Godot 4.8 `Forward+`, `SMAA 1x`, `1920x1080` `canvas_items`/`expand`, `BureauTheme`, autoloads, `InputMap`.
- `autoload/` — `case_state.gd` (signals, integrity, clues, batch locks, bait tags), `screen_stack.gd` (modal focus trapping).
- `data/` — `clue_resource.gd`, `ledger_batch_resource.gd`, `dialogue_runner.gd` (with `validate_graph()`), `case1_database.gd`, `locale/case1_en.csv`, `locale/opening_en.csv` (the words of the first minute, your desk and the key lines).
- `fx/` — `fluted_glass_3d.gdshader` (`spatial`, 8 uniforms), `fluted_glass_ui.gdshader` (`canvas_item`, 10 uniforms), `film_grain.gdshader` (`canvas_item`, 3 uniforms), `blue_red_grade_lut.res` (`16×16×16` RGBA8 `ImageTexture3D` colour-grading LUT).
- `assets/` — 15 exported Blender 4.2.23 LTS `.glb` models (`13` props + `2` MPFB2 53-bone rigged characters) and `8` Poly Haven `1k` architectural PBR texture sets (`assets/environment/textures/`).
- `art_source/blend/` — All 15 editable Blender 4.2 `.blend` source files (ignored by Godot via `art_source/.gdignore`), plus `art_source/asset_stats.json` and earlier Blender reference renders in `art_source/renders/`.
- `docs/` — Real Godot 4.8 `Forward+` Step 1 baseline screenshots (`step1_baseline_*.png`), the reproducible capture script (`capture_step1_baselines.gd`), and the full Case 1 blueprint (`case1_office_304_blueprint.md`).
- `tools/pictures/` — `city_hall.py` draws the wall map and the head of the report in Case 2, and puts both into their models. `photos.gd`, `mkphotos.py` and `mkfaces.py` make the photos on the clue cards and of the people.
- `tools/play/play_both_cases.gd` — plays the whole game by itself with real keys and clicks, see CODE-GUIDE.md.
- `tools/blender/` — Reproducible headless Blender & texture fetch scripts (`fetch_polyhaven_assets.py`, `fetch_polyhaven_textures.py`, `blender_common.py`, `build_office304_props.py`, `build_characters_1968.py`, `render_asset_showcases.py`).
- `scenes/world/` — `first_minute_3d.gd` (the corridor, the door and Room 303), `morning_desk_3d.gd` (your desk and Leah), `title_desk_3d.gd` (the same desk at night), `desk_paper_3d.gd` (badge, reports, photos, notes and list as things in the room), `clue_interactable_3d.gd`, `office_304_builder.gd`, `interrogation_bay_3d.gd`, `player_controller.gd`.
- `scenes/ui/` — `title_screen.gd` and `title_page.gd` (the title), `settings_rows.gd` (settings for the title and the menu), `first_minute.gd` (the opening scene, step by step), `first_minute_page.gd` (the page and the ink), `stroke_letters.gd` (typed letters and handwriting), `hand_ink.gd` and `hand_line.gd` (handwriting that writes itself, as one shape), `morning_desk.gd` (the badge, the reports, the phone, Leah), `key_tips.gd` and `typed_slip.gd` (the key lines), `desk_paper.gd` (what stands on the badge, the reports, the notes and the list), `hud_controller.gd`, `clue_inspect_modal.gd` (a clue or a person from close up), `clue_card.gd` (a clue as a small photo), `deduction_board_modal.gd`, `people_board.gd` and `people_web.gd` (people and their strings), `private_ledger_modal.gd` (the case book with its tabs), `interrogation_hud.gd`. `audit_terminal_modal.gd` is the old clue list. Nothing uses it now.
- `tests/` — Headless verification suite (`check_scripts_compile.gd`, `compile_shaders.gd`, `test_glb_assets.gd`, `test_case1_logic.gd`, `test_ui_layout.gd`).
- `HANDOFF.md`, `CODE-GUIDE.md`, `STORY.md` — for whoever builds the game next. `HANDOFF_TO_CLAUDE.md` is old, only its 12 Technical Gotchas still count.
- `ASSETS_LICENSES.md` — Complete CC0 1.0 Universal provenance log.

## What Was Left Out of Git (and Where to Re-Download / Rebuild It)
To keep the repository clean, portable, and secret-free, the following directories and files are excluded via `.gitignore`:

| Excluded Path | Why Excluded | How to Re-Download or Regenerate |
|---|---|---|
| `.godot/` | Auto-generated Godot 4.8 import cache (~175 MB) | Rebuilt automatically when opening `project.godot` in Godot 4.8 or running `godot --headless --path . --import`. |
| `art_source/third_party/polyhaven/` | Raw CC0 1.0 Poly Haven `1k` glTF prop archives (~250 MB) | Run `python3 tools/blender/fetch_polyhaven_assets.py` (downloads from [polyhaven.com/models](https://polyhaven.com/models), CC0 1.0). Architectural textures are already committed in `assets/environment/textures/` (or re-fetch via `python3 tools/blender/fetch_polyhaven_textures.py` from [polyhaven.com/textures](https://polyhaven.com/textures)). |
| `art_source/third_party/mpfb_assets/` | Raw MakeHuman CC0 1.0 character asset packs (~580 MB) | Download the 8 CC0 packs (`makehuman_system_assets_cc0.zip`, `suits01_cc0.zip`, `shirts01_cc0.zip`, `pants01_cc0.zip`, `shoes01_cc0.zip`, `hair01_cc0.zip`, `glasses01_cc0.zip`, `eyebrows01_cc0.zip`) from the [MakeHuman Community Asset Packs Index](https://static.makehumancommunity.org/assets/assetpacks/index.html) and install [MPFB v2.0.18](https://extensions.blender.org/add-ons/mpfb/) in Blender 4.2 LTS. |
| `art_source/third_party/tinted_tex/` | Intermediate color-graded/procedural PNG cache (`skin_micro_normal.png`, `p08_grounds_plan_blueprint.png`, graded prop diffs) | Automatically regenerated when running `tools/blender/build_office304_props.py` and `tools/blender/build_characters_1968.py` in Blender 4.2 LTS. All final textures are already embedded inside `assets/**/*.glb`. |
| `art_source/blend/*.blend1` | Blender auto-backup duplicates (~49 MB) | Not needed; all 15 current `.blend` files are committed in `art_source/blend/`. |
| `.env*`, `*secret*`, `*token*`, `*.pem`, `*.key`, `credentials.json`, `_tmp_*` | Credentials, keys, and local temporary files | Never committed. |

*(No files in the committed repository exceed GitHub's 100 MB file size limit; the largest tracked file is `assets/characters/char_marsh_1968.glb` at ~45 MiB / 47.2 MB.)*

## Headless Verification
```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/check_scripts_compile.gd
godot --headless --path . --script res://tests/compile_shaders.gd
godot --headless --path . --script res://tests/test_glb_assets.gd
godot --headless --path . --script res://tests/test_case1_logic.gd
godot --headless --path . --script res://tests/test_ui_layout.gd
godot --headless --path . --script res://tests/test_first_minute.gd
godot --headless --path . --script res://tests/test_morning_desk.gd
godot --headless --path . --script res://tests/test_title_page.gd
godot --headless --path . --script res://tests/test_people_board.gd
godot --headless --path . --script res://tests/test_case_book_and_board.gd
godot --headless --path . --script res://tests/test_questioning.gd
godot --headless --path . --script res://tests/test_core_loop_fixes.gd
godot --headless --path . --script res://tests/test_gameplay_systems.gd
godot --headless --path . --script res://tests/test_texts.gd
godot --headless --path . --script res://tests/test_text_size.gd
godot --headless --path . --fixed-fps 60 --quit-after 30
```
`test_texts.gd` reads every text of the game. It knows which facts each text must hold and every time that may appear, so change its lists together with the story. `test_text_size.gd` measures every text on every screen: nothing may be smaller than 18 px at 1920x1080.
