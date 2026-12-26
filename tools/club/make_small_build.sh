#!/bin/bash
# Packs only the test of the club hall for Windows, not the whole game.
# make_small_build.sh <godot 4.8 program> <empty folder for the result>
set -e
GODOT="$1"; OUT="$2"; HERE="$(cd "$(dirname "$0")/../.." && pwd)"
[ -x "$GODOT" ] && [ -n "$OUT" ] || { echo "make_small_build.sh <godot> <folder>"; exit 1; }
mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
SMALL="$(mktemp -d)"
mkdir -p "$SMALL/scenes" "$SMALL/autoload" "$SMALL/data/locale"
cp -r "$HERE/scenes/fencing" "$HERE/scenes/club" "$SMALL/scenes/"
cp "$HERE"/autoload/speed_panel.gd* "$SMALL/autoload/"
cp "$HERE/data/locale/club_en.csv" "$SMALL/data/locale/"
cp "$HERE/icon.svg" "$HERE/export_presets.cfg" "$SMALL/"
sed -n '/^config_version/,$p' > "$SMALL/project.godot" <<'PROJECT'
config_version=5

[application]

config/name="The Redactor's Alibi - Fencing club test"
run/main_scene="res://scenes/club/club_test.tscn"
config/features=PackedStringArray("4.8", "Forward Plus")
config/icon="res://icon.svg"

[autoload]

SpeedPanel="*res://autoload/speed_panel.gd"

[display]

window/size/viewport_width=1920
window/size/viewport_height=1080
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"

[rendering]

anti_aliasing/quality/msaa_3d=2
anti_aliasing/quality/screen_space_aa=2
lights_and_shadows/positional_shadow/soft_shadow_filter_quality=4
lights_and_shadows/positional_shadow/atlas_size=8192
textures/default_filters/anisotropic_filtering_level=3
PROJECT
"$GODOT" --headless --path "$SMALL" --import > "$SMALL/import.log" 2>&1
"$GODOT" --headless --path "$SMALL" --export-release "Windows" "$OUT/FencingClubTest.exe" > "$SMALL/export.log" 2>&1
grep -E "^(SCRIPT )?ERROR" "$SMALL/import.log" "$SMALL/export.log" && exit 1
{
	echo "# Numbers of the fencing bout. Times are in seconds, lengths in metres."
	echo "# Change a number, save, and start FencingClubTest.exe again. To go back: use the numbers from the zip."
	sed -n -E 's/^# --- (.*) ---.*$/\n# --- \1 ---/p; s/^static var ([A-Z_]+) := ([0-9.]+) # (.*)$/\1 = \2   # \3/p; s/^static var ([A-Z_]+) := ([0-9.]+)$/\1 = \2/p' "$HERE/scenes/fencing/fencing_numbers.gd"
} | sed 's/$/\r/' > "$OUT/numbers.txt"
rm -rf "$SMALL"
ls -la "$OUT"
