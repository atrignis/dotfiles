#!/usr/bin/env bash
# Look at this PC's hardware and write what the config needs to know (bash + jq).
#
# Usage: install/detect.sh [--print]
#   writes  machine.json            (read by quickshell/theme/Machine.qml)
#           hypr/configs/machine.lua (read by the Hyprland config)
# Both are per machine and never tracked by git. To override a detected value,
# put it in machine.local.json (same keys); it wins and survives re-runs.
#
# Behaviour follows each capability, never the word "laptop": `form` only picks
# package groups and defaults. SYSROOT=DIR reads a fake /sys, /proc and /var
# tree instead (tests). Reads only; no root; no process left running.
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
sys=${SYSROOT:-}
command -v jq >/dev/null || { echo 'detect: jq not found' >&2; exit 1; }
shopt -s nullglob

read1() { local v=''; [[ -r $1 ]] && IFS= read -r v <"$1"; printf '%s' "$v"; }
# names we are willing to paste into shell commands and Lua
safe() { [[ $1 =~ ^[A-Za-z0-9][A-Za-z0-9:_.\ /+()-]*$ ]]; }

# ---- backlight: firmware, then platform, then raw (kernel's preference) ----
backlight='' best=0 bmax=0
for d in "$sys"/sys/class/backlight/*; do
  case $(read1 "$d/type") in firmware) rank=3 ;; platform) rank=2 ;; *) rank=1 ;; esac
  if (( rank > best )) && safe "${d##*/}"; then
    best=$rank backlight=${d##*/} bmax=$(read1 "$d/max_brightness")
  fi
done
# few hardware levels: step one level and allow 0; many: 5 % and never below 1
step='5%' min=1
if [[ $bmax =~ ^[0-9]+$ ]] && (( bmax > 0 && bmax <= 20 )); then step=1 min=0; fi

# ---- battery: a system battery, not a mouse or headset (scope Device) ----
battery='' mode=percent
for d in "$sys"/sys/class/power_supply/*; do
  [[ $(read1 "$d/type") == Battery && $(read1 "$d/scope") != Device ]] || continue
  safe "${d##*/}" || continue
  battery=${d##*/}
  # a fuel gauge reporting more charge than "full" gives a useless percentage
  now=$(read1 "$d/charge_now") full=$(read1 "$d/charge_full")
  [[ $now =~ ^[0-9]+$ && $full =~ ^[0-9]+$ && $full -gt 0 ]] && (( now > full * 105 / 100 )) && mode=voltage
  break
done
# Such gauges misreport only near full, so once seen, voltage mode is kept.
if [[ -f $root/machine.json ]] &&
   [[ $(jq -r '"\(.battery) \(.batteryMode)"' "$root/machine.json" 2>/dev/null) == "$battery voltage" ]]; then
  mode=voltage
fi

# ---- form ----
case $(read1 "$sys/sys/class/dmi/id/chassis_type") in
  8|9|10|11|14|30|31|32) form=laptop ;;
  3|4|5|6|7|13|15|16|17|23|24|35|36) form=desktop ;;
  *) [[ -n $battery ]] && form=laptop || form=desktop ;;
esac

# ---- touchpads, named the way Hyprland names devices ----
touchpads=()
if [[ -r $sys/proc/bus/input/devices ]]; then
  while IFS= read -r name; do
    [[ ${name,,} =~ touchpad|trackpad|glidepoint|synaptics|elantech ]] || continue
    name=${name,,}; name=${name// /-}
    safe "$name" && touchpads+=("$name")
  done < <(sed -n 's/^N: Name="\(.*\)"$/\1/p' "$sys/proc/bus/input/devices")
fi

# ---- radios ----
wifi=false bt=false
for d in "$sys"/sys/class/net/*; do [[ -d $d/wireless || -e $d/phy80211 ]] && wifi=true; done
for d in "$sys"/sys/class/bluetooth/hci*; do bt=true; done

# ---- graphics ----
gpus=()
for d in "$sys"/sys/bus/pci/devices/*; do
  [[ $(read1 "$d/class") == 0x03* ]] || continue
  case $(read1 "$d/vendor") in
    0x8086) gpus+=(intel) ;; 0x1002) gpus+=(amd) ;; 0x10de) gpus+=(nvidia) ;; *) gpus+=(other) ;;
  esac
done

# ---- largest connected screen (first listed mode is the preferred one) ----
width=0 height=0
for d in "$sys"/sys/class/drm/card*-*; do
  [[ $(read1 "$d/status") == connected ]] || continue
  m=$(read1 "$d/modes")
  [[ $m =~ ^([0-9]+)x([0-9]+) ]] || continue
  (( BASH_REMATCH[1] * BASH_REMATCH[2] > width * height )) && width=${BASH_REMATCH[1]} height=${BASH_REMATCH[2]}
done
(( width > 0 )) || width=1366 height=768

# ---- borders-plus-plus: only configure it once hyprpm has built it ----
borders=false
for f in "$sys"/var/cache/hyprpm/"${USER:-$(id -un)}"/*/borders-plus-plus.so; do borders=true; done

list() { (( $# )) && printf '%s\n' "$@" | jq -R . | jq -sc unique || printf '[]'; }
json=$(jq -n --arg form "$form" --arg backlight "$backlight" --arg step "$step" --argjson min "$min" \
  --arg battery "$battery" --arg mode "$mode" --argjson touchpads "$(list "${touchpads[@]}")" \
  --argjson wifi "$wifi" --argjson bt "$bt" --argjson gpus "$(list "${gpus[@]}")" \
  --argjson w "$width" --argjson h "$height" --argjson borders "$borders" \
  '{form: $form, backlight: $backlight, brightnessStep: $step, brightnessMin: $min,
    battery: $battery, batteryMode: $mode, touchpads: $touchpads, wifi: $wifi, bluetooth: $bt,
    gpus: $gpus, screenWidth: $w, screenHeight: $h, bordersPlus: $borders}')

if [[ -f $root/machine.local.json ]]; then
  json=$(jq -s '.[0] * .[1]' <(printf '%s' "$json") "$root/machine.local.json") \
    || { echo 'detect: machine.local.json is not valid JSON' >&2; exit 1; }
fi

lua=$(jq -r '
  def s: tostring | select(test("^[A-Za-z0-9:_. /+()%-]*$")) // "" | tojson;
  "-- GENERATED by install/detect.sh for this PC. Do not edit; see machine.local.json.",
  "return {",
  "    form = \(.form | s),",
  "    backlight = \(.backlight | s),",
  "    brightness_step = \(.brightnessStep | s),",
  "    brightness_min = \(.brightnessMin | floor),",
  "    touchpads = { \(.touchpads | map(s) | join(", ")) },",
  "    borders_plus = \(.bordersPlus == true),",
  "}"' <<<"$json")

if [[ ${1:-} == --print ]]; then printf '%s\n%s\n' "$json" "$lua"; exit 0; fi
printf '%s\n' "$json" >"$root/machine.json.tmp"
mv -f -- "$root/machine.json.tmp" "$root/machine.json"
printf '%s\n' "$lua" >"$root/hypr/configs/machine.lua.tmp"
mv -f -- "$root/hypr/configs/machine.lua.tmp" "$root/hypr/configs/machine.lua"
printf 'detect: %s, backlight %s, battery %s, gpu %s\n' "$form" "${backlight:-none}" "${battery:-none}" "${gpus[*]:-unknown}" >&2
