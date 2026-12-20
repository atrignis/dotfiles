# Install

For a fresh Arch install with a normal user who can use `sudo`, from a TTY.
Works for desktops and laptops; Intel or AMD graphics. NVIDIA: [NVIDIA.md](NVIDIA.md).

## Before you start
- About 8 GiB free.
- Network. Cable: nothing to do. Wi-Fi: `nmcli device wifi connect NAME --ask`,
  or `iwctl` then `station wlan0 connect NAME`.
- `curl` and `sudo` working.

## One command
```sh
curl -fsSL https://raw.githubusercontent.com/atrignis/dotfiles/main/install/bootstrap.sh | bash
```
To read it first:
```sh
curl -fsSLO https://raw.githubusercontent.com/atrignis/dotfiles/main/install/bootstrap.sh
less bootstrap.sh
bash bootstrap.sh
```
Preview without changing anything (after cloning):
`bash install/install.sh --dry-run`

## After it finishes
1. Reboot, log in, run `start-hyprland`.
2. Press Super+T and run `bash ~/.config/install/first-login.sh`.
3. Put wallpapers in `~/.config/wallpapers`, then run
   `bash ~/.config/theme/wallcache.sh prepare`. None are included.

## What it does
| Step | Changes |
|---|---|
| packages | `pacman -Syu` plus the lists in `packages/` that fit this PC |
| aur | builds `packages/aur.txt` with `makepkg` |
| files | puts the repo in `~/.config` |
| machine | writes `machine.json` for this PC |
| theme | renders colours, asks for keyboard layouts |
| zsh | Oh My Zsh, two plugins, `~/.zshrc` |
| services | enables NetworkManager, Bluetooth, power profiles |
| session | optionally starts Hyprland on TTY 1 |

Run one step again with `bash ~/.config/install/install.sh --only theme`.
Anything replaced is kept in `~/.config/.backups/install-<time>/`.

## Desktop and laptop
Features follow the hardware found, not the kind of PC: no battery means no
battery icon; no backlight means no brightness keys, slider or idle dimming; no
touchpad means no touchpad settings; no Bluetooth adapter means no icon.
External monitor brightness (DDC) is not supported.

## Corrections for one PC
- `~/.config/machine.local.json`: override detected values, then run
  `bash ~/.config/install/detect.sh`. Keys: `form`, `backlight`,
  `brightnessStep`, `brightnessMin`, `battery`, `batteryMode` (`percent` or
  `voltage`), `touchpads`, `screenWidth`, `screenHeight`.
- Battery stuck at or above 100 %: some gauges misreport only near full, which
  detection can miss. Put `{"batteryMode": "voltage"}` in `machine.local.json`.
- `~/.config/hypr/configs/local.lua`: monitor layout and environment, e.g.
  `hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "0x0", scale = 1 })`
- `~/.zshrc.local`: private shell lines.

## Troubleshooting
- Single window border: run `first-login.sh` again; after a Hyprland update run
  `hyprpm update`.
- Empty network panel: NetworkManager is not running
  (`systemctl status NetworkManager`).
- Undo: copy files back from the backup folder.

## Not tested yet
AMD, NVIDIA, desktop PCs, several monitors and a real fresh install. Please treat
those as unverified until someone has run them.
