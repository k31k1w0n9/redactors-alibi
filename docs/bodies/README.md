# Bodies: how everybody moves

Read `KEIKIS-CHECKLIST.md` first: before the work, and again before Keiki sees a picture.

**GitHub:** branch `look/bodies`. It starts from commit `bfb5fcd` of the club branch (the club before its new light), so everything the club had until then is inside. Nothing is in `main`. Pictures, film and research: `docs/bodies/` on the branch.

## What Keiki wants (their own words)
- "All the characters body do still look a bit stiff research on human biology and structure of 3d human modeling like the points of each limbs movement"
- After a test with Hale and Reyes: "Yes, everybody"
- 29 December: "read blender guide and watch blenders tutorial on how to render better characters and with layers like separate clothes with body and how to improve face/facial expressions and other important and related tutorials before start working and refining". With a line-up picture of the people: "Yes, only a reference"
- Tools: "Use both" (Blender and Godot)
- "Be strict on obeying rules and history backgrounds" and "do deep research on every area"

So: real joints first, then the movement. Small natural movement, never nervous. Every person in an own way.

## What is done

| Person | Now | Code |
|---|---|---|
| Hale, Sterling and the club member, fencing | curved back, one shoulder lower, hips, chest and head one after the other, they stand easy between touches | `scenes/fencing/fencing_figure.gd`, `fencer_motion.gd` |
| Mr. Varga | breath, weight, he sits up from the hips. His signs are the same | `scenes/club/club_referee.gd` |
| Reyes and Sterling at the desk | soft fingers, one hand talks. Lying = very still, short breath. Caught = shoulders up, hands pull back, calm again after some seconds | `scenes/world/seated_body.gd` |
| Leah | real steps, weight on one leg, hands hold the book | `scenes/world/standing_body.gd` |
| The person behind the glass of Office 304 | walks and turns with real steps | `standing_body.gd`, `office_304_builder.gd` |

- `scenes/world/living_body.gd`: what they all share (breath, back, shoulders, arms, eyes before head). `soft_hand.gd`: the fingers. `soft_follow.gd`: a number that follows another one softly.
- **To change how one person moves:** the table `WAYS` at the top of `seated_body.gd`, `standing_body.gd` or `fencer_motion.gd`. `BREATH` and `CHANGE` in `club_referee.gd`.
- The rules of the bout (`fencing_bout.gd`, `fencing_numbers.gd`) are not changed. The hit comes at the same moment as before.
- In the game now: `char_leah_1968_v3.glb`, `char_reyes_1968_v4.glb`, `char_marsh_office_v3.glb` (Sterling). One number lower = the same person before the new clothes, and the tools need these files too.

## Clothes as their own layer (January 2027)
Before, Leah's clothes were one lump, and Reyes's shirt, tie and jacket were painted on one shape. Now every piece is its own, over the body, like in real life:

| Person | Pieces |
|---|---|
| Leah | `LeahBlouse` (collar with a stand, button strip, small buttons), `LeahCardigan` (knit), `LeahRibs` (bands at neck, hem, front, cuffs), `LeahSkirt` (pleats) |
| Reyes | `ReyesShirt` (collar, cuffs 1.3 cm longer than the jacket), `ReyesTie` (knot and blade), `ReyesJacket` (collar, folded lapels with a notch, pocket, sleeve buttons, left front over right) |
| Sterling | `MarshShirt` (open collar over the jacket, cuffs), `MarshCoat` (lapels, right front over left, turned cuffs, buttons), `MarshTrim` (the black satin edge), `MarshChest` (a little skin at the bottom of the opening) |

- How: the body is MakeHuman's (CC0). Reyes's body was found again from his visible skin, 1.2 mm exact. The cloth falls over the body in Blender while the arms go to their place, so the folds come from the pose. Then the pieces are cut, get thickness, a soft shade and three tones of colour on the points, and a very light picture of knit, rib, cotton or wool.
- Heads, hair, hands, glasses, tie clip and pin are the same as before. Only skin under the clothes is gone, and two painted lines on Sterling's neck that her old collar had hidden.
- Leah stands upright now (`"upright"` in `standing_body.gd`): her model stood a little bowed.
- The glowing powder sticks to `MarshCoat`, `MarshShirt` and `MarshHand_l` (`interrogation_bay_3d.gd`). A new check in `test_questioning_rooms.gd` watches that.
- What I read before the work, 10 rules, and every source: `blender-research.md` in this folder. I can only read, so the tutorials were read as text, not watched.
- Before and new, beside Keiki's line-up: `check_people-close_before-and-new.jpg`.

## Build and run

**Only play or change numbers:** Godot 4.8 is enough.

```
godot --headless --path . --import
godot --path .
```

Run the import after every new file with a `class_name` and every new model.

**Make the models with joints again** (after a new head, for example). Needs Python 3 with numpy and scipy, and Blender as a Python package (`bpy`) for `python3.13`. From `tools/blender/bodies/`, about 10 seconds each:

