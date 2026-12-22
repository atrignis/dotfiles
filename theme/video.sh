#!/usr/bin/env bash
# Video wallpaper: make the mpvpapers match theme/current.json (.video), one per screen. One-shot.
#
# Usage: theme/video.sh [--wait]
#
# .video set: one mpvpaper per connected screen playing it (kept if already right; one for
# a screen that is new, dropped for one that is gone, so each screen can pause alone).
# .video null: stop all mpvpaper. The video's first frame stays on awww underneath,
# which is also what lock.sh blurs. Run by switch.sh --live and, with --wait, by
# Hyprland autostart (waits up to 5 s for awww-daemon, so the video maps on top).
# Each mpvpaper starts paused with its own mpv IPC socket ($XDG_RUNTIME_DIR/mpvpaper-OUTPUT.sock);
# quickshell/desk/VideoWall.qml unpauses a screen's only while its workspace is empty, on AC (no --auto-pause: it would fight that).
# The mpvpapers are the only processes left behind; no loop, no timer.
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

rundir=${XDG_RUNTIME_DIR:?}
command -v hyprctl >/dev/null || die "hyprctl not found"
outputs=()
if [[ -n $want ]]; then
  mapfile -t outputs < <(hyprctl monitors -j | jq -r '.[].name')
fi

# Keep an mpvpaper only if it plays $want on a connected screen with that screen's socket;
# stop every other one (old video, gone screen, old single-socket instance).
declare -A have=()
for pid in $(pgrep -x mpvpaper || true); do
  mapfile -d '' -t args <"/proc/$pid/cmdline" 2>/dev/null || continue
  n=${#args[@]}
  (( n >= 2 )) || continue
  out=${args[n-2]} vid=${args[n-1]}
  keep=''
  if [[ -n $want && $vid == "$want" ]]; then
    for o in "${outputs[@]}"; do
      if [[ $o == "$out" && ${args[*]} == *"input-ipc-server=$rundir/mpvpaper-$o.sock"* ]]; then keep=1; fi
    done
  fi
  if [[ -n $keep ]]; then have[$out]=1; else kill "$pid" 2>/dev/null || true; fi
done

[[ -n $want ]] || { rm -f -- "$rundir"/mpvpaper*.sock; exit 0; }
command -v mpvpaper >/dev/null || die "mpvpaper not found"

for _ in {1..20}; do   # let stopped ones exit so they cannot remove a new socket
  running=$(pgrep -cx mpvpaper || true)
  (( running <= ${#have[@]} )) && break
  sleep 0.1
done

if [[ ${1:-} == --wait ]]; then
  for _ in {1..50}; do
    awww query >/dev/null 2>&1 && break
    sleep 0.1
  done
fi

started=0
for o in "${outputs[@]}"; do
  [[ -n ${have[$o]:-} ]] && continue
  sock=$rundir/mpvpaper-$o.sock
  rm -f -- "$sock"
  # hwdec=auto-safe falls back to software decoding when there is no VA-API driver.
  mpvpaper --fork \
    --mpv-options "no-audio loop-file=inf hwdec=auto-safe load-scripts=no pause=yes input-ipc-server=$sock" \
    "$o" "$want" >/dev/null 2>&1 || printf 'video: mpvpaper failed on %s\n' "$o" >&2
  started=1
done

# Tell Quickshell to set play/pause once the sockets exist (they may not be up yet at
# login; it then syncs by itself).
(( started )) || exit 0
for _ in {1..50}; do
  ok=1
  for o in "${outputs[@]}"; do [[ -S $rundir/mpvpaper-$o.sock ]] || ok=''; done
  [[ -n $ok ]] && break
  sleep 0.1
done
qs ipc call videowall sync >/dev/null 2>&1 || true
