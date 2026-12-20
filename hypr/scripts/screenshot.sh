#!/usr/bin/env bash
# screenshot.sh screen|area|active|edit
# Copies the shot to the clipboard and saves it. Click the notification to
# annotate it in swappy; "edit" picks an area and opens swappy straight away.
# Runs only from a key bind and exits when the notification closes.
set -euo pipefail

mode=${1:-area}
dir=${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}
file=$dir/$(date +%Y%m%d_%H%M%S).png

# hold the picture still while selecting; needs hyprpicker
freeze=()
command -v hyprpicker >/dev/null && freeze=(--freeze)

case $mode in
    screen|active) target=$mode; freeze=() ;;
    area|edit)     target=area ;;
    *) echo "usage: ${0##*/} screen|area|active|edit" >&2; exit 2 ;;
esac

# a cancelled selection exits non-zero: stop without a message
grimblast "${freeze[@]}" copysave "$target" "$file" >/dev/null || exit 0

# the annotated version goes to a second file, so the original is kept
annotate() { exec swappy -f "$file" -o "${file%.png}_edit.png"; }

[[ $mode != edit ]] || annotate

action=$(notify-send -a screenshot -i "$file" -t 5000 -A default=Annotate \
    "Screenshot copied" "${file#"$HOME"/}")
[[ $action != default ]] || annotate
