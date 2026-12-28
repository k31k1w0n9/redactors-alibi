#!/bin/bash
# order.sh <the same folder> 'orders, one a line' : for example 'home', 'shot picture', 'floor patch_cool 0.5', 'low 1', 'quit'. README.md here has them all
rm -f "$1/done"; printf '%s\n' "$2" > "$1/go.new"; mv "$1/go.new" "$1/go"
for i in $(seq 1 900); do [ -f "$1/done" ] && { echo done; exit; }; grep -q "^BYE" "$1/log.txt" && { echo closed; exit; }; sleep 0.1; done; echo "late: look into $1/log.txt"
