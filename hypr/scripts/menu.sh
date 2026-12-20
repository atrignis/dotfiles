#!/usr/bin/env bash
# menu.sh apps|run|windows|clip|clip-wipe|emoji|math
# Every rofi menu in one place. A menu key pressed while rofi is open closes it.
# Look: rofi/config.rasi (lists) and rofi/emoji.rasi (grids). The icons in front
# of the apps, run and window menus are set in config.rasi.
set -euo pipefail

usage() { echo "usage: ${0##*/} apps|run|windows|clip|clip-wipe|emoji|math" >&2; exit 2; }
[[ $# == 1 ]] || usage

pkill -x rofi && exit 0

# theme snippet: the hint shown in the empty search bar
hint() { printf 'entry { placeholder: "%s"; }' "$1"; }

clip_icon=$'\U000F014C'
emoji_icon=$'\U000F01F2'
math_icon=$'\U000F04A0'

# picker ICON HINT [rofimoji args]: rofimoji in the grid theme
picker() {
    local icon=$1 text=$2
    shift 2
    exec rofimoji --action type copy --hidden-descriptions --max-recent 0 --prompt "$icon" \
        --selector-args="-theme $HOME/.config/rofi/emoji.rasi -theme-str '$(hint "$text")'" "$@"
}

case $1 in
    apps)    exec rofi -show drun -theme-str "$(hint 'Search apps')" ;;
    run)     exec rofi -show run -theme-str "$(hint 'Run a command')" ;;
    windows) exec rofi -show window -theme-str "$(hint 'Switch to a window')" ;;
    clip)
        # column 1 is cliphist's entry id: hidden, but passed back to decode it.
        # Cancelling leaves the clipboard as it was.
        choice=$(cliphist list | rofi -dmenu -no-custom -p "$clip_icon" \
            -display-columns 2 -display-column-separator $'\t' \
            -theme-str "$(hint 'Search clipboard')") || exit 0
        printf '%s\n' "$choice" | cliphist decode | wl-copy
        ;;
    clip-wipe)
        answer=$(printf 'No\nYes\n' | rofi -dmenu -no-custom -p "$clip_icon" \
            -theme-str "$(hint 'Clear clipboard history?')") || exit 0
        [[ $answer != Yes ]] || cliphist wipe
        ;;
    emoji)   picker "$emoji_icon" 'Search emoji' ;;
    math)    picker "$math_icon" 'Search symbols' --files "$HOME/.config/rofi/math_symbols.csv" ;;
    *)       usage ;;
esac
