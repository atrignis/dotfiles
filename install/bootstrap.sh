#!/usr/bin/env bash
# One-command start on a fresh Arch install:
#   curl -fsSL <raw URL of this file> | bash
# Installs git, clones the repo to ~/.local/share/dotfiles and runs
# install/install.sh. Everything is inside main(), called on the last line, so a
# cut-off download runs nothing.
set -euo pipefail

main() {
  local repo=${DOTFILES_REPO:-https://github.com/atrignis/dotfiles.git} branch=${DOTFILES_BRANCH:-main}
  local dir=$HOME/.local/share/dotfiles
  [[ $EUID -ne 0 ]] || { echo 'run as your normal user, not root' >&2; return 1; }
  [[ -f /etc/arch-release ]] || { echo 'this is written for Arch Linux' >&2; return 1; }
  [[ $repo != @*@ ]] || { echo 'no repository set: DOTFILES_REPO=<git url>' >&2; return 1; }
  # stdin is the download pipe: questions are read from the terminal
  { : </dev/tty; } 2>/dev/null || { echo 'no terminal: download this file and run it' >&2; return 1; }
  command -v git >/dev/null || sudo pacman -Syu --needed --noconfirm git </dev/tty
  if [[ -d $dir/.git ]]; then
    git -C "$dir" pull --ff-only
  else
    git clone --branch "$branch" "$repo" "$dir"
  fi
  bash "$dir/install/install.sh" "$@" </dev/tty
}

main "$@"
