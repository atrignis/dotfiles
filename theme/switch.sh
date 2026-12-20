#!/usr/bin/env bash
# Theme switcher: one palette + one wallpaper, rendered into every app's config.
#
# Usage: theme/switch.sh [--variant dark|light|black] [--accent PRESET|#HEX|hue:N|wallpaper]
#                        [--wallpaper NAME|PATH] [--set ROLE=#HEX]... [--reset]
#                        [--cursor THEME] [--cursor-size 16..96]
#                        [--font ROLE=FAMILY]... [--reset-fonts]
#                        [--bar-position top|bottom|left|right] [--radius 0..20]
#                        [--window-opacity 50..100] [--bar-opacity 0..100]
#                        [--token NAME=VALUE|default]... [--reset-tokens]
#                        [--fix] [--force] [--dry-run] [--live[=LIST]] [--rollback]
#
# Anything not given is taken from theme/current.json (first run: dark, green, no
# wallpaper). Choosing a --wallpaper sets the accent from its dominant hue unless
# --accent is given (a grey wallpaper keeps the current accent). --set replaces the
# stored overrides; --reset clears them. --fix/--force/overrides: see palette.sh.
# --cursor picks an installed XCursor theme; default: tokens.json cursor.*.
# --font sets an installed family for ui, mono, clock, arabic, verse-arabic or
# verse-latin (default: tokens.json font.*). Kept across variant/accent/wallpaper
# changes and --reset; only --reset-fonts clears them. Icon and emoji fonts are fixed.
# --bar-position, --radius (corner px) and the two opacities (percent) default to
# tokens.json and are likewise kept until set again.
# --token overrides one gap, border, motion, blur, notification, lock, bar or kitty token (names and ranges: token_ok
# below); "default" drops that override, --reset-tokens drops them all.
#
# Steps: palette.sh -> render every template into a staging dir (theme/cache/) ->
# format checks -> --dry-run stops here and lists what would change. Otherwise:
# snapshot generated/ + current.json to theme/cache/previous/ (for --rollback),
# move the changed files into theme/generated/, write theme/current.json.
#
# Live steps (only with --live; without it they are printed, not run). LIST is a
# comma list of: awww video mako kitty hypr cursor gtk (default: all).
#   awww   awww img -t none <1366x768 copy>          wallpaper, no transition
#   video  theme/video.sh                            start/stop mpvpaper to match
#          current.json (video wallpapers; user-approved 2026-12-19)
#   mako   makoctl reload                            mako re-reads its config
#   kitty  pkill -USR1 -x kitty                      kitty reloads its config (kitty docs)
#   hypr   hyprctl reload                            Hyprland reloads the Lua config
#   cursor hyprctl setcursor; gsettings ... cursor-theme / cursor-size (user-approved 2026-12-19)
#   gtk    gsettings set org.gnome.desktop.interface color-scheme / icon-theme / gtk-theme
#          / font-name / document-font-name / monospace-font-name
# Quickshell needs no step: its Theme.qml watches the rendered quickshell.json.
# Not automated: Firefox (restart), apps already open that read their theme only at start.
# Never modifies source images. No daemon, no timer.
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")" && pwd)
gen=$root/generated cache=$root/cache state=$root/current.json prev=$cache/previous
index=$cache/wallpapers/index.json
# A live run has no terminal (panel click), so die() also leaves the message in
# cache/switch-error, which the theme panel watches.
die() {
  printf 'switch: %s\n' "$*" >&2
  if [[ -n ${live:-} && ${dry:-false} != true ]]; then printf '%s\n' "$*" 2>/dev/null >"$cache/switch-error" || true; fi
  exit 1
}
note() { printf 'switch: %s\n' "$*" >&2; }
for c in jq cmp; do command -v "$c" >/dev/null || die "$c not found"; done
usage() { sed -n 4,11p "$0" | sed 's/^# \?//' >&2; exit 2; }

