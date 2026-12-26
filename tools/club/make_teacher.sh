#!/bin/bash
# Makes Mr. Varga new: his head (the game's own plain head, bent into a thin old man), his painted face, his clothes in two poses, and the arms.
# make_teacher.sh <godot 4.8 program>. Needs python3 with numpy, scipy, scikit-image and pillow. No Blender, and no model from anybody else.
set -e
GODOT="$1"; HERE="$(cd "$(dirname "$0")" && pwd)"; GAME="$(cd "$HERE/../.." && pwd)"; WORK="$(mktemp -d)"
[ -x "$GODOT" ] || { echo "make_teacher.sh <godot>"; exit 1; }
cd "$WORK"; export PYTHONPATH="$HERE/teacher" PYTHONDONTWRITEBYTECODE=1
python3 "$HERE/teacher/head.py"
python3 "$HERE/teacher/make.py" teacher.bin 0.0075
python3 "$HERE/teacher/check_faces.py" teacher.bin
cp varga_face.png varga_hair.png varga_eye.png "$GAME/scenes/club/models/"
"$GODOT" --headless --path "$GAME" --script res://tools/club/teacher_in.gd -- "$WORK/teacher.bin" res://scenes/club/models
echo "The work files are in $WORK"
