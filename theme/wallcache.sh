#!/usr/bin/env bash
# Wallpaper cache for the theme switcher (bash + magick + jq, ffmpeg for videos;
# no daemon).
#
# Usage: theme/wallcache.sh prepare [DIR]   build/refresh the cache, write the index
#        theme/wallcache.sh hue FILE        print the dominant hue of one image (JSON)
#
# DIR defaults to ~/.config/wallpapers (read only: source images are never modified).
# Cache (git-ignored): theme/cache/wallpapers/
#   KEY.jpg       screen-sized cover-crop copy (what awww and lock.sh should load)
#   KEY.thumb.jpg 240x135 thumbnail for the Quickshell picker
#   KEY.video.mp4 videos only: screen size, <=30 fps, H.264, no audio (what mpvpaper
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
# This PC's largest screen (install/detect.sh), even numbers for yuv420p, capped
# at 1920x1080 so decoding and cache size stay reasonable.
machine=$root/../machine.json
if [[ -f $machine ]] && command -v jq >/dev/null; then
  read -r width height < <(jq -r '[.screenWidth // 1366, .screenHeight // 768] as [$w, $h]
    | ([1, 1920 / $w, 1080 / $h] | min) as $f
    | "\($w * $f / 2 | floor * 2) \($h * $f / 2 | floor * 2)"' "$machine") || { width=1366 height=768; }
fi
# the size is part of the key only when it differs, so existing caches stay valid
size_key=''; [[ ${width}x$height == 1366x768 ]] || size_key=${width}x$height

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
    st=$(stat -c '%Y %s' -- "$f")
    key=$(printf '%s\0%s\0%s' "$version$size_key" "$f" "$st" | sha1sum | cut -c1-16)
    copy=$cache/$key.jpg thumb=$cache/$key.thumb.jpg hue=$cache/$key.hue.json video='' still=$f
    case ${f,,} in *.mp4|*.webm|*.mkv|*.mov) video=$cache/$key.video.mp4 ;; esac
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

case ${1:-} in
  prepare) prepare "${2:-}" ;;
  hue) [[ -f ${2:-} ]] || die "usage: wallcache.sh hue FILE"; sample "$2" | hue_of_pixels ;;
  *) sed -n 4,5p "$0" | sed 's/^# \?//' >&2; exit 2 ;;
esac
