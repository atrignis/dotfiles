#!/usr/bin/env bash
# Run once inside Hyprland, in a terminal. Safe to run again.
#
# Changes: GTK and cursor settings (gsettings), builds and enables the
# borders-plus-plus Hyprland plugin (hyprpm asks for your password), re-detects
# the hardware and reloads Hyprland.
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
[[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || { echo 'run this inside Hyprland' >&2; exit 1; }
failed=()

bash "$root/theme/switch.sh" --live=cursor,gtk || failed+=("theme")

# plugin list and name: github.com/hyprwm/hyprland-plugins
if ! hyprpm list 2>/dev/null | grep -q hyprland-plugins; then
  hyprpm update && hyprpm add https://github.com/hyprwm/hyprland-plugins || failed+=("hyprpm add")
fi
hyprpm enable borders-plus-plus && hyprpm reload || failed+=("borders-plus-plus")

bash "$root/install/detect.sh" || failed+=("detect")
hyprctl reload >/dev/null || failed+=("reload")

if (( ${#failed[@]} )); then
  printf 'failed: %s\n' "${failed[@]}" >&2
  echo 'The desktop works without the plugin (single window border). Run again after fixing.' >&2
  exit 1
fi
echo 'Done.'
