#!/usr/bin/env bash
# Build a palette from a variant and an accent (bash + jq; no engine).
#
# Usage: theme/palette.sh VARIANT ACCENT [--set ROLE=#RRGGBB]... [--fix] [--force]
#   VARIANT  dark | light | black: the hand-made reference palette in theme/palettes/
#   ACCENT   a preset in theme/accents.json, #RRGGBB (only its hue is used),
#            or hue:DEGREES (0..360, OKLCH)
#   --set    override one role after the palette is built (repeatable): a colour
#            role (base surface surface-raised border border-active text text-muted
#            accent on-accent selection success warning error info) or terminal.SLOT
#            (e.g. terminal.red). Unless set too, border-active and terminal.cursor
#            follow accent, terminal.background and surface-raised follow surface,
#            selection follows accent and base, terminal.foreground
#            follows text. ACCENT still tints the neutrals that are not overridden.
#   --fix    if the result misses a contrast floor, nudge the failing colour's
#            lightness (max 60 steps) until it passes
#   --force  print the palette even if floors are still missed (they are listed
#            in source.warnings and on stderr)
# Without --fix/--force a miss prints the failing pairs and exits 1, no palette.
# Prints the palette JSON on stdout; writes no file.
#
# Method: the reference palette's accent-tinted roles (neutrals, accent,
# border-active, selection, cursor) are rotated in OKLCH hue so the accent gets
# the requested hue; lightness and chroma stay as designed (chroma is reduced
# only if the colour leaves sRGB). Status colours and ANSI colours are fixed.
# A hue within 20 degrees of a status hue is pushed out of that zone.
# If the accent then misses a contrast floor, its lightness is nudged (dark:
# up, light: down) until it passes; if it still fails, nothing is printed.
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")" && pwd)
die() { printf 'palette: %s\n' "$*" >&2; exit 1; }
command -v jq >/dev/null || die "jq not found"
usage() { sed -n 4p "$0" | sed 's/^# //' >&2; exit 2; }
(( $# >= 2 )) || usage

variant=$1 accent=$2
shift 2
overrides=() fix=false force=false
while (( $# )); do
  case $1 in
    --set)   (( $# >= 2 )) || usage; overrides+=("$2"); shift 2 ;;
    --fix)   fix=true; shift ;;
    --force) force=true; shift ;;
    *) usage ;;
  esac
done
# role=#RRGGBB pairs -> JSON object (role validity is checked in jq)
ov='{}'
for kv in "${overrides[@]}"; do
  [[ $kv =~ ^([a-z0-9.-]+)=(#[0-9A-Fa-f]{6})$ ]] || die "--set wants role=#RRGGBB: $kv"
  ov=$(jq -c --arg k "${BASH_REMATCH[1]}" --arg v "${BASH_REMATCH[2]^^}" '.[$k] = $v' <<<"$ov")
done
[[ $variant == dark || $variant == light || $variant == black ]] || die "variant must be dark, light or black: $variant"
ref=$root/palettes/$variant.json
[[ -f $ref ]] || die "no reference palette: $ref"

out=$(jq -L "$root/lib" -n \
  --slurpfile ref "$ref" \
  --slurpfile presets "$root/accents.json" \
  --slurpfile tokens "$root/tokens.json" \
  --arg accent "$accent" \
  --argjson ov "$ov" --argjson fix "$fix" --argjson force "$force" '
include "color";

$ref[0] as $p | $presets[0] as $pre
| ($tokens[0].opacity["min-text-surface"]) as $op
| ($p.color.accent | hex2lch | .[2]) as $refhue

# requested hue, or null for the reference palette
| (if $accent | test("^#[0-9A-Fa-f]{6}$") then
     ($accent | hex2lch) as $l
     | if $l[1] < 0.03 then error("colour has no clear hue (chroma \($l[1] * 1000 | round / 1000)): \($accent)") else $l[2] end
   elif $accent | test("^hue:[0-9]+(\\.[0-9]+)?$") then
     ($accent[4:] | tonumber) as $h
     | if $h > 360 then error("hue must be 0..360: \($h)") else $h end
   elif $accent | startswith("$") | not and ($pre | has($accent)) then
     $pre[$accent] | if . == "reference" then null else . end
   else error("unknown accent (preset, #RRGGBB or hue:N): \($accent)") end) as $want

# keep the accent at least 20 degrees from the status hues of this palette
| ([$p.color.success, $p.color.warning, $p.color.error, $p.color.info] | map(hex2lch | .[2])) as $status
| def hdiff($a; $b): (($a - $b + 540) % 360) - 180;   # signed, -180..180 (integer-safe: inputs rounded)
  def push_out($h):
    reduce $status[] as $s ($h;
      hdiff(. | round; $s | round) as $d
      | if ($d | fabs) < 20 then (if $d >= 0 then $s + 20 else $s - 20 end) | (. + 360) % 360 else . end);
  ($want | if . == null then null else push_out(.) end) as $hue

| (if $hue == null then 0 else $hue - $refhue end) as $delta
| def rot: if $delta == 0 then . else hex2lch | .[2] += $delta | .[2] |= (if . >= 360 then . - 360 elif . < 0 then . + 360 else . end) | lch2hex end;

  ["base", "surface", "surface-raised", "border", "border-active", "text", "text-muted",
   "accent", "on-accent", "selection"] as $croles
| ["background", "foreground", "cursor", "black", "white", "bright-black", "bright-white"] as $troles
| $p
| reduce $croles[] as $r (.; .color[$r] |= rot)
| reduce $troles[] as $r (.; .terminal[$r] |= rot)

# contrast floors (tokens.schema.md): text 4.5, state lines 3
| def checks($c):
    [$c.surface, $c["surface-raised"], $c.base] as $bgs
    | [blend($c.surface; "#FFFFFF"; $op), blend($c.surface; "#000000"; $op)] as $tbgs
    | [ [ ($bgs + $tbgs)[] as $bg
          | ["text", "text-muted", "accent"][] as $fg
          | {pair: "\($fg)/\($bg)", r: contrast($c[$fg]; $bg), min: 4.5} ],
        {pair: "on-accent/accent", r: contrast($c["on-accent"]; $c.accent), min: 4.5},
        {pair: "text/selection",   r: contrast($c.text; $c.selection),       min: 4.5},
        {pair: "border-active/surface", r: contrast($c["border-active"]; $c.surface), min: 3} ]
    | flatten | map(select(.r < .min));
  def nudge: (if .variant == "light" then -0.01 else 0.01 end) as $step
    | (.color.accent | hex2lch | .[0] += $step | lch2hex) as $a
    | .color.accent = $a | .color["border-active"] = $a | .terminal.cursor = $a;

  [limit(1; (foreach range(31) as $_ ({pal: ., n: 0};
      if .n == 0 then .n = 1 else .pal |= nudge | .n += 1 end;
      .) | select(checks(.pal.color) | length == 0)))] as $ok
| if ($ok | length) == 0 then
    error("contrast floor missed after 30 nudges: \(checks(.color) | map("\(.pair) \(.r * 100 | round / 100)") | join(", "))")
  else $ok[0].pal end

# stage 2: --set overrides, then --fix / --force handling of the floors
| def setrole($k; $v):
    if ($k | contains(".")) then .terminal[($k | split(".")[1])] = $v else .color[$k] = $v end;
  def lmove($c; $d):
    $c | hex2lch | .[0] = ((.[0] + $d) | if . > 1 then 1 elif . < 0 then 0 else . end) | lch2hex;
  # one nudge for the colour that a failing pair blames
  def fixone($f):
    ($f.pair | split("/")) as [$fg, $bg]
    | (if .variant == "light" then -0.01 else 0.01 end) as $step
    | if $fg == "on-accent" then
        (if contrast("#000000"; .color.accent) >= contrast("#FFFFFF"; .color.accent) then -0.02 else 0.02 end) as $d
        | .color["on-accent"] = lmove(.color["on-accent"]; $d)
      elif $bg == "selection" then
        .color.selection = lmove(.color.selection; -$step)
      elif $fg == "accent" then
        .color.accent as $old | lmove($old; $step) as $n
        | .color.accent = $n
        | (if .color["border-active"] == $old then .color["border-active"] = $n else . end)
        | (if .terminal.cursor == $old then .terminal.cursor = $n else . end)
      elif $fg == "text" then
        .color.text as $old | lmove($old; $step) as $n
        | .color.text = $n
        | (if .terminal.foreground == $old then .terminal.foreground = $n else . end)
      else .color[$fg] = lmove(.color[$fg]; $step) end;
  def fixstep:
    . as $pal
    | (checks($pal.color) | unique_by(.pair | split("/") | if .[1] == "selection" then "selection" else .[0] end)) as $fl
    | reduce $fl[] as $f ($pal; fixone($f));
  ((.color | keys) + (.terminal | keys | map("terminal." + .))) as $allowed
| ($ov | keys - $allowed) as $bad
| if ($bad | length) > 0 then error("unknown role(s): \($bad | join(", "))") else . end
| (if ($ov | has("accent")) then .color["border-active"] = $ov.accent | .terminal.cursor = $ov.accent else . end
   | if ($ov | has("surface")) then .terminal.background = $ov.surface else . end
   | if ($ov | has("text")) then .terminal.foreground = $ov.text else . end
   | reduce ($ov | to_entries[]) as $e (.; setrole($e.key; $e.value))
   # Roles the picker does not offer follow the ones it does. surface-raised keeps
   # the reference lightness step from surface, flipped on mid-tones so
   # it moves away from the text instead of toward it.
   | if ($ov | has("surface")) and ($ov | has("surface-raised") | not) then
       (($p.color["surface-raised"] | hex2lch | .[0]) - ($p.color.surface | hex2lch | .[0])) as $d
       | ($ov.surface | hex2lch | .[0]) as $L
       | (if (.variant != "light" and $L >= 0.35) or (.variant == "light" and $L <= 0.65) then -$d else $d end) as $d
       | .color["surface-raised"] = lmove($ov.surface; $d)
     else . end
   | if (($ov | has("base")) or ($ov | has("accent"))) and ($ov | has("selection") | not) then
       .color.selection = blend(.color.accent; .color.base; 0.25)
     else . end
   | {pal: ., n: 0}
   | if $fix then
       reduce range(60) as $_ (.; if (checks(.pal.color) | length) == 0 then . else .pal |= fixstep | .n += 1 end)
     else . end) as $r
| (checks($r.pal.color)) as $left
| ($left | map("\(.pair) \(.r * 100 | round / 100) < \(.min)")) as $warn
| if ($left | length) > 0 and ($force | not) then
    error("contrast floor missed" + (if $fix then " after 60 fix steps" else " (use --fix or --force)" end) + ": \($warn | join(", "))")
  else $r.pal end
| .name = "\(.variant)-\($accent | ltrimstr("#") | sub(":"; "-"))\(if ($ov | length) > 0 then "-custom" else "" end)"
| .source = ({accent: $accent, hue: (if $hue == null then null else ($hue * 10 | round / 10) end),
             "lightness-nudges": ($ok[0].n - 1)}
            + (if ($ov | length) > 0 then {overrides: $ov, "fix-steps": $r.n, warnings: $warn} else {} end))
') || die "failed (variant $variant, accent $accent)"
jq -r '.source.warnings[]? | "palette: warning: contrast " + .' <<<"$out" >&2
printf '%s\n' "$out"
