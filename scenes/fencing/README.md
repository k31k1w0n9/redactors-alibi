# Fencing test: one plain épée bout

This is Step A of HANDOFF.md. It is only a test. Nothing in the game opens it, and it changes no other file.

**Start it:** open `scenes/fencing/fencing_test.tscn` in Godot and press F6.

| File | Does |
|---|---|
| `fencing_numbers.gd` | **All numbers:** times, distances, and how both people think |
| `fencing_bout.gd` | The rules, without pictures: who moves, who hits, who has how many touches |
| `fencing_person.gd` | Person A (always attacks first) and person B (only waits) |
| `fencing_figure.gd`, `fencing_shapes.gd`, `fencing_mask.gdshader` | The white fencer, made in code |
| `fencer_motion.gd` | What makes the body look alive: breath, weight on one leg, and what comes a little later than the rest. Every person has an own line in `WAYS`. After a new pose (`GUARD_BACK`, `ATTACK_BACK`, `EASY_BACK` in `fencing_figure.gd`) run `tools/club/people/make_people.sh` again, or the folds don't fit |
| `fencing_room.gd` | The grey room and the strip |
| `fencing_board.gd` | The score with the two lamps |
| `fencing_sounds.gd` | All sounds, made in code |
| `fencing_test.gd`, `.tscn` | Keys, camera and pages |

**Real attack:** first the arm, then the front foot. **Fake:** only the arm.

**Check it:** `godot --headless --path . --script res://tests/test_fencing.gd` (about 20 seconds). It plays many bouts with a good, a random and some one-trick players.

**Small Windows build:** `tools/fencing/make_small_build.sh <godot> <folder>` packs only this test. The numbers are in `numbers.txt` beside the .exe, so they can be changed without Godot.

**The rules** come from the USA Fencing Rules (October 2026): the whole body counts, two hits inside 1/25 of a second both count, at 4:4 a double hit doesn't count and both stay where they are (t.38), behind the last line with both feet is a touch (t.34).
