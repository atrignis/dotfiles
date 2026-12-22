#!/usr/bin/env bash
# Wallpaper cache for the theme switcher (bash + magick + jq, ffmpeg for videos;
# no daemon).
#
# Usage: theme/wallcache.sh prepare [DIR]   build/refresh the cache, write the index
#        theme/wallcache.sh hue FILE        print the dominant hue of one image (JSON)
#        theme/wallcache.sh size            print the image cache size {width, height, auto}
#        theme/wallcache.sh size W H        set it by hand (theme/wallcache.json), then run prepare
#        theme/wallcache.sh size auto       back to the largest connected screen
#        theme/wallcache.sh clean           delete cache files the index no longer uses
#
# DIR defaults to ~/.config/wallpapers (read only: source images are never modified).
# Cache (git-ignored): theme/cache/wallpapers/
#   KEY.jpg       screen-sized cover-crop copy (what awww and lock.sh should load)
#   KEY.thumb.jpg 240x135 thumbnail for the Quickshell picker
#   KEY.video.mp4 videos only: screen size (auto: at most 1920x1080), <=30 fps, H.264, no audio (what mpvpaper
#                 plays; the stream is copied, not re-encoded, if it already
#                 fits); KEY.jpg is then its first frame
#   KEY.hue.json  {hue, share} from lib/color.jq dominant_hue (hue null = too grey)
#   index.json    [{name, source, key, copy, thumb, video, hue, share}] sorted by
#                 name; video is null for still images
# KEY = sha1 of (version, screen size, path, mtime, size): processed once.
# Hue is measured on the screen-sized copy shrunk to 48x48 (2304 pixels).
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")" && pwd)
cache=$root/cache/wallpapers
version=2 width=1366 height=768 tw=240 th=135
# Auto size: the largest connected screen (by pixels, unrotated), asked from Hyprland
# on each run; outside a session, the screen install/detect.sh saw (machine.json).
machine=$root/../machine.json
if command -v jq >/dev/null; then
  screen=$(timeout 2 hyprctl monitors -j 2>/dev/null \
    | jq -r 'map(select(.width > 0 and .height > 0)) | max_by(.width * .height) // empty | "\(.width) \(.height)"' 2>/dev/null) || screen=''
  if [[ ! $screen =~ ^[0-9]+\ [0-9]+$ && -f $machine ]]; then
    screen=$(jq -r '"\(.screenWidth // 1366) \(.screenHeight // 768)"' "$machine" 2>/dev/null) || screen=''
  fi
  [[ $screen =~ ^[0-9]+\ [0-9]+$ ]] && read -r width height <<<"$screen"
fi
# W H MAXW MAXH -> "W H" shrunk to fit the cap (same shape), even numbers for yuv420p
cap() {
  local w=$1 h=$2
  (( w > $3 )) && { h=$(( h * $3 / w )); w=$3; }
  (( h > $4 )) && { w=$(( w * $4 / h )); h=$4; }
  printf '%d %d\n' $(( w / 2 * 2 )) $(( h / 2 * 2 ))
}
# Images may be up to 4K; videos stop at 1920x1080 (decoding cost, conversion time).
read -r vwidth vheight < <(cap "$width" "$height" 1920 1080)
read -r width height < <(cap "$width" "$height" 3840 2160)
# A hand-set size (settings > Wallpaper) beats the screen size, for videos too (no 1920x1080 cap).
override=$root/wallcache.json
if [[ -s $override ]] && ov=$(jq -r '"\(.width) \(.height)"' "$override" 2>/dev/null) && [[ $ov =~ ^[0-9]+\ [0-9]+$ ]]; then
  read -r width height <<<"$ov"
  vwidth=$width vheight=$height
fi
iwidth=$width iheight=$height   # images; prepare() switches width/height per file
# the size is part of the key only when it differs, so existing caches stay valid
size_key() { [[ ${width}x$height == 1366x768 ]] || printf '%s' "${width}x$height"; }

die() { printf 'wallpaper: %s\n' "$*" >&2; exit 1; }
for c in magick jq sha1sum; do command -v "$c" >/dev/null || die "$c not found"; done

# stdin: pixels as #RRGGBB lines; stdout: {hue, share}
hue_of_pixels() {
  jq -L "$root/lib" -R -s -c 'include "color"; split("\n") | map(select(length > 0)) | dominant_hue'
}