variant="" accent="" wallpaper="" fix="" force="" dry=false live="" rollback=false reset=false
sets=() cursor="" cursor_size="" font_sets=() reset_fonts=false
bar_pos="" radius="" win_op="" bar_op=""
token_sets=() reset_tokens=false
while (( $# )); do
  case $1 in
    --variant)   (( $# >= 2 )) || usage; variant=$2; shift 2 ;;
    --accent)    (( $# >= 2 )) || usage; accent=$2; shift 2 ;;
    --wallpaper) (( $# >= 2 )) || usage; wallpaper=$2; shift 2 ;;
    --set)       (( $# >= 2 )) || usage; sets+=("$2"); shift 2 ;;
    --cursor)    (( $# >= 2 )) || usage; cursor=$2; shift 2 ;;
    --cursor-size) (( $# >= 2 )) || usage; cursor_size=$2; shift 2 ;;
    --bar-position) (( $# >= 2 )) || usage; bar_pos=$2; shift 2 ;;
    --radius)    (( $# >= 2 )) || usage; radius=$2; shift 2 ;;
    --window-opacity) (( $# >= 2 )) || usage; win_op=$2; shift 2 ;;
    --bar-opacity) (( $# >= 2 )) || usage; bar_op=$2; shift 2 ;;
    --reset)     reset=true; shift ;;
    --token)     (( $# >= 2 )) || usage; token_sets+=("$2"); shift 2 ;;
    --reset-tokens) reset_tokens=true; shift ;;
    --font)      (( $# >= 2 )) || usage; font_sets+=("$2"); shift 2 ;;
    --reset-fonts) reset_fonts=true; shift ;;
    --fix)       fix=true; shift ;;
    --force)     force=true; shift ;;
    --dry-run)   dry=true; shift ;;
    --live)      live=awww,video,mako,kitty,hypr,cursor,gtk; shift ;;
    --live=*)    live=${1#--live=}; shift ;;
    --rollback)  rollback=true; shift ;;
    -h|--help)   usage ;;
    *) usage ;;
  esac
done
for s in ${live//,/ }; do
  case $s in awww|video|mako|kitty|hypr|cursor|gtk) ;; *) die "unknown live step: $s" ;; esac
done

if [[ -n $live && $dry != true && -d $cache ]]; then : >"$cache/switch-error"; fi

# ---- live steps: read the state file (so --rollback uses the restored state) ----
live_has() { [[ ,$live, == *,"$1",* ]]; }
run_step() { # NAME CMD...
  local name=$1; shift
  if live_has "$name"; then
    printf 'live %-5s %s\n' "$name" "$*" >&2
    "$@" || note "live step $name failed (exit $?), continuing"
  else
    printf 'would run  %-5s %s\n' "$name" "$*" >&2
  fi
}
live_steps() {
  local v icon copy scheme gtkt ct cs ui mono
  ct=$(jq -r --slurpfile t "$root/tokens.json" '.cursor // $t[0].cursor.theme' "$state")
  cs=$(jq -r --slurpfile t "$root/tokens.json" '."cursor-size" // $t[0].cursor.size' "$state")
  v=$(jq -r '.variant' "$state"); icon=$(jq -r '."icon-theme"' "$state"); copy=$(jq -r '.copy // empty' "$state")
  if [[ $v == light ]]; then scheme=prefer-light gtkt=adw-gtk3; else scheme=prefer-dark gtkt=adw-gtk3-dark; fi
  # "Family size" in points (px * 0.75), the user's font or the token default
  gfont() { jq -r --arg r "$1" --arg s "$2" --slurpfile t "$root/tokens.json" \
    '"\(.fonts[$r] // $t[0].font[$r]) \($t[0]["font-size"][$s] * 0.75)"' "$state"; }
  ui=$(gfont ui ui); mono=$(gfont mono mono)
  [[ -n $copy ]] && run_step awww awww img -t none "$copy"
  run_step video bash "$root/video.sh"
  run_step mako makoctl reload
  run_step kitty pkill -USR1 -x kitty
  run_step hypr hyprctl reload
  run_step cursor hyprctl setcursor "$ct" "$cs"
  run_step cursor gsettings set org.gnome.desktop.interface cursor-theme "$ct"
  run_step cursor gsettings set org.gnome.desktop.interface cursor-size "$cs"
  run_step gtk gsettings set org.gnome.desktop.interface color-scheme "$scheme"
  run_step gtk gsettings set org.gnome.desktop.interface icon-theme "$icon"
  run_step gtk gsettings set org.gnome.desktop.interface gtk-theme "$gtkt"
  run_step gtk gsettings set org.gnome.desktop.interface font-name "$ui"
  run_step gtk gsettings set org.gnome.desktop.interface document-font-name "$ui"
  run_step gtk gsettings set org.gnome.desktop.interface monospace-font-name "$mono"
}

# ---- rollback ----
if $rollback; then
  [[ -d $prev ]] || die "nothing to roll back (no $prev)"
  $dry && { note "dry run: would restore $(find "$prev" -maxdepth 1 -type f | wc -l) files from $prev"; exit 0; }
  tmp=$(mktemp -d "$cache/rb.XXXXXX")
  for f in "$prev"/*; do
    b=${f##*/}
    case $b in current.json|NO_STATE) continue ;; esac
    cp -p -- "$f" "$tmp/$b"; mv -f -- "$tmp/$b" "$gen/$b"
  done
  if [[ -f $prev/NO_STATE ]]; then rm -f -- "$state"; else cp -p -- "$prev/current.json" "$tmp/current.json"; mv -f -- "$tmp/current.json" "$state"; fi
  rmdir -- "$tmp"
  note "rolled back generated/ and current.json from $prev"
  [[ -f $state ]] && live_steps
  exit 0
fi

# ---- resolve choices: options > current.json > defaults ----
cur='{}'; [[ -f $state ]] && cur=$(<"$state")
cget() { jq -r --arg k "$1" '.[$k] // empty' <<<"$cur"; }
variant=${variant:-$(cget variant)}; variant=${variant:-dark}
fix=${fix:-$(jq -r '.fix // false' <<<"$cur")}
force=${force:-$(jq -r '.force // false' <<<"$cur")}

wp_json=''
if [[ -n $wallpaper ]]; then
  [[ -f $index ]] || die "no wallpaper index: run theme/wallcache.sh prepare"
  wp_json=$(jq -c --arg w "$wallpaper" '[.[] | select(.name == $w or .source == $w)][0] // empty' "$index")
  [[ -n $wp_json ]] || die "wallpaper not in the cache index: $wallpaper (names: jq -r '.[].name' $index)"
elif [[ -n $(cget wallpaper) && -f $index ]]; then
  wp_json=$(jq -c --arg w "$(cget wallpaper)" '[.[] | select(.source == $w)][0] // empty' "$index")
fi
wp_hue=''; [[ -n $wp_json ]] && wp_hue=$(jq -r '.hue // empty' <<<"$wp_json")

if [[ $accent == wallpaper ]]; then
  [[ -n $wp_hue ]] || die "--accent wallpaper: no wallpaper chosen, or it is too grey for a hue"
  accent=hue:$wp_hue
elif [[ -z $accent && -n $wallpaper ]]; then
  if [[ -n $wp_hue ]]; then accent=hue:$wp_hue
  else note "wallpaper has no clear hue (grey): keeping the current accent"; fi
fi
# A grey hex (white, black) has no hue to tint the neutrals with: keep the current one.
if [[ $accent =~ ^#[0-9A-Fa-f]{6}$ ]] && jq -L "$root/lib" -en --arg c "$accent" 'include "color"; ($c | hex2lch)[1] < 0.03' >/dev/null; then
  note "accent $accent is grey: keeping the current tint"
  accent=''
fi
accent=${accent:-$(cget accent)}; accent=${accent:-green}

# Cursor: option > current.json > tokens.json.
has_cursor() { local d; for d in "$HOME/.local/share/icons" "$HOME/.icons" /usr/share/icons; do [[ -d $d/$1/cursors ]] && return 0; done; return 1; }
def_cursor=$(jq -r '.cursor.theme' "$root/tokens.json")
if [[ -n $cursor ]]; then
  [[ $cursor =~ ^[A-Za-z0-9_+][A-Za-z0-9._+\ -]*$ ]] && has_cursor "$cursor" || die "cursor theme not installed: $cursor"
else
  cursor=$(cget cursor); cursor=${cursor:-$def_cursor}
  has_cursor "$cursor" || { note "cursor theme $cursor is gone: using $def_cursor"; cursor=$def_cursor; }
fi
cursor_size=${cursor_size:-$(cget cursor-size)}; cursor_size=${cursor_size:-$(jq -r '.cursor.size' "$root/tokens.json")}
[[ $cursor_size =~ ^[1-9][0-9]$ ]] && (( cursor_size >= 16 && cursor_size <= 96 )) || die "cursor size must be 16..96: $cursor_size"

# Fonts: current.json, then --font on top. Only installed families with plain names
# (they are pasted into QML, rasi and shell templates).
font_re='^[A-Za-z0-9][A-Za-z0-9 _.+-]*$'
has_font() { [[ $1 =~ $font_re ]] && fc-list -f '%{family}\n' | tr ',' '\n' | grep -Fx -- "$1" >/dev/null; }
if $reset_fonts; then fonts='{}'; else fonts=$(jq -c '.fonts // {}' <<<"$cur"); fi
if (( ${#font_sets[@]} )) || [[ $fonts != '{}' ]]; then command -v fc-list >/dev/null || die "fc-list not found"; fi
while IFS=$'\t' read -r role fam; do
  [[ -n $role ]] || continue
  has_font "$fam" || { note "font $fam is gone: using the default for $role"; fonts=$(jq -c --arg k "$role" 'del(.[$k])' <<<"$fonts"); }
done < <(jq -r 'to_entries[] | "\(.key)\t\(.value)"' <<<"$fonts")
for kv in ${font_sets[@]+"${font_sets[@]}"}; do
  [[ $kv =~ ^(ui|mono|clock|arabic|verse-arabic|verse-latin)=(.+)$ ]] || die "--font wants ROLE=FAMILY: $kv"
  role=${BASH_REMATCH[1]} fam=${BASH_REMATCH[2]}
  has_font "$fam" || die "font not installed (or unsupported name): $fam"
  fonts=$(jq -c --arg k "$role" --arg v "$fam" '.[$k] = $v' <<<"$fonts")
done

if $reset; then ov='{}'; else ov=$(jq -c '.overrides // {}' <<<"$cur"); fi
if (( ${#sets[@]} )); then
  ov='{}'
  for kv in "${sets[@]}"; do
    [[ $kv =~ ^([a-z0-9.-]+)=(#[0-9A-Fa-f]{6})$ ]] || die "--set wants role=#RRGGBB: $kv"
    ov=$(jq -c --arg k "${BASH_REMATCH[1]}" --arg v "${BASH_REMATCH[2]^^}" '.[$k] = $v' <<<"$ov")
  done
fi

# Shape and bar: option > current.json > tokens.json. Opacities are percent here.
pick() { # VALUE STATE-KEY TOKEN-JQ
  local v=$1
  [[ -n $v ]] || v=$(cget "$2")
  [[ -n $v ]] || v=$(jq -r "$3" "$root/tokens.json")
  printf '%s' "$v"
}
bar_pos=$(pick "$bar_pos" bar-position '.layout."bar-position"')
radius=$(pick "$radius" radius '.radius')
win_op=$(pick "$win_op" window-opacity '.opacity.window * 100 | round')
bar_op=$(pick "$bar_op" bar-opacity '.opacity.bar * 100 | round')
[[ $bar_pos =~ ^(top|bottom|left|right)$ ]] || die "bar position must be top, bottom, left or right: $bar_pos"
[[ $radius =~ ^(0|[1-9][0-9]?)$ ]] && (( radius <= 20 )) || die "radius must be 0..20: $radius"
[[ $win_op =~ ^[1-9][0-9]{1,2}$ ]] && (( win_op >= 50 && win_op <= 100 )) || die "window opacity must be 50..100: $win_op"
[[ $bar_op =~ ^(0|[1-9][0-9]{0,2})$ ]] && (( bar_op <= 100 )) || die "bar opacity must be 0..100: $bar_op"

# Token overrides: current.json .tokens, then --token on top.
in_range() { [[ $1 =~ ^(0|[1-9][0-9]{0,4})$ ]] && (( $1 >= $2 && $1 <= $3 )); }
token_ok() { # NAME VALUE
  case $1 in
    layout.gaps-in|layout.gaps-out) in_range "$2" 0 40 ;;
    border.inner) in_range "$2" 1 6 ;;
    border.gap)   in_range "$2" 0 8 ;;
    border.outer) in_range "$2" 0 6 ;;
    motion.enabled|blur.enabled) [[ $2 == true || $2 == false ]] ;;
    motion.fast|motion.normal) in_range "$2" 50 600 ;;
    motion.window)    [[ $2 =~ ^(slide|popin|gnomed|fade)$ ]] ;;
    motion.workspace) [[ $2 =~ ^(slide|slidevert|fade|slidefade|none)$ ]] ;;
    blur.size)   in_range "$2" 1 12 ;;
    blur.passes) in_range "$2" 1 3 ;;
    timeout.notification|timeout.notification-critical) in_range "$2" 0 60000 ;;
    timeout.ignore-app)        in_range "$2" 0 1 ;;
    layout.notification-width) in_range "$2" 200 600 ;;
    layout.notification-max)   in_range "$2" 1 10 ;;
    layout.notification-anchor) [[ $2 =~ ^(top-left|top-center|top-right|center|bottom-left|bottom-center|bottom-right)$ ]] ;;
    layout.bar-width) in_range "$2" 32 56 ;;
    opacity.lock-dim) [[ $2 =~ ^(0|0\.[0-9]{1,2})$ ]] ;;
    lock.blur)        in_range "$2" 1 8 ;;
    kitty.font-size)    [[ $2 =~ ^([7-9]|1[0-9]|20)(\.[0-9]{1,2})?$ ]] ;;
    kitty.padding)      in_range "$2" 0 30 ;;
    kitty.cursor-shape) [[ $2 =~ ^(block|beam|underline)$ ]] ;;
    kitty.scrollback)   in_range "$2" 100 50000 ;;
    kitty.blink)        [[ $2 == 0 || $2 == 0.5 ]] ;;
    *) return 1 ;;
  esac
}
if $reset_tokens; then tokens='{}'; else tokens=$(jq -c '.tokens // {}' <<<"$cur"); fi
for kv in ${token_sets[@]+"${token_sets[@]}"}; do
  [[ $kv =~ ^([a-z.-]+)=([a-z0-9.-]+)$ ]] || die "--token wants NAME=VALUE: $kv"
  k=${BASH_REMATCH[1]} v=${BASH_REMATCH[2]}
  if [[ $v == default ]]; then tokens=$(jq -c --arg k "$k" 'del(.[$k])' <<<"$tokens"); continue; fi
  token_ok "$k" "$v" || die "bad token or value: $kv"
  tokens=$(jq -c --arg k "$k" --arg v "$v" '.[$k] = ($v | fromjson? // $v)' <<<"$tokens")
