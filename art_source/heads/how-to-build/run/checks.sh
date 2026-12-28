# all checks of the game on version A, the three that touch Reyes on version B too. Each one has its own save folder
mkdir -p /tmp/chk; rm -f /tmp/chk/*
one(){ G=$1; t=$2; k=$3; X=$(mktemp -d /tmp/chkx.XXXX); cd $G; a=$(date +%s); XDG_DATA_HOME=$X timeout 900 ~/godot/godot --headless --path . --script res://tests/$t.gd > /tmp/chk/$k-$t.log 2>&1; echo "$k $t exit $? $(( $(date +%s)-a ))s" >> /tmp/chk/result.txt; }
export -f one
( for t in test_morning_desk test_glb_assets test_questioning test_questioning_rooms test_people_board test_core_loop_fixes test_club_visit test_club_bout test_hall_and_closet test_office_look test_case1_logic test_case_book_and_board test_fencing test_first_minute test_gameplay_systems test_text_size test_texts test_title_page test_ui_layout check_scripts_compile; do echo /home/user/redactors-alibi $t A; done; for t in test_glb_assets test_questioning test_questioning_rooms; do echo $HOME/work/raB $t B; done ) | xargs -P 6 -L 1 bash -c 'one $0 $1 $2'
echo done >> /tmp/chk/result.txt
