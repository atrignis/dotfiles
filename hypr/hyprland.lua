require("configs.environment")
require("configs.monitors")
require("configs.input")
require("configs.settings")
require("configs.decoration")
require("configs.theme")       -- colours, borders, gaps, blur, motion, cursor: theme/templates/hyprland-theme.lua
require("configs.autostart")
require("configs.keybinds")
require("configs.wrules")
require("configs.user")        -- generated from the settings window (scripts/settings.sh); wins over the above

-- This PC only (monitor rules, extra env): configs/local.lua, never tracked.
local here = os.getenv("HOME") .. "/.config/hypr/configs/local.lua"
local file = io.open(here)
if file then
  file:close()
  require("configs.local")
end
