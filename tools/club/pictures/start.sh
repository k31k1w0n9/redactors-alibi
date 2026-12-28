# Used by the other scripts here: draws the game in a window that nobody sees, without a graphics card (Mesa lavapipe and xvfb-run).
# GODOT = the Godot 4.8 program. SIZE = size of the picture. With a real graphics card: set WINDOW=1, then a normal window opens.
GODOT=${GODOT:-godot}; HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"; cd "$HERE"
draw() { # script outdir more...
	local s="res://tools/club/pictures/$1" o="$2"; shift 2; mkdir -p "$o"
	if [ -n "$WINDOW" ]; then "$GODOT" --path . --resolution ${SIZE:-1280x720} --script "$s" -- "$o" "$@" > "$o/log.txt" 2>&1
	else VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/usr/share/vulkan/icd.d/lvp_icd.json} xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --audio-driver Dummy --path . --resolution ${SIZE:-1280x720} --script "$s" -- "$o" "$@" > "$o/log.txt" 2>&1; fi
	grep -E "SCRIPT ERROR|SHADER ERROR" "$o/log.txt" | sort | uniq -c | head -8
}