# True if FILE's video is already what a converted copy would be (H.264, 8-bit
# 4:2:0, screen size, square pixels, <=30 fps), so it needs no re-encode.
fits() {
  command -v ffprobe >/dev/null || return 1
  ffprobe -v error -select_streams v:0 -of default=noprint_wrappers=1 -show_entries \
      stream=codec_name,pix_fmt,width,height,sample_aspect_ratio,r_frame_rate,avg_frame_rate "$1" 2>/dev/null \
    | awk -F= -v w="$width" -v h="$height" '
        { v[$1] = $2 }
        function fps(s,  p) { split(s, p, "/"); return p[2] > 0 ? p[1] / p[2] : 0 }
        END {
          r = fps(v["r_frame_rate"]); a = fps(v["avg_frame_rate"]); sar = v["sample_aspect_ratio"]
          exit !(v["codec_name"] == "h264" && v["pix_fmt"] == "yuv420p" && v["width"] == w && v["height"] == h &&
                 (sar == "1:1" || sar == "0:1" || sar == "N/A" || sar == "") && r > 0 && r <= 30 && a > 0 && a <= 30)
        }'
}

# FILE OUT: the copy mpvpaper plays: first video stream, no audio.
convert() {
  local enc=(-c:v copy)
  if fits "$1"; then
    printf 'wallpaper: %s already fits, not re-encoding\n' "${1##*/}" >&2
  else
    printf 'wallpaper: converting %s (can take minutes)\n' "${1##*/}" >&2
    # Two threads and nice: keep the machine usable meanwhile.
    enc=(-fpsmax 30 -vf "scale=${width}:${height}:force_original_aspect_ratio=increase,crop=${width}:${height},setsar=1"
         -c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p -threads 2)
  fi
  nice -n 10 ffmpeg -nostdin -v error -y -i "$1" -map 0:v:0 -an "${enc[@]}" "$2"
}

# FILE -> 48x48 sample as #RRGGBB lines
sample() {
  magick "$1[0]" -alpha off -resize '48x48!' -depth 8 txt:- \
    | awk '{ for (i = 1; i <= NF; i++) if ($i ~ /^#[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]$/) { print $i; break } }'
}

prepare() {
  local dir=${1:-$HOME/.config/wallpapers}
  [[ -d $dir ]] || die "no such directory: $dir"
  mkdir -p "$cache"
  local tmp entries f key st copy thumb hue video still made=0 kept=0
  tmp=$(mktemp -d "$cache/.work.XXXXXX")
  : >"$tmp/entries"
  while IFS= read -r -d '' f; do
    video='' width=$iwidth height=$iheight
    case ${f,,} in *.mp4|*.webm|*.mkv|*.mov) video=1 width=$vwidth height=$vheight ;; esac
    st=$(stat -c '%Y %s' -- "$f")
    key=$(printf '%s\0%s\0%s' "$version$(size_key)" "$f" "$st" | sha1sum | cut -c1-16)
    copy=$cache/$key.jpg thumb=$cache/$key.thumb.jpg hue=$cache/$key.hue.json still=$f
    [[ -z $video ]] || video=$cache/$key.video.mp4
    if [[ -s $copy && -s $thumb && -s $hue && ( -z $video || -s $video ) ]]; then
      kept=$((kept + 1))
    else
      if [[ -n $video ]]; then
        command -v ffmpeg >/dev/null || die "ffmpeg not found"
        if ! { convert "$f" "$tmp/video.mp4" &&
               ffmpeg -nostdin -v error -y -i "$tmp/video.mp4" -frames:v 1 "$tmp/frame.png"; }; then
          printf 'wallpaper: skipped (unreadable): %s\n' "$f" >&2
          rm -f -- "$tmp/video.mp4" "$tmp/frame.png"; continue
        fi
        mv -- "$tmp/video.mp4" "$video"; still=$tmp/frame.png
      fi
      # Bounded memory: big sources (8K PNG) must not swap on 5.7 GiB.
      nice -n 10 magick -limit memory 400MiB -limit map 800MiB "$still[0]" -alpha off \
        -resize "${width}x${height}^" -gravity center -extent "${width}x${height}" \
        -strip -quality 90 "$tmp/copy.jpg" || { printf 'wallpaper: skipped (unreadable): %s\n' "$f" >&2; continue; }
      magick "$tmp/copy.jpg" -resize "${tw}x${th}" -strip -quality 80 "$tmp/thumb.jpg"
      sample "$tmp/copy.jpg" | hue_of_pixels >"$tmp/hue.json"
      mv -- "$tmp/copy.jpg" "$copy"; mv -- "$tmp/thumb.jpg" "$thumb"; mv -- "$tmp/hue.json" "$hue"
      rm -f -- "$tmp/frame.png"
      made=$((made + 1))
    fi
    jq -c -n --arg name "${f##*/}" --arg source "$f" --arg key "$key" \
      --arg copy "$copy" --arg thumb "$thumb" --arg video "$video" --slurpfile h "$hue" \
      '{name: $name, source: $source, key: $key, copy: $copy, thumb: $thumb, video: (if $video == "" then null else $video end), hue: $h[0].hue, share: $h[0].share}' \
      >>"$tmp/entries"
  done < <(find "$dir" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \
              -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \) -print0 | sort -z)
  jq -s 'sort_by(.name)' "$tmp/entries" >"$tmp/index.json"
  mv -- "$tmp/index.json" "$cache/index.json"
  rm -f -- "$tmp/entries" "$tmp/hue.json" "$tmp/copy.jpg" "$tmp/thumb.jpg"
  rmdir -- "$tmp"
  printf 'wallpaper: %d new, %d cached, index %s\n' "$made" "$kept" "$cache/index.json" >&2
}

