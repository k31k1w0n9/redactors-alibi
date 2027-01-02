# filmrun.sh project out who what size
mkdir -p $2; rm -f $2/*.jpg; cd $1; export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json; timeout 1500 xvfb-run -a -s "-screen 0 1920x1080x24" ~/godot/godot --audio-driver Dummy --path . --fixed-fps 20 --resolution $5 --script ~/work/cgp/film.gd -- $2 $3 $4 > $2/log.txt 2>&1
