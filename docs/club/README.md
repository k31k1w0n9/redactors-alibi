# The fencing club: handoff for another AI

Read `KEIKIS-CHECKLIST.md` first: before the work, and again before Keiki sees a picture. Then `HANDOFF.md` and `CODE-GUIDE.md` in the top folder.

**GitHub:** branch `club/fencing-hall`. It holds the whole game: all new rooms, the club, and since 2 January 2027 also everything of `look/rules-2005` (words of 2005, clue photos, doors, keys, the new hall). Take its newest commit. Nothing is in `main`. Research, pictures and films of the club: `docs/club/`. Where a comment in the code says `look/...md`, the page is in `docs/club/`.

## What Keiki wants (their own words)
- "Build the club". Épée. "Follow the correct fencing rule like using engarde pret allez etc."
- "Be strict on obeying rules and history backgrounds for everything in the future", "do deep research on every area that relates to the topic"
- "A bit no lighting and shadowing like original" (the film of a whole bout). "Original" = their picture 01, `keikis-picture-01.jpg`
- "Varga art style doesn't match the others, too detailed" = everybody is drawn like a comic: big calm areas, no spots, no grain
- "All the characters body do still look a bit stiff" = its own branch, `look/bodies`
- "Research on real fencing gloves and suits now they are too think and chubby" (29 December, after "Too skinny" on the 27th) = a fit body with thin cloth over it: `gloves-and-suits.md`
- "Use this as reference for the glove, copy the combination and layout, like the finger tips and stuff" (2 January, with a photo of a real glove), then "that one distinct glove is a hint right so I want it to look different only", "Only one, on the bench" = **this layout belongs to ONE glove only**, the left-hand glove on Mr. Varga's bench. Hale, the other member and the club have plain old gloves, Sterling has her own after Leon Paul. Never a name on any of them: `gloves-and-suits.md`

- "Fencing points remark should be like a grid table and using V for who wins who and numbers for the lost person", "it won't write tonight when the other page wrote the day of the week (Tuesday)" (2 January) = Mr. Varga's book is a real pool sheet: `score-sheet-research.md`, `picture-17_score-sheet_real-game.jpg`. The empty box of Sterling and Rowe is a quiet hint for Case 3: "Sure if it is not too obvious as a hint"
- "why the equipments in hales cabinet looks fake like cartoon" (2 January) = a thing with nobody in it hangs, lies and bends like an empty thing: `empty-gear.md`, `picture-17_your-locker_real-game.jpg`

## What exists

| Part | Files |
|---|---|
| The visit, Wednesday evening: card, door, hall, Mr. Varga, locker, bout, book, back door | `scenes/club/club_visit.gd`, `club_talk.gd`, `club_way.gd`, `club_book.gd` |
| All words of the club | `data/locale/club_en.csv` |
| The hall and the lockers, real sizes, made in code | `club_hall.gd`, `club_lockers.gd`, `club_parts.gd`, `club_shapes.gd`, `club_gear.gd`, `club_box.gd` (light box, reels, cords) |
| The bout: rules, numbers, how a person fences | `scenes/fencing/fencing_bout.gd`, `fencing_numbers.gd` (speed and all other numbers), `fencing_person.gd` |
| The bout on the screen: view, calls, blade that never looks like a hit when it misses | `scenes/club/club_bout.gd` |
| The bodies | `scenes/fencing/fencing_figure.gd` (Hale, Sterling, the member), `scenes/club/club_referee.gd` (Mr. Varga) |
| Who wears what | `scenes/fencing/fencer_clothes.gd`, models in `scenes/club/people/`, made by `tools/club/people/` (see "The clothes") |
| Light | see below |

**The light comes from one moon outside, 30 degrees high.** Beams, patches, long shadows and the light side of people all use the same direction: `WAY` in `club_patch.gdshaderinc` and in `club_hall.gd`. Change both or none, a check compares them.
- Beams in the air: `club_beam.gdshader`. Patches: `club_patch.gdshaderinc`. Long shadows: `club_shade.gdshaderinc` + `club_shade.gd`. Walls and wood: `club_wall_light.gdshader`. Floor: `club_floor.gdshader`. Strip: `club_strip.gdshader`. People: `people/person_light.gdshaderinc`.
- Locker room: no moon gets in there. One lamp in the alley shines through a small window over the back door (`club_lockers.gd`, `club_beam_small.gdshader`).
- Wood: one colour for everything (`WOOD` in `club_parts.gd`), each wall of the hall has its own share of light (`club_wall_light.gdshader`). Mr. Varga's head: `club_skin.gdshader`, a warm tint for the lit side and another one for the painted shadow.
- How strong each part is: `LOOK` at the top of `club_hall.gd`.
- Why it is made this way, what it costs, numbers beside picture 01: `club-light.md`.

