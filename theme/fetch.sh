#!/usr/bin/env bash
# Re-render only the Fastfetch config, with the colours in use, after
# theme/fetch.json changed (Quickshell Fetch tab). No live steps, and unlike
# switch.sh it leaves current.json and the rollback snapshot alone.
# Usage: theme/fetch.sh
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")" && pwd)
die() { printf 'fetch: %s\n' "$*" >&2; exit 1; }

cur='{}'; [[ -f $root/current.json ]] && cur=$(<"$root/current.json")
variant=$(jq -r '.variant // "dark"' <<<"$cur")
accent=$(jq -r '.accent // "green"' <<<"$cur")
args=()
while IFS= read -r kv; do args+=(--set "$kv"); done < <(jq -r '.overrides // {} | to_entries[] | "\(.key)=\(.value)"' <<<"$cur")
[[ $(jq -r '.fix // false' <<<"$cur") == true ]] && args+=(--fix)
[[ $(jq -r '.force // false' <<<"$cur") == true ]] && args+=(--force)

pal=$(mktemp)
trap 'rm -f -- "$pal"' EXIT
"$root/palette.sh" "$variant" "$accent" ${args[@]+"${args[@]}"} >"$pal" || die "palette failed"
"$root/render.sh" "$pal" fastfetch.jsonc
