---------------------
---- KEYBINDINGS ----
---------------------

local scripts_dir = os.getenv("HOME") .. "/.config/hypr/scripts"

local terminal = "kitty"
local fileManager = "kitty -T yazi yazi"
local browser = "firefox"
local screenshot = scripts_dir .. "/screenshot.sh"
local menu = scripts_dir .. "/menu.sh"   -- every rofi menu

local mainMod = "SUPER"
local shiftMod = "SUPER + SHIFT"

-- see https://wiki.hypr.land/Configuring/Basics/Binds/ for more

hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(shiftMod .. " + C", hl.dsp.exit())
-- Lock: swaylock on the blurred wallpaper (theme/templates/lock.sh), works without hypridle
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("bash ~/.config/theme/generated/lock.sh"))

-- Programs
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + F", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("hyprpicker -a"))

-- Rofi
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu .. " apps"))
hl.bind(shiftMod .. " + R", hl.dsp.exec_cmd(menu .. " run"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(menu .. " clip"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(menu .. " emoji"))
hl.bind(shiftMod .. " + E", hl.dsp.exec_cmd(menu .. " math"))
hl.bind(mainMod .. " + Tab", hl.dsp.exec_cmd(menu .. " windows"))

-- Layout
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + CTRL + F", hl.dsp.window.float({ action = "toggle" }))

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i}))
    hl.bind(shiftMod .. " + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad (special workspace)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(shiftMod .. " + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })

-- Per machine (install/detect.sh): brightness keys only where there is a
-- backlight, the touchpad toggle only where there is a touchpad.
local found, machine = pcall(require, "configs.machine")
if not found then machine = {} end

if machine.backlight and machine.backlight ~= "" then
  local step = machine.brightness_step
  local set = "brightnessctl -d " .. machine.backlight .. " -n" .. machine.brightness_min .. " set "
  local refresh = " && qs ipc call brightness refresh"
  hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(set .. (step:sub(-1) == "%" and "+" .. step or step .. "+") .. refresh), { locked = true, repeating = true })
  hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(set .. step .. "-" .. refresh), { locked = true, repeating = true })
end

-- Touchpad toggle
local pads = machine.touchpads or {}
if #pads > 0 then
  local function touchpads(enabled)
    local calls = {}
    for _, name in ipairs(pads) do
      calls[#calls + 1] = "hl.device({ name = \"" .. name .. "\", enabled = " .. tostring(enabled) .. " })"
    end
    return hl.dsp.exec_cmd("hyprctl eval '" .. table.concat(calls, " ") .. "'")
  end
  hl.bind(mainMod .. " + CTRL + M", touchpads(false))
  hl.bind(shiftMod .. " + CTRL + M", touchpads(true))
end

-- Screenshots: copied and saved to ~/Pictures/Screenshots (scripts/screenshot.sh)
hl.bind("print", hl.dsp.exec_cmd(screenshot .. " screen"))
hl.bind(mainMod .. " + print", hl.dsp.exec_cmd(screenshot .. " area"))
hl.bind("SHIFT + print", hl.dsp.exec_cmd(screenshot .. " active"))
hl.bind(shiftMod .. " + print", hl.dsp.exec_cmd(screenshot .. " edit"))
hl.bind(mainMod .. " + CTRL + print", hl.dsp.exec_cmd("qs ipc call panel toggle screenshot"))
