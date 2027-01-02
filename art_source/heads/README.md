# New faces: what is here and how to build them

Godot doesn't load this folder (`.gdignore` one level up). The game itself holds **Reyes A**.

- `varga_head.glb`: Mr. Varga, head 3 with a real face shape. Parts: Head, hair, Eye_l, Eye_r. Collar, Shirt and Vest are only a test bust. Zero point = head joint, metres. Head 36,272 triangles, hair 24,000. The skin and hair pictures are inside. Since January 2027 the head has four shapes: blink, talk, smile, stern. The club branch uses the older file without them: run `new_head.py` of the club again, and let it carry the shapes too.
- `reyes_B/`: Reyes B. To see him in the game, copy the four files over the ones with the same name in `assets/characters/`, then import. Old Reyes: `git checkout 0bf0cd0 -- assets/characters/char_reyes_1968_v2.glb` and the three `char_reyes_1968_v2_g3_*.png`.
- `how-to-build/`: all that the scripts in `tools/blender/v3_faces/` need.

## Set up on a new computer
The paths are written into the scripts, so use the same ones, or change them all.
1. Python 3.13 with numpy, scipy, scikit-image, pillow and bpy 5.3 (Blender as a Python package).
2. Body data of MakeHuman (CC0, folder `mpfb2`, 69 MB): it is inside the Python package `anny` 0.6.2, under `data/mpfb2`. Put it in `/root/work/mh/x/anny/data/mpfb2/`.
3. `how-to-build/body-tools/*.py` to `/root/work/mh/src/`. `how-to-build/faces/square*` and `long_eye.png` to `/root/work/mh/dh/`. Run `drawn_head.py` once, it writes `plain.npz`.
4. `tools/blender/v3_faces/*.py` and `how-to-build/faces/fit_reyes.npz` to `/root/work/faces/`. The old character files (commit 0bf0cd0) to `/root/work/faces/orig/`.
5. Godot 4.8. `how-to-build/run/` holds the scripts that build, import, take the pictures and run the checks (`looks.gd`: pictures of every look, `film.gd` with `filmrun.sh`: a film, `leah.gd`: Leah in the morning).

## Build
- `reyes2_glb.py A` or `B`: 25 seconds, writes `/tmp/faces/reyes_A.glb` and the pictures in `/tmp/faces/reyesA/`.
- `varga_glb.py`: 20 seconds. `sterling_looks.py` and `leah_looks.py`: her looks, 20 and 5 seconds.
- `gtest.py reyes` or `victor`: the glasses alone and on a plain head.
- `clay.py out.jpg name=head.npz`: the head as grey clay.

Research, sources and pictures: `docs/faces/`.
