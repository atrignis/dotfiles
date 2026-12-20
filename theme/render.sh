#!/usr/bin/env bash
# Render theme templates from tokens (bash + jq; no Python).
#
# Usage: theme/render.sh PALETTE APP [APP...]
#   PALETTE  a name in theme/palettes/ without .json (dark, light), or a path
#            to a palette file (contains a /), e.g. from theme/palette.sh
#   APP      a template in theme/templates/ (e.g. kitty.conf); output goes to
#            theme/generated/ (or $RENDER_OUT if set) under the same name.
#
# Placeholders: {{path.to.token}} or {{path.to.token|filter}}. A numeric path
# segment indexes a list ({{motion.easing.0}}). Booleans print as true/false.
# Filters: pt (px -> pt, x0.75), nohash (strip leading #),
#          alphahex (opacity 0..1 -> two hex digits, e.g. 0.92 -> EB),
#          percent (0..1 -> integer 0..100, e.g. 0.4 -> 40),
#          transparency (opacity 0..1 -> 0..255, 0 = opaque, e.g. 0.92 -> 20).
# Context: tokens.json merged with the palette. Top-level keys must not clash,
# except cursor, font, radius, opacity, layout, border, motion, blur, timeout, lock and kitty: theme/switch.sh overrides
# (parts of) them with the user's choices.
#
# fastfetch.jsonc also takes theme/fetch.json (Quickshell Fetch tab, optional):
# { "modules": [id, ...], "art": "name.txt" }, ids from theme/fetch-modules.json,
# art from ../fastfetch/. Without that file the template is used as written.
#
# Fails, writing nothing, on: unknown token, non-scalar value, unknown filter,
# leftover braces. Output is replaced only when its bytes change, so apps that
# watch files (Kitty auto-reload) are not touched needlessly.
# Engine-agnostic: no engine, no network, no live commands, no wallpaper.
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")" && pwd)
die() { printf 'render: %s\n' "$*" >&2; exit 1; }

