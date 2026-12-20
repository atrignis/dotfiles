#!/usr/bin/env bash
# Video wallpaper: make mpvpaper match theme/current.json (.video). One-shot.
#
# Usage: theme/video.sh [--wait]
#
# .video set: run one mpvpaper playing it (left alone if it already does).
# .video null: stop mpvpaper. The video's first frame stays on awww underneath,
# which is also what lock.sh blurs. Run by switch.sh --live and, with --wait, by
# Hyprland autostart (waits up to 5 s for awww-daemon, so the video maps on top).
# mpvpaper starts paused with an mpv IPC socket; quickshell/desk/VideoWall.qml
# unpauses it only on an empty workspace on AC (no --auto-pause: it would fight that).
# mpvpaper is the only process left behind; no loop, no timer.
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")" && pwd)
state=$root/current.json
die() { printf 'video: %s\n' "$*" >&2; exit 1; }
command -v jq >/dev/null || die "jq not found"

want=''
[[ -f $state ]] && want=$(jq -r '.video // empty' "$state")
if [[ -n $want && ! -f $want ]]; then
  printf 'video: missing %s (run theme/wallcache.sh prepare)\n' "$want" >&2
  want=''
fi

sock=${XDG_RUNTIME_DIR:?}/mpvpaper.sock

for pid in $(pgrep -x mpvpaper || true); do
  cmd=$(tr '\0' '\n' <"/proc/$pid/cmdline")
  if [[ -n $want && $cmd == *"input-ipc-server=$sock"* ]] && grep -Fx -- "$want" <<<"$cmd" >/dev/null; then
    exit 0
  fi
done
pkill -x mpvpaper || true
for _ in {1..20}; do   # let the old one exit so it cannot remove the new socket
  pgrep -x mpvpaper >/dev/null || break
  sleep 0.1
done
rm -f -- "$sock"
[[ -n $want ]] || exit 0
command -v mpvpaper >/dev/null || die "mpvpaper not found"

if [[ ${1:-} == --wait ]]; then
  for _ in {1..50}; do
    awww query >/dev/null 2>&1 && break
    sleep 0.1
  done
fi

# hwdec=auto-safe falls back to software decoding when there is no VA-API driver.
mpvpaper --fork \
  --mpv-options "no-audio loop-file=inf hwdec=auto-safe load-scripts=no pause=yes input-ipc-server=$sock" \
  ALL "$want" >/dev/null 2>&1 || die "mpvpaper failed to start"

# Tell Quickshell to set play/pause once the socket exists (it may not be up yet at
# login; it then syncs by itself).
for _ in {1..50}; do
  [[ -S $sock ]] && break
  sleep 0.1
done
qs ipc call videowall sync >/dev/null 2>&1 || true
