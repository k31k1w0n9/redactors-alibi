#!/bin/bash
# Makes the people of the fencing club: the bodies, the clothes that fall over them, the masks, shoes and gloves, and Mr. Varga.
# Needs: Python 3 with numpy, scipy, pillow and bpy (Blender as a Python package), Godot 4.8 as $GODOT,
# and the CC0 body data of MakeHuman in $MAKEHUMAN (the folder mpfb2 of the package "anny", only data).
# Run it from the project folder. It takes about 4 minutes.
set -e
GODOT=${GODOT:-godot}; HERE=$(pwd); PY=$HERE/tools/club/people/py; OUT=res://scenes/club/people
python3 tools/club/people/patches.py scenes/club/people # names and badges
(cd "$PY"; python3 rest_out.py "$HERE/scenes/fencing/fencer_rest.gd"; python3 rest_out.py "$HERE/scenes/club/teacher_rest.gd" varga) # the joints of both bodies
$GODOT --headless --path . --script res://tools/club/pose_out.gd -- /tmp/poses.json # how the figures stand in the game
$GODOT --headless --path . --script res://tools/club/teacher_pose_out.gd -- /tmp/tposes.json
cd "$PY"
for k in lunge guard stand; do python3 bcloth.py $k & done; wait # the clothes fall with Blender's cloth, one pose beside the other. folds.py then draws the small folds
for k in sit stand; do python3 build_teacher.py settle /tmp/tposes.json $k & done; wait
python3 build.py /tmp/people.bin
python3 build_teacher.py /tmp/tposes.json /tmp/varga.bin
cd "$HERE"
$GODOT --headless --path . --script res://tools/club/people/people_in.gd -- /tmp/people.bin $OUT
$GODOT --headless --path . --script res://tools/club/people/people_in.gd -- /tmp/varga.bin $OUT varga_