size() {
  case ${1:-} in
    '') ;;
    auto) rm -f -- "$override" ;;
    *)
      [[ ${1:-} =~ ^[0-9]+$ && ${2:-} =~ ^[0-9]+$ ]] || die "usage: wallcache.sh size [W H|auto]"
      local w=$(( $1 / 2 * 2 )) h=$(( $2 / 2 * 2 ))
      (( w >= 320 && w <= 3840 && h >= 240 && h <= 2160 )) || die "size must be 320x240 .. 3840x2160"
      jq -c -n --argjson w "$w" --argjson h "$h" '{width: $w, height: $h}' >"$override.tmp" && mv -- "$override.tmp" "$override"
      ;;
  esac
  # a change re-runs this script so width/height are re-resolved
  [[ -n ${1:-} && -z ${SIZE_REEXEC:-} ]] && SIZE_REEXEC=1 exec bash "$0" size
  jq -c -n --argjson w "$width" --argjson h "$height" --argjson a "$([[ -s $override ]] && echo false || echo true)" \
    '{width: $w, height: $h, auto: $a}'
}

# Delete cache files that the index (and the wallpaper in use) no longer refer to:
# old sizes, old versions, replaced sources, leftover work dirs. Never recursive.
clean() {
  [[ -s $cache/index.json ]] || die "no index: run prepare first (nothing deleted)"
  pgrep -f 'wallcache.sh prepare' >/dev/null && die "prepare is running; try again when it is done"
  local -A keep=()
  local k f base n=0 bytes=0 sz d
  while IFS= read -r k; do [[ -n $k ]] && keep[$k]=1; done < <(jq -r '.[].key' "$cache/index.json")
  if [[ -f $root/current.json ]]; then   # the wallpaper on screen now may be an older size
    while IFS= read -r f; do [[ -n $f ]] && { base=${f##*/}; keep[${base%%.*}]=1; }; done \
      < <(jq -r '.copy // empty, .video // empty' "$root/current.json")
  fi
  for f in "$cache"/*.jpg "$cache"/*.hue.json "$cache"/*.video.mp4; do
    [[ -e $f ]] || continue
    base=${f##*/}
    [[ -n ${keep[${base%%.*}]:-} ]] && continue
    sz=$(stat -c %s -- "$f"); rm -f -- "$f"; n=$((n + 1)); bytes=$((bytes + sz))
  done
  for d in "$cache"/.work.*; do
    [[ -d $d ]] || continue
    for f in "$d"/*; do [[ -f $f ]] && rm -f -- "$f"; done
    rmdir -- "$d" 2>/dev/null || true
  done
  printf 'wallpaper: removed %d files, freed %d MB\n' "$n" $((bytes / 1048576)) >&2
}

case ${1:-} in
  size) size "${2:-}" "${3:-}" ;;
  clean) clean ;;
  prepare) prepare "${2:-}" ;;
  hue) [[ -f ${2:-} ]] || die "usage: wallcache.sh hue FILE"; sample "$2" | hue_of_pixels ;;
  *) sed -n 4,5p "$0" | sed 's/^# \?//' >&2; exit 2 ;;
esac
