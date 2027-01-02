#!/bin/bash
# The clothes of Leah, Reyes and Sterling, each piece on its own over the body. About 2 minutes for all three.
#   MAKEHUMAN=/path/to/mpfb2 tools/blender/bodies/clothes/make_clothes.sh [leah] [reyes] [sterling]
# Needs: Python 3 (numpy, scipy, Pillow), Blender as a Python package (bpy) for python3.13, and the free body data of MakeHuman (CC0 1.0).
# First give_joints.py (one folder up), then this, then the import of Godot. LOOK=1 also draws /tmp/p.jpg after the cloth has fallen.
#   give_joints.py makes  char_leah_1968_v2, char_reyes_1968_v3, char_marsh_office_v2   (head, hair, hands, joints)
#   this makes            char_leah_1968_v3, char_reyes_1968_v4, char_marsh_office_v3   (the same people with new clothes: these are in the game)
set -e
here=$(cd "$(dirname "$0")" && pwd); work=${CLOTHES_WORK:-$(mktemp -d)}; export PYTHONPATH=$here; cd "$work"; echo "work folder: $work"
python3 -c "import paint; [paint.stuff(k) for k in paint.TILE]"
one() { # name, letters of its three scripts: 1 = the cloth falls, 2 = the pieces, 3 = shade and colour
	python3.13 "$here/$2"1.py 1 | grep seconds; python3.13 "$here/$2"2.py 2>/dev/null | tail -1 | cut -c1-90; python3.13 "$here/$2"3.py >/dev/null; python3 "$here/write.py" "$1"
}
[ $# -gt 0 ] || set -- leah reyes sterling
for who in "$@"; do case $who in leah) one leah leah;; reyes) one reyes rey;; sterling) one sterling mar;; esac; done
