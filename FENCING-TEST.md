# Fencing test: Step A of HANDOFF.md

**December 27, 2026:** Keiki said yes to the club ("Build the club"). The bout now has the real calls and lives in `scenes/club/` (start `club_test.tscn` with F6, check it with `tests/test_club_bout.gd`, pack it with `tools/club/make_small_build.sh`). The text below is about the first test.

One plain épée bout to play. Only a test: nothing in the game opens it, and no old file of the game was changed. Keiki has not played it yet, so **don't build a club on it** before Keiki says that it feels right.

## Where it is

- In the branch `club/fencing-hall`, in `scenes/fencing/`, a little newer than here: the referee says "En garde! Prêts? Allez!" now. The first version had its own branch, `test/fencing-bout`. Nothing in it is missing in the club branch.
- Copy of that old branch in Keiki's project files: `redactors-alibi/game-branch/test_fencing-bout_whole-branch.bundle`. It needs commit `cecbced`.
- Small Windows zip (37 MB, only this test): `redactors-alibi/build/TheRedactorsAlibi-Fencing-Test-1-Windows.zip`
- Clip and pictures: `redactors-alibi/pictures/fencing/`

## Start it

- **In Godot 4.8:** open `scenes/fencing/fencing_test.tscn` and press F6.
- **On Windows without Godot:** unpack the zip and start `FencingTest.exe`.
- **Check it:** `godot --headless --path . --script res://tests/test_fencing.gd` (about 20 seconds)
- **Pack it again:** `tools/fencing/make_small_build.sh <godot> <empty folder>`

## What works

- First to 5 touches. Step forward, step back, attack, block. The whole body counts
- Two hits inside 1/25 of a second: both get a point. At 4:4 that doesn't count, and both stay where they are
- **Real attack:** first the arm, then the front foot. **Fake:** only the arm. A block goes past a fake, so who blocks every arm movement loses
- Person A always attacks first. Person B only waits. The screen never says who is who
- T says "Touché". The last page shows how often the player said it and how often not
- V changes between the player's own eyes and a view from the side
- Played by code, 32 bouts each: a good player wins 81 % against A and 78 % against B, random keys win 15 % and 0 %. No simple trick beats both
- 15 of the 16 check files passed with this commit, also `test_fencing`. `test_case_book_and_board` was still running when the work stopped

## What doesn't work yet, or was not tested

- **Not tested:** the .exe on Windows, the speed on Keiki's laptop, the sounds by ear, the feel of a real mouse, and a real person
- Seen from your own eyes, a blade that hits an arm bends too much, like a hook. Place: `fencing_figure.gd`, the line with `0.86`. Try 0.92
- The front foot is harder to see from your own eyes than from the side
- If the player and person B both only wait, it stays 0:0 for 4 minutes, and then a drawn winner is shown (a real rule)

## Files

| File | Does |
|---|---|
| `scenes/fencing/fencing_numbers.gd` | **All numbers:** times, distances, how both people think |
| `scenes/fencing/fencing_bout.gd` | The rules, without pictures |
| `scenes/fencing/fencing_person.gd` | Person A and person B |
| `scenes/fencing/fencing_figure.gd`, `fencing_shapes.gd`, `fencing_mask.gdshader` | The white fencer, made in code |
| `scenes/fencing/fencing_room.gd`, `fencing_board.gd`, `fencing_sounds.gd` | Room, score, sounds |
| `scenes/fencing/fencing_test.gd`, `.tscn` | Keys, camera, pages |
| `tests/test_fencing.gd`, `tests/fencing_players.gd` | The checks and the test players |

In the zip, the same numbers are in `numbers.txt`. They can be changed with Notepad.

Added without being asked, because the bout needs it or it helps to test: step forward (W), the player's own fake (attack, then S at once), the 3-minute clock, the last line of the strip, and `numbers.txt`.

## Next 3 steps

1. **Keiki plays both people** and says: too fast or too slow, which view is better, and can you see the fake in time?
2. Change the numbers after that, and make the bent blade smaller.
3. Only if the bout is fun: ask Keiki about Step D, the small club. If it isn't fun, stop here.
