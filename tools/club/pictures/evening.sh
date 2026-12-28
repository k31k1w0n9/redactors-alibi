#!/bin/bash
# evening.sh <empty folder> : about 30 pictures of the whole club evening. 5 minutes without a graphics card at SIZE=960x540
source "$(dirname "$0")/start.sh"; SIZE=${SIZE:-960x540}; draw evening.gd "$(realpath -m "$1")"; ls "$1" | wc -l
