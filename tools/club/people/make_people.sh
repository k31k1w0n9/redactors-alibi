#!/bin/bash
# Makes the people of the fencing club: two bodies (Hale, and Sterling who is also the other member), the clothes that fall over them, hair, masks, shoes and gloves, and Mr. Varga.
# Needs: Python 3 with numpy, scipy, pillow and bpy (Blender as a Python package), Godot 4.8 as $GODOT,
# and the CC0 body data of MakeHuman in $MAKEHUMAN (the folder mpfb2 of the package "anny", only data).
# Run it from the project folder. It takes about 25 minutes on 4 cores.
set -e
GODOT=${GODOT:-godot}; HERE=$(pwd); PY=$HERE/tools/club/people/py; OUT=res://scenes/club/people
python3 tools/club/people/patches.py scenes/club/people # names and badges
(cd "$PY"; python3 likeness.py) # only for the hair of Mr. Varga: its outline and where it starts, as in picture 01. It writes varga_face.npz. His face is our own: old_head.py
(cd "$PY"; python3 hair.py "$HERE/scenes/club/people/hair_strips.png" # the painted strands for all hair
	WHO=hale python3 rest_out.py "$HERE/scenes/fencing/fencer_rest_hale.gd"; WHO=sterling python3 rest_out.py "$HERE/scenes/fencing/fencer_rest.gd"; python3 rest_out.py "$HERE/scenes/club/teacher_rest.gd" varga) # the joints of the three bodies
$GODOT --headless --path . --import
for w in hale sterling; do $GODOT --headless --path . --script res://tools/club/pose_out.gd -- /tmp/poses_$w.json $w; done # how the figures stand in the game
$GODOT --headless --path . --script res://tools/club/teacher_pose_out.gd -- /tmp/tposes.json
for w in hale sterling; do
	cd "$PY"
	for k in lunge guard stand; do echo $k; done | WHO=$w xargs -P 2 -L 1 python3 bcloth.py # the clothes fall with Blender's cloth, first roughly, then finely: that makes the folds. Two poses at a time need about 1.5 GB. folds.py then draws a few more
	WHO=$w python3 build.py /tmp/people_$w.bin
	cd "$HERE"; TO=$OUT; [ $w = hale ] && TO=$OUT/hale
	$GODOT --headless --path . --script res://tools/club/people/people_in.gd -- /tmp/people_$w.bin $TO
done
rm -f scenes/club/people/hale/glove_hint.res scenes/club/people/hale/glove_old.res # the empty gloves are the same for everybody
cd "$PY" # things with nobody in them: a club jacket (in the longer of our two sizes) really falls over a hanger, and the bib of the mask bends on a shelf. tidy.py then cleans the open edges: flat sewn cuffs, a clean collar and hem
python3 hang.py /tmp/hang.npz & (export STIFF=100; BEND=110 SHEAR=60 CHIN=.040 python3 empty_mask.py shelf /tmp/mask_shelf.npz; BEND=60 SHEAR=50 python3 empty_mask.py hook /tmp/mask_hook.npz); wait
CHIN=.040 python3 empty.py /tmp/people_empty.bin /tmp/hang.npz /tmp/mask_shelf.npz /tmp/mask_hook.npz
(cd "$HERE"; $GODOT --headless --path . --script res://tools/club/people/people_in.gd -- /tmp/people_empty.bin $OUT/hale)
for k in sit stand; do python3 build_teacher.py settle /tmp/tposes.json $k & done; wait
python3 build_teacher.py /tmp/tposes.json /tmp/varga.bin
cd "$HERE"
cp /tmp/varga_skin.png scenes/club/people/varga_skin.png # his painted skin
$GODOT --headless --path . --import
$GODOT --headless --path . --script res://tools/club/people/people_in.gd -- /tmp/varga.bin $OUT varga_