done

# ---- build and stage ----
mkdir -p -- "$cache"
stage=$(mktemp -d "$cache/stage.XXXXXX")
cleanup() { rm -f -- "$stage"/out/* "$stage"/out/.[!.]* "$stage"/palette.json 2>/dev/null || true
            rmdir -- "$stage/out" "$stage" 2>/dev/null || true; }
trap cleanup EXIT
mkdir -- "$stage/out"

pargs=()
while IFS= read -r kv; do pargs+=(--set "$kv"); done < <(jq -r 'to_entries[] | "\(.key)=\(.value)"' <<<"$ov")
[[ $fix == true ]] && pargs+=(--fix)
[[ $force == true ]] && pargs+=(--force)
"$root/palette.sh" "$variant" "$accent" "${pargs[@]}" >"$stage/palette.json" \
  || { note "variant $variant, accent $accent, overrides $ov"
       die "palette failed: these colours cannot meet the contrast floors; change them"; }

src=$(jq -r '.source // empty' <<<"$wp_json"); copy=$(jq -r '.copy // empty' <<<"$wp_json")
jq --arg w "$src" --arg ct "$cursor" --argjson cs "$cursor_size" --argjson fonts "$fonts" \
  --arg bp "$bar_pos" --argjson r "$radius" --argjson wo "$win_op" --argjson bo "$bar_op" --argjson tk "$tokens" \
  '.radius = $r | .opacity = {window: ($wo / 100), bar: ($bo / 100)} | .layout = {"bar-position": $bp}
   | .font = $fonts | .wallpaper = (if $w == "" then null else $w end) | .cursor = {theme: $ct, size: $cs}
   | reduce ($tk | to_entries[]) as $e (.; setpath($e.key | split("."); $e.value))' "$stage/palette.json" >"$stage/palette.tmp"
mv -f -- "$stage/palette.tmp" "$stage/palette.json"

mapfile -t apps < <(cd "$root/templates" && printf '%s\n' * )
RENDER_OUT=$stage/out "$root/render.sh" "$stage/palette.json" "${apps[@]}" >/dev/null || die "render failed"

# format checks (best effort: only where a checker exists; none touches the session)
chk() { local what=$1; shift; "$@" >/dev/null 2>&1 || die "format check failed: $what"; }
chk lock.sh bash -n "$stage/out/lock.sh"
chk quickshell.json jq empty "$stage/out/quickshell.json"
command -v luac >/dev/null && chk hyprland-theme.lua luac -p "$stage/out/hyprland-theme.lua"
command -v zsh >/dev/null && chk zsh-theme.zsh zsh -n "$stage/out/zsh-theme.zsh"
command -v rofi >/dev/null && chk rofi.rasi rofi -no-config -rasi-validate "$stage/out/rofi.rasi"

changed=()
for f in "$stage"/out/*; do
  b=${f##*/}
  [[ -f $gen/$b ]] && cmp -s -- "$f" "$gen/$b" || changed+=("$b")
