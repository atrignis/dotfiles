# NVIDIA

**Untested.** These dotfiles were built on Intel graphics. The installer does not
touch NVIDIA drivers, kernel modules, the initramfs or the boot loader.

## Read first
- <https://wiki.archlinux.org/title/NVIDIA>: which driver fits your card
- <https://wiki.hypr.land/Nvidia/>: Hyprland's own notes

## In the Arch repositories (checked 2026-12-20)
| Package | What |
|---|---|
| `nvidia-open` | open kernel modules for the stock `linux` kernel |
| `nvidia-open-lts` | the same for `linux-lts` |
| `nvidia-open-dkms` | for other kernels; also needs the matching `*-headers` |
| `nvidia-utils` | user-space tools |
| `libva-nvidia-driver` | video decoding through VA-API |
| `nvidia-prime` | run one program on the NVIDIA card of a hybrid laptop |

Cards too old for the open modules need a legacy driver from the AUR; the Arch
wiki lists which.

## Environment variables
Put what the wikis above tell you in `~/.config/hypr/configs/local.lua`. It is
loaded last, applies to this PC only and is never committed:

```lua
-- hl.env("NAME", "value")
```

## Hybrid laptops
The desktop normally runs on the integrated GPU, which the installer sets up
(Intel or AMD packages). Get that working first, then add NVIDIA.

## If Hyprland will not start
Stay on the TTY, rename `local.lua`, and check
`Hyprland --verify-config -c ~/.config/hypr/hyprland.lua`.
