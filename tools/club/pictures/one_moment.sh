#!/bin/bash
# one_moment.sh <empty folder> : opens the game in the moment of picture 13 and keeps it open for orders. Ends when you give the order "quit"
F="$(realpath -m "$1")"; source "$(dirname "$0")/start.sh"; SIZE=${SIZE:-1344x756}; rm -f "$F/go" "$F/done"; draw one_moment.gd "$F" > /dev/null 2>&1 &
for i in $(seq 1 150); do grep -q "LIVE ready" "$F/log.txt" 2>/dev/null && break; sleep 1; done; tail -1 "$F/log.txt"
