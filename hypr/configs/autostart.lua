-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

local scripts_dir = os.getenv("HOME") .. "/.config/hypr/scripts"

-- The settings window can switch these off: configs/user.lua sets startup_off.
local function run(id, command)
  if not (startup_off and startup_off[id]) then hl.exec_cmd(command) end
end

hl.on("hyprland.start", function () 
  run("hyprpm", "hyprpm reload")  -- no -n: warnings/errors still notify; after a Hyprland update run `hyprpm update`
  -- blueman-applet is not autostarted (user 2026-11-30): blueman-manager D-Bus-
  -- activates it (with its pairing agent) when opened and stops it on close.
  run("wallpaper", "awww-daemon")
  run("video", "bash ~/.config/theme/video.sh --wait")  -- video wallpaper, if one is chosen
  run("hypridle", "hypridle")
  hl.exec_cmd("quickshell")
  run("cliphist-text", "wl-paste --type text --watch cliphist store")
  run("cliphist-image", "wl-paste --type image --watch cliphist store")
end)
