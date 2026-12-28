# Pictures and films of the club

These scripts play the real game and save what it draws. Run them from anywhere. They need Godot 4.8 (`GODOT=/path/to/godot`), `xvfb-run`, the software driver Mesa lavapipe, and `ffmpeg` for films. With a real graphics card set `WINDOW=1`, then you need no `xvfb-run`.

**First look at the quality switch.** The file `picture_quality.cfg` in the game's user folder must say `low=false`, or everything is drawn in Low. `tests/test_title_page.gd` can change it.

| Script | What you get |
|---|---|
| `evening.sh <folder>` | About 30 pictures of the whole visit, from the card to the way back |
| `film.sh <folder> 5 good 0 10.05 2 game 0.36` | The 10 seconds with one attack. With `0 70` in place of `0 10.05`: the whole bout |
| `one_moment.sh <folder>` | The game stops in the moment of picture 13 and stays open for orders |
| `order.sh <folder> 'orders'` | One order a line. Then the pictures lie in the folder |

Orders: `home` (the game's own view), `shot name`, `look x y angle` (a close-up from the same place), `low 0` or `low 1`, `quit`, and one number of a shader, drawn again in 2 or 3 seconds: `floor`, `boards`, `strip`, `wall`, `wood`, `beam`, `people`, for example `boards patch_cool 0.5`. `eval` runs one line of GDScript with `c` (the visit), `b` (the bout), `root` and `cam`.

How to look at a picture: always beside Keiki's picture 01, in colour and in black and white, at normal size and at 5 times the size.