**The clothes are their own layer over the body.** `tools/club/people/py/`:
- `person.py`: the two figures, HALE and STERLING. Their joints go to `scenes/fencing/fencer_rest*.gd`.
- `garment.py`: cuts breeches, jacket and socks, 2 to 12 mm wider than the body. `bcloth.py`: Blender's cloth falls over the body in three poses, first roughly, then with four times as many points and limp cloth. That second fall makes the folds.
- `build.py`, `finish()`: clean hems, no padding. `keep_folds()` takes out the smallest ripples. `folds.py` draws a few more folds by hand, at half their old height.
- `hang.py`, `tidy.py`, `empty_mask.py`, `empty.py`: clothes and a mask with nobody in them, for the locker "M. Hale". `tidy.py` makes the open edges clean: flat sewn cuffs, collar, hem. `people/still_cloth.gdshader` draws them.
- After new clothes, look at the cord from near: it must come out from under the jacket (`CORD_AT` in `fencing_figure.gd`).
- `glove.py`: three kinds of gloves (`old`, `own`, `hint`), the cuff (the sleeve goes into it), and the two empty ones that lie on the bench. `parts(H, kind)` measures where the pieces and seams are; `fencer_cloth.gdshader` draws them (`shoe`, `ribbed`); `old_glove()`, `own_glove()` and `hint_glove()` in `fencer_clothes.gd` have the colours. **The hint glove must stay the only one of its kind** (`tests/test_club_visit.gd` checks it).

## Build and run

Godot 4.8 is enough to play and to change light, numbers and words.

```
godot --headless --path . --import
godot --path .
```

Run the import after every new `class_name`, `.csv`, model or picture. The fastest way to only fence: open `scenes/club/club_test.tscn` and press F6.

**All 20 checks** (`test_*.gd` and `check_scripts_compile.gd` in `tests/`). One after the other, about half an hour:

```
for t in tests/check_scripts_compile.gd tests/test_*.gd; do godot --headless --path . --script res://$t || echo "FAILED: $t"; done
```

For the club alone: `test_fencing`, `test_club_bout`, `test_club_visit`, 3 minutes. `test_club_bout` also checks the light.

**Pictures and films:** `tools/club/pictures/`, its README has every command.

**The people again** (after a new pose, new clothes or a new head): `GODOT=/path/to/godot MAKEHUMAN=/path/to/mpfb2 tools/club/people/make_people.sh`, about 25 minutes on 4 cores, nearly all of it for the falling cloth. What it needs stands at its top. I ran its steps one by one during the work, not the whole file in one go after the last changes. If only the movement between the poses changes, you don't need it.

**The Windows build:** `CODE-GUIDE.md`, part 1.

## What is done
- The whole evening can be played. All 20 checks passed on 2 January 2027 with the gloves of picture 16.
- **Picture 18: the light of picture 16 in every moment of the evening** (3 January 2027, all 20 checks passed). `picture-18_the-evening_before-and-now.jpg`, `picture-18_real-game.jpg`, `picture-18_locker-room_real-game.jpg`. Why and how: `club-light.md`, part 9.
- **Picture 16: three kinds of gloves.** `picture-16_three-gloves.jpg`, `picture-16_real-game.png`. The hint glove has the layout of Keiki's photo (no proof found that gloves had black tips or a ribbed patch in 2005, two colours are proven). Hale and the club: plain and old. Sterling: layout of an old Leon Paul glove, year not proven. How much of her set can be Leon Paul: `fencer-head-to-toe.md`, part 11.
- **No glove in the locker "M. Hale" any more.** It has the name card, a white jacket and the mask, and the line by hand is "My name. Not my locker."
- **Picture 14: thin clothes over a fit body, slim gloves.** Beside picture 01: `picture-14_beside_picture-01.jpg`, from near: `picture-14_gloves-and-suits.jpg`. What was researched and measured: `gloves-and-suits.md`.
- The gear follows the American rules of September 2005, head to toe: `fencer-head-to-toe.md`. The calls and hand signs: `fencing-rules.md`.
- Picture 13 has the new light, still with the thick clothes. Beside picture 01: `picture-13_beside_picture-01.jpg`. In motion: `film_one-attack_10-seconds.mp4`.
- `film_whole-bout_light-of-picture-12.mp4` is a little older: its floor light is still too orange, and the bodies are the old ones.

