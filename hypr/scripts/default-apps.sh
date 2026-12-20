#!/usr/bin/env bash
# Default applications for the settings window (bash + jq + xdg-mime).
#
# Usage: hypr/scripts/default-apps.sh list            JSON: roles, current, choices
#        hypr/scripts/default-apps.sh set ROLE APP.desktop
#
# `set` first copies ~/.config/mimeapps.list to ~/.config/.backups/mimeapps/,
# then makes APP the default for those types of the role that it declares.
# One-shot; no daemon.
set -euo pipefail
shopt -s nullglob
die() { printf 'default-apps: %s\n' "$*" >&2; exit 1; }
for c in jq xdg-mime; do command -v "$c" >/dev/null || die "$c not found"; done

# id|label|types (the first one decides which apps are offered)
roles=(
  "browser|Web browser|x-scheme-handler/http x-scheme-handler/https text/html"
  "files|File manager|inode/directory"
  "editor|Text editor|text/plain"
  "image|Image viewer|image/png image/jpeg image/gif image/webp image/bmp"
  "video|Video player|video/mp4 video/x-matroska video/webm"
  "audio|Music player|audio/mpeg audio/flac audio/ogg"
  "pdf|PDF reader|application/pdf"
)
config=${XDG_CONFIG_HOME:-$HOME/.config}

# user entries override system ones with the same file name
declare -A files=()
for dir in /usr/share/applications "${XDG_DATA_HOME:-$HOME/.local/share}/applications"; do
  for f in "$dir"/*.desktop; do files[${f##*/}]=$f; done
done

# NAME<TAB>ID<TAB>;types; for every visible application
apps() {
  local id
  for id in "${!files[@]}"; do
    awk -v id="$id" '
      /^\[/ { main = ($0 == "[Desktop Entry]") }
      main && /^Name=/ && name == "" { name = substr($0, 6) }
      main && /^MimeType=/ { types = substr($0, 10) }
      main && /^(NoDisplay|Hidden)=true/ { hide = 1 }
      END { if (!hide && name != "" && types != "") printf "%s\t%s\t;%s;\n", name, id, types }
    ' "${files[$id]}"
  done | sort
}

case ${1:-} in
  list)
    all=$(apps)
    for role in "${roles[@]}"; do
      IFS='|' read -r id label types <<<"$role"
      main=${types%% *}
      current=$(xdg-mime query default "$main" 2>/dev/null) || current=''
      awk -F'\t' -v t=";$main;" 'index($3, t) { print $2 "\t" $1 }' <<<"$all" |
        jq -Rsc --arg id "$id" --arg label "$label" --arg cur "$current" \
          '{id: $id, label: $label, current: $cur, apps: [split("\n")[] | select(. != "") | split("\t") | {id: .[0], name: .[1]}]}'
    done | jq -sc . ;;
  set)
    (( $# == 3 )) || die "set ROLE APP.desktop"
    for role in "${roles[@]}"; do
      IFS='|' read -r id label types <<<"$role"
      [[ $id == "$2" ]] || continue
      [[ $3 =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*\.desktop$ && -n ${files[$3]:-} ]] || die "no such application: $3"
      declared=$(apps | awk -F'\t' -v a="$3" '$2 == a { print $3 }')
      chosen=()
      for t in $types; do [[ $declared == *";$t;"* ]] && chosen+=("$t"); done
      (( ${#chosen[@]} )) || die "$3 does not open ${label,,} files"
      if [[ -f $config/mimeapps.list ]]; then
        backup=$config/.backups/mimeapps/$(date +%Y%m%d-%H%M%S.%N)
        mkdir -p -m 700 -- "$backup"
        cp -a -- "$config/mimeapps.list" "$backup/"
      fi
      xdg-mime default "$3" "${chosen[@]}"
      exit 0
    done
    die "no such role: $2" ;;
  *) die "list | set ROLE APP.desktop" ;;
esac
