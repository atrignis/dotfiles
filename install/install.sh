#!/usr/bin/env bash
# Set up these dotfiles on an Arch install, from a TTY. Safe to run again.
#
# Usage: install/install.sh [--dry-run] [--yes] [--only STEP[,STEP...]]
# Steps: preflight packages aur files machine theme zsh services session
#
# Changes: installs packages (sudo pacman, asks), copies the repo into ~/.config,
# writes ~/.zshrc, enables a few services. Anything it would replace is first
# moved or copied to ~/.config/.backups/install-<time>/. Nothing is deleted.
# Never asks for, reads or stores a password or a Wi-Fi key (sudo does its own).
# --yes takes every default; defaults never switch the network or login setup.
set -euo pipefail

src=$(cd -- "$(dirname -- "$0")/.." && pwd)
conf=$HOME/.config
stamp=$(date +%Y%m%d-%H%M%S)
backup=$conf/.backups/install-$stamp
dry=false yes=false only=''
failed=() notes=()

while (( $# )); do
  case $1 in
    --dry-run) dry=true ;;
    --yes) yes=true ;;
    --only) (( $# >= 2 )) || { echo '--only needs a step' >&2; exit 2; }; only=$2; shift ;;
    *) sed -n 4,5p "$0" | sed 's/^# \?//' >&2; exit 2 ;;
  esac
  shift
done

say()  { printf '\n==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; notes+=("$*"); }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
run()  { if $dry; then printf '  would run: %s\n' "$*"; else "$@"; fi; }
wants() { [[ -z $only || ,$only, == *,"$1",* ]]; }
ask() { # QUESTION DEFAULT(y|n)
  local a=$2
  if ! $yes && ! $dry; then
    read -r -p "$1 [$([[ $2 == y ]] && echo Y/n || echo y/N)] " a || a=''
    a=${a:-$2}
  fi
  [[ $a == [yY]* ]]
}
list() { grep -vE '^\s*(#|$)' "$src/install/packages/$1.txt"; }
# move or copy something aside before it is replaced
keep() { # mv|cp PATH
  local op=$1 path=$2 rel=${2#"$HOME"/}
  [[ -e $path || -L $path ]] || return 0
  run mkdir -p -m 700 -- "$backup/$(dirname -- "$rel")"
  if [[ $op == mv ]]; then run mv -n -- "$path" "$backup/$rel"; else run cp -a -- "$path" "$backup/$rel"; fi
}

[[ $EUID -ne 0 ]] || die "run as your normal user, not root (it uses sudo where needed)"
[[ -f /etc/arch-release ]] || die "this is written for Arch Linux"

if wants preflight; then
  say "Preflight"
  command -v sudo >/dev/null || die "sudo is missing: as root, pacman -S sudo, then add your user to it"
  [[ ! -e /var/lib/pacman/db.lck ]] || die "pacman is locked (another install running?)"
  if ! $dry; then
    curl -fsS --max-time 15 -o /dev/null https://archlinux.org || die "no network. Wired: check the cable. Wi-Fi: 'nmcli device wifi connect NAME --ask', or 'iwctl' if NetworkManager is not running yet"
    free=$(df -Pk "$HOME" | awk 'NR == 2 { print int($4 / 1048576) }')
    (( free >= 8 )) || warn "only ${free} GiB free in $HOME; 8 GiB or more is advised"
  fi
  command -v jq >/dev/null || run sudo pacman -S --needed --noconfirm jq
fi

# What this PC has, for choosing packages (writes nothing).
command -v jq >/dev/null || die "jq is needed: sudo pacman -S jq"
hw=$(bash "$src/install/detect.sh" --print | sed -n '/^{/,/^}/p')
has() { jq -e "$1" >/dev/null <<<"$hw"; }
say "Hardware"
jq -r '"  \(.form), GPU: \(.gpus | join("+") | if . == "" then "unknown" else . end)",
       "  backlight: \(.backlight | if . == "" then "none" else . end), battery: \(.battery | if . == "" then "none" else . end)",
       "  Wi-Fi: \(.wifi), Bluetooth: \(.bluetooth), touchpads: \(.touchpads | length), screen: \(.screenWidth)x\(.screenHeight)"' <<<"$hw"
echo "  Wrong? Put corrections in ~/.config/machine.local.json (see install/README.md)."
if has '.gpus | index("nvidia")'; then
  warn "NVIDIA graphics: not set up by this script. Read install/NVIDIA.md."
  ask "Continue anyway?" y || exit 0
fi

if wants packages; then
  say "Packages (full system upgrade first, so nothing is half-updated)"
  groups=(core apps shell fonts)
  has '.backlight != ""' && groups+=(backlight)
  has '.bluetooth' && groups+=(bluetooth)
  has '.gpus | index("intel")' && groups+=(intel)
  has '.gpus | index("amd")' && groups+=(amd)
  mapfile -t pkgs < <(for g in "${groups[@]}"; do list "$g"; done | sort -u)
  run sudo pacman -Syu --needed "${pkgs[@]}" || die "pacman failed; fix that and run the script again"
  $dry || [[ -f /usr/share/hypr/stubs/hl.meta.lua ]] || die "this Hyprland has no Lua config support; update it first"
fi

if wants aur; then
  say "AUR packages"
  work=$HOME/.cache/dotfiles-aur
  run mkdir -p -- "$work"
  while read -r name <&3; do
    pacman -Qq "$name" >/dev/null 2>&1 && continue
    if [[ ! -d $work/$name/.git ]]; then
      run git clone --depth 1 "https://aur.archlinux.org/$name.git" "$work/$name" || { failed+=("AUR $name"); continue; }
    fi
    if ! $dry && ! $yes && ask "Read the PKGBUILD of $name first?" n; then "${PAGER:-less}" "$work/$name/PKGBUILD"; fi
    if $dry; then printf '  would run: makepkg -si in %s\n' "$work/$name"
    else (cd -- "$work/$name" && makepkg -si --needed) || failed+=("AUR $name"); fi
  done 3< <(list aur)
fi

if wants files; then
  say "Files into ~/.config"
  if [[ $src == "$conf" ]]; then
    echo "  already in place"
  else
    [[ -d $src/.git ]] || die "$src is not a git checkout"
    if [[ -d $conf/.git ]]; then
      # a rerun: same project (shared first commit), else leave it alone
      first=$(git -C "$src" rev-list --max-parents=0 HEAD | head -n 1)
      git -C "$conf" cat-file -e "$first" 2>/dev/null ||
        die "~/.config is another git repository; move its .git away and run again"
      # only fill in files an interrupted run left out; never overwrite edits
      echo "  installed before (update with: git -C ~/.config pull)"
      while IFS= read -r -d '' f; do run git -C "$conf" checkout -q -- "$f"; done < <(git -C "$conf" ls-files -d -z)
    else
      run mkdir -p -- "$conf"
      while IFS= read -r -d '' f; do keep mv "$conf/$f"; done < <(git -C "$src" ls-files -z)
      run cp -a -- "$src/.git" "$conf/.git"
      run git -C "$conf" checkout -q -- .
    fi
  fi
fi
# from here on, work on the installed copy
if ! $dry && [[ -f $conf/theme/switch.sh ]]; then src=$conf; fi

if wants machine; then
  say "Per-machine files"
  run bash "$src/install/detect.sh"
fi

if wants theme; then
  say "Theme and settings"
  # the author's choices, only where this PC has none yet
  [[ -e $src/theme/current.json ]] || run cp -- "$src/theme/preset.json" "$src/theme/current.json"
  [[ -e $src/theme/fetch.json ]] || run cp -- "$src/theme/fetch.preset.json" "$src/theme/fetch.json"
  run bash "$src/theme/switch.sh" || failed+=("theme")
  if [[ -z $(jq -r '."input.kb_layout" // empty' "$src/hypr/user.json" 2>/dev/null) ]] && ! $dry; then
    layout=us,ara
    $yes || read -r -p "Keyboard layouts, comma separated [$layout]: " answer || answer=''
    layout=${answer:-$layout}
    bash "$src/hypr/scripts/settings.sh" set input.kb_layout "$(jq -Rn --arg v "$layout" '$v')" || failed+=("keyboard layout $layout")
  fi
  run bash "$src/hypr/scripts/settings.sh" regen || failed+=("hypr settings")
  run mkdir -p -- "$HOME/Pictures/Screenshots" "$conf/wallpapers" "$HOME/.local/share/applications"
  [[ -e $HOME/.local/share/applications/yazi-kitty.desktop ]] ||
    run cp -- "$src/hypr/system/yazi-kitty.desktop" "$HOME/.local/share/applications/"
fi

if wants zsh; then
  say "Zsh"
  omz=$HOME/.oh-my-zsh
  [[ -d $omz ]] || run git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$omz" || failed+=("oh-my-zsh")
  for p in zsh-syntax-highlighting zsh-autosuggestions; do
    [[ -d $omz/custom/plugins/$p || -d $omz/plugins/$p/.git ]] ||
      run git clone --depth 1 "https://github.com/zsh-users/$p.git" "$omz/custom/plugins/$p" || failed+=("$p")
  done
  if ! cmp -s "$src/zsh/zshrc" "$HOME/.zshrc"; then
    keep cp "$HOME/.zshrc"
    run cp -- "$src/zsh/zshrc" "$HOME/.zshrc"
  fi
  if [[ $(getent passwd "$USER" | cut -d: -f7) != */zsh ]] && ask "Make zsh your login shell?" y; then
    run chsh -s /usr/bin/zsh || failed+=("chsh")
  fi
fi

if wants services; then
  say "Services (take effect at the next boot; nothing running is stopped)"
  enabled() { systemctl is-enabled --quiet "$1" 2>/dev/null; }
  if ! enabled NetworkManager; then
    others=()
    for s in iwd systemd-networkd dhcpcd; do enabled "$s" && others+=("$s"); done
    if (( ${#others[@]} == 0 )); then
      run sudo systemctl enable NetworkManager || failed+=("NetworkManager")
    elif ask "Switch networking from ${others[*]} to NetworkManager? (needed by the Wi-Fi panel; after reboot, reconnect Wi-Fi with 'nmtui')" n; then
      run sudo systemctl enable NetworkManager || failed+=("NetworkManager")
      # disable without --now: stopping iwd can remove the wireless interface
      for s in "${others[@]}"; do run sudo systemctl disable "$s" || failed+=("disable $s"); done
    else
      warn "kept ${others[*]}: the network panel needs NetworkManager and will be empty"
    fi
  fi
  if has '.bluetooth'; then run sudo systemctl enable bluetooth || failed+=("bluetooth"); fi
  if enabled tlp; then warn "tlp is enabled: left power-profiles-daemon off (they conflict)"
  else run sudo systemctl enable power-profiles-daemon || failed+=("power-profiles-daemon"); fi
fi

if wants session; then
  say "Starting Hyprland"
  line='[[ -z $WAYLAND_DISPLAY && $XDG_VTNR == 1 ]] && exec start-hyprland'
  if grep -qF 'start-hyprland' "$HOME/.zprofile" 2>/dev/null; then
    echo "  ~/.zprofile already starts it"
  elif ask "Start Hyprland automatically when you log in on the first TTY?" n; then
    keep cp "$HOME/.zprofile"
    if $dry; then echo "  would add to ~/.zprofile: $line"; else printf '%s\n' "$line" >>"$HOME/.zprofile"; fi
  else
    echo "  start it by hand with: start-hyprland"
  fi
fi

say "Done$($dry && echo ' (dry run: nothing was changed)')"
(( ${#failed[@]} )) && printf 'FAILED: %s\n' "${failed[@]}"
(( ${#notes[@]} )) && printf 'note: %s\n' "${notes[@]}"
[[ -d $backup ]] && echo "Replaced files are in $backup"
cat <<'EOF'
Next:
  1. Reboot, log in, run: start-hyprland
  2. In a terminal (Super+T), once: bash ~/.config/install/first-login.sh
  3. Wallpapers: copy some into ~/.config/wallpapers, then
     bash ~/.config/theme/wallcache.sh prepare
EOF
(( ${#failed[@]} == 0 ))