```
A=../../../assets
python3 give_joints.py reyes $A/characters/char_reyes_1968_v2.glb $A/characters/char_reyes_1968_v3.glb
python3 give_joints.py sterling $A/characters/char_marsh_office.glb $A/characters/char_marsh_office_v2.glb
python3 give_joints.py leah $A/characters/char_leah_1968.glb $A/characters/char_leah_1968_v2.glb $A/environment/props/prop_leah_legs.glb
```

Then the clothes, about 2 minutes for all three people, and after that the import of Godot:

```
MAKEHUMAN=/path/to/mpfb2 tools/blender/bodies/clothes/make_clothes.sh
```

I ran it from this folder: it gives exactly the files in the game.

**Make the clothes of the fencers again** (after every change of a guard, attack or rest pose, or the folds don't fit): `GODOT=/path/to/godot MAKEHUMAN=/path/to/mpfb2 tools/club/people/make_people.sh` from the top folder, 6 to 8 minutes. What it needs stands at the top of that file. I ran only its steps for the two fencers this time, not the ones for hair and Mr. Varga.

**Look at the movement:** `tools/pictures/film/film.sh` makes pictures of one moment (its first lines say how). With `PIC=none` it writes down every joint in some seconds, without a picture.

**Checks:** `godot --headless --path . --script res://tests/test_bodies.gd`, 12 checks in 7 seconds. All others: see `CODE-GUIDE.md`, part 1.

## What waits on Keiki
Asked on 28 December, 9:52 PM: does anybody still look stiff? No answer yet. If yes: ask who and where, and work on that person first.

## What comes next
1. After Keiki's yes: join `look/bodies` with `club/fencing-hall` (its new light, commit `0de7a66`). Git joins them without a conflict on paper. I have not run the joined game.
2. After joining, run `make_people.sh` once. Folds and the light in the folds are made for the pose.
3. When the faces branch comes in: run `give_joints.py reyes` and then `make_clothes.sh reyes` again, or the old face comes back. The same for every new head.
   I tried it in a test folder with the heads of `look/faces` at `9a7d080`: both tools run, and all new looks of the faces are kept (Reyes 8, Sterling 8, Leah 4). Git joins the two branches without a conflict on paper. The joined game itself is not run yet.
   In the joined game `GLB_REYES` must be `char_reyes_1968_v4.glb`, `GLB_MARSH` `char_marsh_office_v3.glb`, and Leah `char_leah_1968_v3.glb`.
4. Then all checks, and a new film of a whole bout.

## The second door in the film
Keiki asked: "From video why when open the door, therers a second door behind it". It was a mistake in the film, not in the game. The film script put Leah's room into the place where the room of the title page still stood (both at `WORLD_AT`, 120 m to the side). So the shut door of the title page (`TitleDesk3D`, node `OfficeDoor/DoorLeaf304`) showed behind the open one. The room also looked too bright, because it had all lamps twice. In the game itself the title page is gone by then: one door, and the hall behind it. Proof: `docs/bodies/check_second-door_film-and-game.jpg`. The script on the branch hides the other room now. The film is not made again yet.

## Known limits
- In the game's own view of the bout the fencers are small. You see the back, the free arm and the easy stand, but not breath or fingers.
- Reyes lies behind the glass, so his stillness is hard to see.
- Mr. Varga's hands have no finger joints. His open hand in the halt sign is flat.
- The person behind the glass runs off in 0.7 seconds when you come close. At that speed the steps are too quick to be right, but the glass blurs them.
- Speed: 0.27 ms for both fencers and under 0.1 ms for every other person in one picture, measured on a cloud computer. Not tested on a laptop, and the .exe not on Windows.
- `prop_leah_legs.glb`, `char_reyes_1968_v2.glb`, `char_reyes_1968_v3.glb`, `char_marsh_office.glb`, `char_marsh_office_v2.glb`, `char_leah_1968.glb` and `char_leah_1968_v2.glb` look unused, but the joint and clothes tools need them. Don't delete them.
- From the side the faces and the hair of Reyes and Sterling still break, because they were painted for one camera. That is work for the faces branch. In the game you never see them from the side.
- One person has about 50,000 more triangles of cloth at most. Not tested on a laptop.

## What I learned
- A body looks alive when its parts start one after the other, not when it moves more.
- People who lie don't fidget more. They get still. Sources: `docs/bodies/body-movement.md`.
- A knee is a hinge. If thigh and shin get their direction from different things, the shin twists and the trousers tear (`_check_the_knees`).
- A name must be in a model only once. The empty place of the old `MarshCoat` took the name, and the powder fell off the new sleeve without any error.
- Cloth looks like cloth when it has an edge with thickness, a seam, and big calm folds only where something bends. Many small folds look like silk.
- In GDScript the point lists of a mesh are shared: `duplicate()` before you bend a shoe.

## Rules for this work
- Commits: author and committer are Keiki, no other name in the message. No push to `main`, nothing deleted, before Keiki asks.
- No download of a free model or movement data before Keiki says yes.
