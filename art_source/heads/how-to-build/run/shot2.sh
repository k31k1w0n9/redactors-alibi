#!/bin/bash
# shot.sh script outdir seconds : pictures of the real game in the background, then wait for them
mkdir -p $2; rm -f $2/*.png; cd ${G:-$HOME/work/cg}; export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
timeout $3 xvfb-run -a -s "-screen 0 1920x1080x24" ~/godot/godot --audio-driver Dummy --path . --resolution ${R:-1100x700} --script ~/work/cgp/$1 -- $2 "${@:4}" > $2/log.txt 2>&1; grep -i "error\|at:" $2/log.txt | sort | uniq -c | head -8
