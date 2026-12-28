#!/bin/bash
# film.sh <empty folder> <seed> <kind of player> <from> <to> <every> <views> [sees] : a real bout as pictures, then as a film
# The 10 seconds with one attack: film.sh /tmp/film 5 good 0 10.05 2 game 0.36     The whole bout: film.sh /tmp/film 5 good 0 70 2 game 0.36
# every: 2 = each second step of 60, so 30 pictures a second. views: game, side, far, hale, haleb, ster, sterb, head, feet (more than one: game,side)
# SEG=5.0-5.5,7-8 draws only these seconds again. SCALE=1.0 draws the 3D picture at normal size (the game itself uses 1.5 in the club)
F="$(realpath -m "$1")"; source "$(dirname "$0")/start.sh"; shift; draw film.gd "$F" "$@"
[ -n "$SEG" ] && exit # only some pictures: put them over the old ones yourself
for v in $(echo "$6" | tr , ' '); do ffmpeg -v error -y -framerate $((60 / $5)) -i "$F/${v}_%04d.jpg" -c:v libx264 -crf 20 -pix_fmt yuv420p "$F/$v.mp4"; done; ls "$F"/*.mp4