done

pname=$(jq -r '.name' "$stage/palette.json")
printf 'palette   %s (variant %s, accent %s%s)\n' "$pname" "$variant" "$accent" \
  "$([[ $ov != '{}' ]] && printf ', overrides %s' "$ov")" >&2
printf 'wallpaper %s\n' "${src:-none}" >&2
jq -r '.source.warnings[]? | "warning   contrast " + .' "$stage/palette.json" >&2
printf 'changes   %d of %d files: %s\n' "${#changed[@]}" "${#apps[@]}" "${changed[*]:-none}" >&2

video=$(jq -r '.video // empty' <<<"$wp_json")
new_state=$(jq -c -n --arg video "$video" --arg variant "$variant" --arg accent "$accent" --arg wallpaper "$src" --arg copy "$copy" \
  --arg ct "$cursor" --argjson cs "$cursor_size" \
  --arg bp "$bar_pos" --argjson r "$radius" --argjson wo "$win_op" --argjson bo "$bar_op" \
  --argjson fonts "$fonts" --argjson tk "$tokens" --argjson ov "$ov" --argjson fix "$fix" --argjson force "$force" --slurpfile p "$stage/palette.json" '
  {variant: $variant, accent: $accent, wallpaper: (if $wallpaper == "" then null else $wallpaper end),
   copy: (if $copy == "" then null else $copy end),
   video: (if $video == "" then null else $video end), overrides: $ov, fix: $fix, force: $force,
   cursor: $ct, "cursor-size": $cs, fonts: $fonts, tokens: $tk,
   "bar-position": $bp, radius: $r, "window-opacity": $wo, "bar-opacity": $bo,
   palette: $p[0].name, "icon-theme": $p[0]["icon-theme"], hue: $p[0].source.hue}')

if $dry; then
  live=''   # a dry run never runs live steps, even with --live
  note "dry run: nothing written, nothing run"
  printf '%s\n' "$new_state" | jq . >&2
  tmp_state=$stage/state.tmp; printf '%s\n' "$new_state" >"$tmp_state"; state=$tmp_state live_steps
  rm -f -- "$tmp_state"
  exit 0
fi

# ---- apply: snapshot, move changed files, write state ----
mkdir -p -- "$prev" "$gen"   # generated/ is untracked: absent on a new install
for f in "$gen"/*; do [[ -f $f ]] && cp -p -- "$f" "$prev/${f##*/}"; done
if [[ -f $state ]]; then cp -p -- "$state" "$prev/current.json"; rm -f -- "$prev/NO_STATE"; else rm -f -- "$prev/current.json"; : >"$prev/NO_STATE"; fi
for b in "${changed[@]}"; do mv -f -- "$stage/out/$b" "$gen/$b"; done
printf '%s\n' "$new_state" | jq . >"$stage/state.tmp"
mv -f -- "$stage/state.tmp" "$state"
note "wrote ${#changed[@]} files to $gen; previous output in $prev (--rollback)"

live_steps
