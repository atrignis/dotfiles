#!/usr/bin/env bash
# screenshot-series.sh SECONDS [COUNT]   one screenshot every SECONDS
# screenshot-series.sh stop              end the running series
# Without COUNT (or with 0) it runs until stopped or Ctrl+C. Each series gets
# its own folder. Only the whole screen; the clipboard is not touched.
set -euo pipefail

usage() { echo "usage: ${0##*/} SECONDS [COUNT] | stop" >&2; exit 2; }

dir=${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}
lock=${XDG_RUNTIME_DIR:?}/screenshot-series.lock   # PID while running, else empty (the panel watches it)

if [[ ${1-} == stop ]]; then
    exec 9<>"$lock"
    if flock -n 9; then
        : >"$lock"   # clear what a killed series left behind
        echo "no series is running"
    else
        kill "$(<"$lock")"
    fi
    exit 0
fi

[[ $# == [12] && $1 =~ ^[1-9][0-9]*$ && ${2:-0} =~ ^(0|[1-9][0-9]*)$ ]] || usage
every=$1 count=${2:-0}

exec 9<>"$lock"
flock -n 9 || { echo "a series is already running: ${0##*/} stop" >&2; exit 1; }
echo "$$" >"$lock"

out=$dir/series_$(date +%Y%m%d_%H%M%S)
mkdir -p "$out"

taken=0 sleeper=
finish() {
    [[ -z $sleeper ]] || kill "$sleeper" 2>/dev/null || true
    : >"$lock"
    echo "$taken screenshots in $out"
    notify-send -a screenshot "Screenshot series ended" "$taken in ${out#"$HOME"/}" || true
}
trap finish EXIT
trap 'exit 0' INT TERM

echo "every ${every}s into $out (stop: Ctrl+C or ${0##*/} stop)"
while :; do
    # one sleep per shot, started first so capture time doesn't add to the interval
    sleep "$every" 9>&- &
    sleeper=$!
    # -l 1: light PNG compression, to spare the CPU
    grim -l 1 "$(printf '%s/%04d.png' "$out" "$((taken + 1))")"
    taken=$((taken + 1))
    ((count == 0 || taken < count)) || break
    wait "$sleeper"
done