command -v jq >/dev/null || die "jq not found"
(( $# >= 2 )) || { sed -n 4p "$0" | sed 's/^# //' >&2; exit 2; }

palette=$1; shift
if [[ $palette == */* ]]; then pal_file=$palette; else pal_file=$root/palettes/$palette.json; fi
[[ -f $pal_file ]] || die "no palette: $pal_file"
for app in "$@"; do
  [[ $app != */* && $app != .* ]] || die "bad template name: $app"
  [[ -f $root/templates/$app ]] || die "no template: $root/templates/$app"
done

# shellcheck disable=SC2016  # jq program, not shell expansions
program='
  ($t[0] | keys) as $tk | ($p[0] | keys) as $pk
  | ([$tk[] | . as $k | select($k != "$doc" and $k != "cursor" and $k != "font" and $k != "radius" and $k != "opacity" and $k != "layout" and $k != "border" and $k != "motion" and $k != "blur" and $k != "timeout" and $k != "lock" and $k != "kitty" and ($pk | any(. == $k)))]) as $clash
  | if ($clash | length) > 0 then error("palette keys clash with tokens.json: \($clash)") else . end
  | ($t[0] * $p[0] * {home: $ENV.HOME}) as $ctx   # {{home}}: for apps that expand no ~
  | def num: if type == "number" or type == "boolean" then tostring else . end;
    def value($k; $f):
      (try ($ctx | getpath($k | split(".") | map(tonumber? // .))) catch null) as $v
      | if $v == null then error("unknown token: \($k)")
        elif ($v | type) as $ty | ($ty == "object" or $ty == "array")
          then error("token is not a scalar (string, number, boolean): \($k)")
        elif $f == null then ($v | num)
        elif $f == "pt" then
          (if ($v | type) == "number" then ($v * 0.75 * 100 | round) / 100 | tostring
           else error("pt filter needs a number: \($k)") end)
        elif $f == "nohash" then
          (if ($v | type) == "string" and ($v | startswith("#")) then $v[1:]
           else error("nohash filter needs a #colour: \($k)") end)
        elif $f == "alphahex" then
          (if ($v | type) == "number" and $v >= 0 and $v <= 1
             then ($v * 255 | round) as $n | "0123456789ABCDEF" as $h
               | $h[($n / 16 | floor):($n / 16 | floor) + 1] + $h[($n % 16):($n % 16) + 1]
           else error("alphahex filter needs a number 0..1: \($k)") end)
        elif $f == "transparency" then
          (if ($v | type) == "number" and $v >= 0 and $v <= 1
             then ((1 - $v) * 255 | round | tostring)
           else error("transparency filter needs a number 0..1: \($k)") end)
        elif $f == "percent" then
          (if ($v | type) == "number" and $v >= 0 and $v <= 1
             then ($v * 100 | round | tostring)
           else error("percent filter needs a number 0..1: \($k)") end)
        else error("unknown filter: \($f)") end;
    $tpl
    | gsub("\\{\\{\\s*(?<k>[A-Za-z0-9_.-]+)\\s*(?:\\|\\s*(?<f>[A-Za-z0-9_-]+)\\s*)?\\}\\}"; value(.k; .f))
    | if test("\\{\\{|\\}\\}") then error("unresolved placeholder in output") else . end
'

gen=${RENDER_OUT:-$root/generated}   # RENDER_OUT: staging dir (theme/switch.sh)
mkdir -p -- "$gen"
tmps=()
cleanup() { (( ${#tmps[@]} )) && rm -f -- "${tmps[@]}"; return 0; }
trap cleanup EXIT

# Apply theme/fetch.json on top of the rendered template: rows (order, labels,
# formats, colours), box style, separator, widths and art. Colour values are a
# palette role name or #RRGGBB. No "command" modules are ever produced.
fetch_choices() { # FILE PALETTE
  local out=$1 pal=$2 art lines=0 art_dir=$root/../fastfetch
  art=$(jq -r '.art // ""' "$root/fetch.json") || die "cannot read $root/fetch.json"
  if [[ $art =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*\.txt$ && -f $art_dir/$art ]]; then
    lines=$(awk 'END { print NR }' "$art_dir/$art")
  else
    art=''
    lines=$(awk 'END { print NR }' "$art_dir/art.txt" 2>/dev/null) || lines=0
  fi
  jq --slurpfile c "$root/fetch-modules.json" --slurpfile u "$root/fetch.json" --slurpfile p "$pal" \
    --arg art "$art" --argjson lines "${lines:-0}" '
    $u[0] as $u
    | def colour($v):
        if ($v | type) != "string" then null
        elif ($v | test("^#[0-9A-Fa-f]{6}$")) then $v
        else $p[0].color[$v] // null end;
    def put($path; $v): if $v == null then . else setpath($path; $v) end;
    def num($v; $lo; $hi): if ($v | type) == "number" and $v >= $lo and $v <= $hi then ($v | floor) else null end;
    def row($id):
      if $id | test("^break(-|$)") then "break"
      elif $id | test("^dots(-|$)") then {type: "colors", symbol: ($u["dots-symbol"] // "circle")}
      elif $id | startswith("text-") then {type: "custom", format: (($u.texts[$id] // "") | if . == "" then " " else . end)}
      else ($c[0].modules[] | select(.id == $id) | .module)
        | ($u.rows[$id] // {}) as $r
        | put(["key"]; $r.key) | put(["format"]; $r.format | if . == "" then null else . end)
        | put(["keyColor"]; colour($r.keyColor)) | put(["outputColor"]; colour($r.outputColor))
      end;
    ($u.modules // $c[0].default) as $ids
    | [.modules[] | select(type == "object" and .type == "custom")] as $box
    | [.modules[] | select(type == "object" and .type == "title")] as $title
    | [$ids[] as $id | row($id)] as $info
    # the box lines of the template give the default colour and width
    | ($box[0].format | capture("^\\{#(?<c>#[0-9A-Fa-f]{6})\\}.(?<line>.*).$")) as $d
    | ($u.box // "single") as $style
    | ({single: "┌─┐└┘", rounded: "╭─╮╰╯", double: "╔═╗╚╝", heavy: "┏━┓┗┛", ascii: "+-+++"}[$style]) as $ch
    | (colour($u.colors.border) // $d.c) as $bc
    | (num($u["box-width"]; 4; 100) // ($d.line | length)) as $w
    | def line($l; $r): {type: "custom", format: "{#\($bc)}\($l)\($ch[1:2] * $w)\($r)"};
    (if $ch then [line($ch[0:1]; $ch[2:3])] else [] end) as $top
    | (if $ch then [line($ch[3:4]; $ch[4:5])] else [] end) as $bottom
    # centre the box beside the art: title and two box lines around the rows
    | ([(($lines - ($info | length) - 2) / 2 | floor), 0] | max) as $pad
    | .modules = [range($pad) | "break"] + (if $u.title == false then [] else $title end) + $top + $info + $bottom
    | put(["display", "separator"]; $u.separator)
    | put(["display", "key", "width"]; num($u["key-width"]; 1; 40))
    | put(["display", "percent", "type"]; num($u.percent; 1; 15))
    | put(["display", "color", "keys"]; colour($u.colors.keys))
    | put(["display", "color", "title"]; colour($u.colors.title))
    | put(["display", "color", "output"]; colour($u.colors.output))
    | reduce ("1", "2", "3", "4") as $n (.; put(["logo", "color", $n]; colour($u.colors["logo" + $n])))
    | put(["logo", "padding", "right"]; num($u.padding; 0; 20))
    | if $art != "" then .logo.source = "$HOME/.config/fastfetch/" + $art else . end
  ' "$out" >"$out.fetch" || { rm -f -- "$out.fetch"; die "bad $root/fetch.json"; }
  cat -- "$out.fetch" >"$out"
  rm -f -- "$out.fetch"
}

# Render everything first; write nothing if any template fails.
for app in "$@"; do
  tmp=$(mktemp -- "$gen/.$app.XXXXXX")
  tmps+=("$tmp")
  if ! err=$(jq -n -j --rawfile tpl "$root/templates/$app" \
        --slurpfile t "$root/tokens.json" --slurpfile p "$pal_file" "$program" 2>&1 >"$tmp"); then
    die "$app: ${err#jq: error (at <unknown>): }"
  fi
  if [[ $app == fastfetch.jsonc && -f $root/fetch.json ]]; then fetch_choices "$tmp" "$pal_file"; fi
done

i=0
for app in "$@"; do
  tmp=${tmps[i]}; i=$((i + 1))
  dst=$gen/$app
  if [[ -f $dst ]] && cmp -s -- "$tmp" "$dst"; then
    printf 'unchanged theme/generated/%s\n' "$app"
  else
    chmod 644 -- "$tmp"
    mv -f -- "$tmp" "$dst"
    printf 'wrote     theme/generated/%s\n' "$app"
  fi
done
