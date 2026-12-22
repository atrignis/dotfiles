-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

local scripts_dir = os.getenv("HOME") .. "/.config/hypr/scripts"

-- The settings window can switch these off: configs/user.lua sets startup_off.
local function run(id, command)
  if not (startup_off and startup_off[id]) then hl.exec_cmd(command) end
end

-- borders-plus-plus always pops up "Initialized successfully!" and has no option
-- for it: take that one down. Its errors (version mismatch) stay on screen.
-- Global, because `hyprctl eval` calls it once the plugins are loaded.
function hide_plugin_success()
  for _, n in ipairs(hl.notification.get()) do
    local text = n:get_text() or ""
    if text:find("[borders-plus-plus]", 1, true) and text:find("successfully", 1, true) then n:dismiss() end
  end
end

hl.on("hyprland.start", function () 
  run("hyprpm", "hyprpm reload; hyprctl eval 'hide_plugin_success()'")  -- no -n: warnings/errors still notify; after a Hyprland update run `hyprpm update`
  -- blueman-applet is not autostarted (user 2026-11-30): blueman-manager D-Bus-
  -- activates it (with its pairing agent) when opened and stops it on close.
  run("wallpaper", "awww-daemon")
  run("video", "bash ~/.config/theme/video.sh --wait")  -- video wallpaper, if one is chosen
  run("hypridle", "hypridle")
  hl.exec_cmd("quickshell")
  run("cliphist-text", "wl-paste --type text --watch cliphist store")
  run("cliphist-image", "wl-paste --type image --watch cliphist store")
end)
