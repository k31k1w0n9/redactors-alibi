#!/bin/bash
# Pictures of one moment of the game, made by the game's own code: tools/pictures/film/film.sh script.gd out_folder seconds_until_it_must_be_done
# PIC=none: no pictures, only the place of every joint in out_folder/bones.json (some seconds). PIC=game, side, near, zoom or varga: real pictures, 2 to 3 seconds each on a computer without a graphics card.
# ONLY="1.0,2.5": only these moments. HIT=1: the attack hits. WHO=reyes, marsh (talk.gd) or 0, 1 (fence.gd: Hale, Sterling). FIX="--fixed-fps 30" for talk.gd, leah.gd and office.gd.
# Needs $GODOT (Godot 4.8) and, for pictures, xvfb-run. One picture run needs about 4.5 GB of memory: at most two at a time.
HERE=$(cd "$(dirname "$0")/../../.." && pwd); mkdir -p "$2"; rm -f "$2"/f*.png; cd "$HERE"
export OUT=$(cd "$2" && pwd) XDG_DATA_HOME=${XDG_DATA_HOME:-/tmp/film_data}; mkdir -p "$XDG_DATA_HOME"
RUN="${GODOT:-godot} --audio-driver Dummy --path . ${FIX:-} --script res://tools/pictures/film/$1"
if [ "$PIC" = none ]; then timeout "$3" $RUN --headless > "$2/log.txt" 2>&1; else timeout "$3" xvfb-run -a -s "-screen 0 1920x1080x24" $RUN --resolution "${R:-960x540}" > "$2/log.txt" 2>&1; fi
grep -i "error\|pictures" "$2/log.txt" | sort | uniq -c | head