## What waits on Keiki
- The light is settled. Keiki, 3 January 2027: "Yes, use this light" (picture 16, for the whole club evening). Built on 3 January: `club-light.md`, part 9.
- New in that round, Keiki can say no: the small window over the back door, and a wooden back door (it was blue steel).

## What comes next
1. `look/rules-2005` is joined (Keiki, 2 January: "Yes, merge it"). `look/bodies` (movement, clothes) and `look/faces` come in later, together with the new heads: joined today they bring the old faces back. I tried both on my own computer: the only real conflicts are the models of the people and `tools/club/pose_out.gd` (see below). Then run `make_people.sh` once, because folds and shadows in the folds are made for each pose. **Important:** the models in `scenes/club/people/` changed on both branches, so Git will stop there: take any side, the script makes them new. Keep `tools/club/pose_out.gd` of THIS branch and add their line `fig._motion.life = 0.0` to it: the old file wrote the attack without the front foot, and `look/bodies` made its models with that.
2. Done on 3 January 2027: all 29 views of the evening have the light of picture 16.
3. The two small signs on the locker cards (Rowe: a ticket hole, Renn: green computer paper) are built, but no zip has them yet.
4. All 20 checks, a new film of the whole bout, a new Windows zip for Keiki.
5. Later: ask Keiki which of the 5 ideas at the end of `club-gear-plan.md` they want. Don't build them before.

## Known limits, and what nobody tested
- **Speed:** never measured on Keiki's laptop (RTX 4060). F3 shows FPS, F5 changes High and Low. The club is drawn 1.5 times finer on High, that is about twice the work. One picture has about 3.4 million triangles. Beams and long shadows cost only 1 to 2 of 100 here, but I drew without a graphics card.
- **The .exe** was never started on Windows by me. **Sounds** were never heard, only checked in code.
- How busy: 6.5 in picture 14. The goal for rooms is 4.8, picture 01 itself has 7.0.
- The bodies on this branch still move the old, stiffer way.
- No proof found for some small things (list: `fencer-head-to-toe.md`, part 4). Tell Keiki, don't guess.
- `club_shaft.gdshader` is not used any more. Not deleted, because Keiki decides about deleting.

## Please don't change
- The story year is 2005, in America. The year, a real brand or a real logo is never shown.
- Hale's face is never shown, Hale is never "he" or "she". Sterling keeps her mask on while she fences. Nothing may tell who the other member is.
- The glove on Mr. Varga's bench is a LEFT-hand glove, and the only one that looks like this. It is a clue (Case 3: a stranger wears it, and the bench is empty). No second one anywhere. Losing the bout never stops the story.
- One light box: red = you hit, green = Sterling hits. A miss never looks like a hit. A point on the guard doesn't count.
- The numbers of the bout (`fencing_numbers.gd`), until Keiki says how it feels.

## What I learned
- Look at every picture beside picture 01, in black and white too, and at 5 times the size. Most of Keiki's points can be seen there first.
- Before a picture, look at `picture_quality.cfg` in the game's user folder. It must say `low=false`. A check can change it, and then you judge the wrong picture.
- Real fog in Godot flickers and leaves trails behind fast fencers. The beams here are worked out exactly, so nothing flickers.
- The folds and the soft dark in them belong to a pose. A new pose without new folds looks dirty.
- The free head from Mint.gg is out: its download was blocked twice. Don't try it again. Ask Keiki before any other download.

## Rules for this work
- Commits: author and committer are Keiki, no other name in the message, no "Co-authored-by". No push to `main`, no merge, nothing deleted, before Keiki asks.
- Install nothing from skills.sh. No model or picture from others, except CC0 with Keiki's yes.
