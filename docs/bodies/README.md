# Bodies: how everybody moves

Read `KEIKIS-CHECKLIST.md` first: before the work, and again before Keiki sees a picture.

**GitHub:** branch `look/bodies`. It starts from commit `bfb5fcd` of the club branch (the club before its new light), so everything the club had until then is inside. Nothing is in `main`. Pictures, film and research: `docs/bodies/` on the branch.

## What Keiki wants (their own words)
- "All the characters body do still look a bit stiff research on human biology and structure of 3d human modeling like the points of each limbs movement"
- After a test with Hale and Reyes: "Yes, everybody"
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
- New models: `char_reyes_1968_v3.glb`, `char_marsh_office_v2.glb` (Sterling), `char_leah_1968_v2.glb`. The old files are still there. Only joints and weights are new, no point of a face or a jacket moved.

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

I ran all three from this folder: they give exactly the files in the game.

**Make the clothes of the fencers again** (after every change of a guard, attack or rest pose, or the folds don't fit): `GODOT=/path/to/godot MAKEHUMAN=/path/to/mpfb2 tools/club/people/make_people.sh` from the top folder, 6 to 8 minutes. What it needs stands at the top of that file. I ran only its steps for the two fencers this time, not the ones for hair and Mr. Varga.

**Look at the movement:** `tools/pictures/film/film.sh` makes pictures of one moment (its first lines say how). With `PIC=none` it writes down every joint in some seconds, without a picture.

**Checks:** `godot --headless --path . --script res://tests/test_bodies.gd`, 11 checks in 4 seconds. All others: see `CODE-GUIDE.md`, part 1.

## What waits on Keiki
Asked on 28 December, 9:52 PM: does anybody still look stiff? No answer yet. If yes: ask who and where, and work on that person first.

## What comes next
1. After Keiki's yes: join `look/bodies` with `club/fencing-hall` (its new light, commit `0de7a66`). Git joins them without a conflict on paper. I have not run the joined game.
2. After joining, run `make_people.sh` once. Folds and the light in the folds are made for the pose.
3. When the faces branch comes in: run `give_joints.py reyes` again, or the old face comes back.
4. Then all checks, and a new film of a whole bout.

## The second door in the film
Keiki asked: "From video why when open the door, therers a second door behind it". It was a mistake in the film, not in the game. The film script put Leah's room into the place where the room of the title page still stood (both at `WORLD_AT`, 120 m to the side). So the shut door of the title page (`TitleDesk3D`, node `OfficeDoor/DoorLeaf304`) showed behind the open one. The room also looked too bright, because it had all lamps twice. In the game itself the title page is gone by then: one door, and the hall behind it. Proof: `docs/bodies/check_second-door_film-and-game.jpg`. The script on the branch hides the other room now. The film is not made again yet.

## Known limits
- In the game's own view of the bout the fencers are small. You see the back, the free arm and the easy stand, but not breath or fingers.
- Reyes lies behind the glass, so his stillness is hard to see.
- Mr. Varga's hands have no finger joints. His open hand in the halt sign is flat.
- The person behind the glass runs off in 0.7 seconds when you come close. At that speed the steps are too quick to be right, but the glass blurs them.
- Speed: 0.27 ms for both fencers and under 0.1 ms for every other person in one picture, measured on a cloud computer. Not tested on a laptop, and the .exe not on Windows.
- `prop_leah_legs.glb`, `char_reyes_1968_v2.glb`, `char_marsh_office.glb` and `char_leah_1968.glb` look unused, but the joint tool needs them. Don't delete them.

## What I learned
- A body looks alive when its parts start one after the other, not when it moves more.
- People who lie don't fidget more. They get still. Sources: `docs/bodies/body-movement.md`.
- A knee is a hinge. If thigh and shin get their direction from different things, the shin twists and the trousers tear (`_check_the_knees`).
- In GDScript the point lists of a mesh are shared: `duplicate()` before you bend a shoe.

## Rules for this work
- Commits: author and committer are Keiki, no other name in the message. No push to `main`, nothing deleted, before Keiki asks.
- No download of a free model or movement data before Keiki says yes.
