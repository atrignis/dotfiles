-- Control panel and volume meter for mpv 0.42.0, replacing the built-in OSC (osc=no).
-- Colours and sizes: script-opts/panel.conf (generated from the theme tokens).
-- Event-driven: nothing is observed per frame or drawn while both are hidden.

local options = require "mp.options"

local o = {
    base = "#101513", surface = "#161B19", raised = "#1F2522", text = "#E1E6E3",
    muted = "#98A39D", accent = "#6FC3A0", on_accent = "#0E1311", track = "#36403B",
    border = "#36403B", border_active = "#6FC3A0", warning = "#DDB463",
    font = "sans-serif", icon_font = "Symbols Nerd Font Mono",
    size_ui = 13, size_title = 15, alpha = 20, margin = 8, pad = 16,
    line_inner = 2, line_gap = 3, line_outer = 2,
    hide_after = 2.0, volume_hide_after = 1.2, max_width = 900,
}
options.read_options(o, "panel")

local function glyph(cp) -- UTF-8 for code points above U+FFFF
    return string.char(240 + math.floor(cp / 262144), 128 + math.floor(cp / 4096) % 64,
        128 + math.floor(cp / 64) % 64, 128 + cp % 64)
end
local icon = {
    play = glyph(0xF040A), pause = glyph(0xF03E4), prev = glyph(0xF04AE), next = glyph(0xF04AD),
    high = glyph(0xF057E), mid = glyph(0xF0580), low = glyph(0xF057F), mute = glyph(0xF075F),
    subs = glyph(0xF0A16), audio = glyph(0xF075A), menu = glyph(0xF035C),
    full = glyph(0xF0293), unfull = glyph(0xF0294),
}

local overlay = mp.create_osd_overlay("ass-events")
local mouse = { x = -1, y = -1, hover = false }
local show = { panel = false, volume = false }
local zones = {}      -- clickable areas of the last draw
local drag = nil      -- "seek" or "volume" while the button is held
local bound = false
local watching_time = false
local last_time_key = nil
local timers = {}
local render

-- ---- drawing ----
local out

local function colour(hex) -- #RRGGBB -> ASS BBGGRR
    return hex:sub(6, 7) .. hex:sub(4, 5) .. hex:sub(2, 3)
end

-- \4a&HFF& on every event: theme.conf sets osd-border-style=background-box for
-- mpv's messages, which would otherwise box every shape and label drawn here.
local function rect(x, y, w, h, c, a)
    if w <= 0 or h <= 0 then return end
    x, y, w, h = math.floor(x), math.floor(y), math.floor(w), math.floor(h)
    out[#out + 1] = string.format(
        "{\\an7\\pos(0,0)\\bord0\\shad0\\4a&HFF&\\1c&H%s&\\1a&H%02X&\\p1}m %d %d l %d %d %d %d %d %d{\\p0}",
        colour(c), a or 0, x, y, x + w, y, x + w, y + h, x, y + h)
end

local function escape(s)
    return (s:gsub("\\", "\\\239\187\191"):gsub("{", "\\{"):gsub("}", "\\}"):gsub("\n", " "))
end

local function text(x, y, an, s, size, c, font, extra)
    out[#out + 1] = string.format("{\\an%d\\pos(%d,%d)\\q2\\bord0\\shad0\\4a&HFF&\\fn%s\\fs%d\\1c&H%s&%s}%s",
        an, math.floor(x), math.floor(y), font or o.font, math.floor(size), colour(c), extra or "", s)
end

local function ring(x, y, w, h, t, c)
    rect(x, y, w, t, c)
    rect(x, y + h - t, w, t, c)
    rect(x, y + t, t, h - 2 * t, c)
    rect(x + w - t, y + t, t, h - 2 * t, c)
end

-- The design's double border (outer line, gap, inner line) around a surface fill.
local function frame(x, y, w, h, s)
    local a, g, b = o.line_outer * s, o.line_gap * s, o.line_inner * s
    ring(x, y, w, h, a, o.border)
    ring(x + a, y + a, w - 2 * a, h - 2 * a, g, o.base)
    ring(x + a + g, y + a + g, w - 2 * (a + g), h - 2 * (a + g), b, o.border_active)
    local t = a + g + b
    rect(x + t, y + t, w - 2 * t, h - 2 * t, o.surface, o.alpha)
    return t
end

local function zone(name, x, y, w, h)
    zones[#zones + 1] = { name = name, x = x, y = y, w = w, h = h }
end

local function inside(z)
    return mouse.hover and mouse.x >= z.x and mouse.x < z.x + z.w and mouse.y >= z.y and mouse.y < z.y + z.h
end

local function zone_at()
    for i = #zones, 1, -1 do
        if inside(zones[i]) then return zones[i] end
    end
end

local function find_zone(name)
    for _, z in ipairs(zones) do
        if z.name == name then return z end
    end
end

local function clock(t)
    t = math.max(0, math.floor(t or 0))
    local h, m, sec = math.floor(t / 3600), math.floor(t / 60) % 60, t % 60
    if h > 0 then return string.format("%d:%02d:%02d", h, m, sec) end
    return string.format("%d:%02d", m, sec)
end

local function count_tracks(kind)
    local n = 0
    for _, t in ipairs(mp.get_property_native("track-list") or {}) do
        if t.type == kind then n = n + 1 end
    end
    return n
end

local function volume_icon()
    if mp.get_property_bool("mute") then return icon.mute end
    local v = mp.get_property_number("volume", 0)
    if v <= 0 then return icon.mute end
    return v < 34 and icon.low or v < 67 and icon.mid or icon.high
end

local function button(name, x, y, w, h, glyph_, s, primary, disabled)
    local hover = inside({ x = x, y = y, w = w, h = h }) and not disabled
    if primary then
        rect(x, y, w, h, o.accent)
        if hover then ring(x, y, w, h, 2 * s, o.text) end
    elseif hover then
        rect(x, y, w, h, o.raised)
        rect(x, y + h - 2 * s, w, 2 * s, o.accent)
    end
    text(x + w / 2, y + h / 2, 5, glyph_, 24 * s,
        disabled and o.track or primary and o.on_accent or o.text, o.icon_font)
    if not disabled then zone(name, x, y, w, h) end
end

local function draw_panel(W, H, s)
    local m, pad = o.margin * s, o.pad * s
    local t = (o.line_outer + o.line_gap + o.line_inner) * s
    local bw = math.min(W - 2 * m, o.max_width * s)
    local title_h, seek_h, btn_h, gap = 24 * s, 28 * s, 40 * s, 12 * s
    local with_title = H > 320 * s
    local bh = 2 * (t + pad) + seek_h + gap + btn_h + (with_title and title_h + gap or 0)
    local bx, by = (W - bw) / 2, H - m - bh
    frame(bx, by, bw, bh, s)
    zone("panel", bx, by, bw, bh)

    local x, y, w = bx + t + pad, by + t + pad, bw - 2 * (t + pad)
    local pos = mp.get_property_number("time-pos", 0)
    local dur = mp.get_property_number("duration", 0)
    local stamp = clock(pos) .. " / " .. (dur > 0 and clock(dur) or "--:--")

    if with_title then
        local stamp_w = 9 * s * #stamp
        local cy = y + title_h / 2
        text(x, cy, 4, escape(mp.get_property("media-title", "")), o.size_title * 1.35 * s, o.text, nil,
            string.format("\\b1\\clip(%d,%d,%d,%d)", math.floor(x), math.floor(y - 4 * s),
                math.floor(x + w - stamp_w - gap), math.floor(y + title_h + 4 * s)))
        text(x + w, cy, 6, stamp, o.size_ui * 1.3 * s, o.muted)
        y = y + title_h + gap
    end

    -- seek bar
    local th = 10 * s
    local ty = y + (seek_h - th) / 2
    local frac = dur > 0 and math.min(1, math.max(0, pos / dur)) or 0
    rect(x, ty, w, th, o.track)
    rect(x, ty, w * frac, th, o.accent)
    if dur > 0 then
        for _, c in ipairs(mp.get_property_native("chapter-list") or {}) do
            if c.time > 0 and c.time < dur then
                rect(x + w * c.time / dur - s, ty, 2 * s, th, o.surface)
            end
        end
        rect(x + w * frac - 3 * s, y + 2 * s, 6 * s, seek_h - 4 * s, o.text)
        zone("seek", x, y, w, seek_h)
    end
    local seek_zone = { x = x, y = y, w = w, h = seek_h }
    local bubble = dur > 0 and (drag == "seek" or (not drag and inside(seek_zone)))
    local bubble_x = math.min(x + w, math.max(x, mouse.x))
    y = y + seek_h + gap

    -- buttons: transport left, tools right
    local cell, sp = 40 * s, 4 * s
    local roomy = w >= 400 * s
    local cx = x
    if roomy then
        button("prev", cx, y, cell, btn_h, icon.prev, s)
        cx = cx + cell + 2 * sp
    end
    local paused = mp.get_property_bool("pause")
    button("play", cx, y, 64 * s, btn_h, paused and icon.play or icon.pause, s, true)
    cx = cx + 64 * s + 2 * sp
    if roomy then button("next", cx, y, cell, btn_h, icon.next, s) end

    local rx = x + w
    local function tool(name, g, disabled)
        rx = rx - cell
        button(name, rx, y, cell, btn_h, g, s, false, disabled)
        rx = rx - sp
    end
    tool("full", mp.get_property_bool("fullscreen") and icon.unfull or icon.full)
    if roomy then tool("menu", icon.menu) end
    tool("volume", volume_icon())
    tool("audio", icon.audio, count_tracks("audio") == 0)
    tool("subs", icon.subs, count_tracks("sub") == 0)

    if bubble then
        local label = clock((bubble_x - x) / w * dur)
        local lw, lh = (#label * 9 + 16) * s, 26 * s
        local lx = math.min(x + w - lw, math.max(x, bubble_x - lw / 2))
        local ly = by - lh - 4 * s
        rect(lx, ly, lw, lh, o.border_active)
        rect(lx + 2 * s, ly + 2 * s, lw - 4 * s, lh - 4 * s, o.surface)
        text(lx + lw / 2, ly + lh / 2, 5, label, o.size_ui * 1.3 * s, o.text)
    end
end

local function draw_volume(W, H, s)
    local m = o.margin * s
    local t = (o.line_outer + o.line_gap + o.line_inner) * s
    local bw = 72 * s
    local panel = find_zone("panel")
    local floor_y = panel and panel.y - m or H - m
    local bh = math.min(300 * s, floor_y - 2 * m)
    if bh < 130 * s then return end
    local bx, by = W - 3 * m - bw, m + (floor_y - m - bh) / 2
    frame(bx, by, bw, bh, s)

    local v = mp.get_property_number("volume", 0)
    local top = math.max(100, mp.get_property_number("volume-max", 130))
    local muted = mp.get_property_bool("mute")
    local cx = bx + bw / 2
    text(cx, by + t + 20 * s, 5, muted and "off" or string.format("%d", math.floor(v + 0.5)),
        20 * s * 1.1, o.text, nil, "\\b1")

    local tx, ty, tw = cx - 11 * s, by + t + 40 * s, 22 * s
    local th = bh - 2 * t - 84 * s
    rect(tx, ty, tw, th, o.track)
    local level = th * math.min(v, top) / top
    local normal = th * math.min(v, 100) / top
    rect(tx, ty + th - normal, tw, normal, muted and o.muted or o.accent)
    if level > normal then rect(tx, ty + th - level, tw, level - normal, muted and o.muted or o.warning) end
    if top > 100 then rect(tx - 5 * s, ty + th - th * 100 / top - s, tw + 10 * s, 2 * s, o.text) end
    text(cx, by + bh - t - 22 * s, 5, volume_icon(), 26 * s, muted and o.muted or o.text, o.icon_font)

    zone("meter", bx, by, bw, bh)
    zone("level", tx - 12 * s, ty, tw + 24 * s, th)
end

render = function()
    local W, H = mp.get_osd_size()
    zones = {}
    if not (show.panel or show.volume) or not W or W <= 0 or H <= 0 then
        overlay:remove()
        return
    end
    local s = mp.get_property_number("display-hidpi-scale", 1)
    out = {}
    if show.panel then draw_panel(W, H, s) end
    if show.volume then draw_volume(W, H, s) end
    overlay.res_x, overlay.res_y = W, H
    overlay.data = table.concat(out, "\n")
    overlay:update()
end

-- ---- visibility ----
local function on_time(_, pos)
    local dur = mp.get_property_number("duration", 0)
    -- redraw only when the shown second or the fill pixel changes
    local key = pos and (math.floor(pos) .. ":" .. math.floor(dur > 0 and pos / dur * 1000 or 0))
    if key ~= last_time_key then
        last_time_key = key
        render()
    end
end

local function watch_time(on)
    if on == watching_time then return end
    watching_time = on
    if on then
        mp.observe_property("time-pos", "number", on_time)
    else
        mp.unobserve_property(on_time)
    end
end

local bind_mouse

local function hide(which)
    show[which] = false
    if which == "panel" then watch_time(false) end
    render()
    bind_mouse()
end

local function arm(which, seconds)
    if timers[which] then timers[which]:kill() end
    timers[which] = mp.add_timeout(seconds, function()
        local held = which == "panel" and { "panel" } or { "meter", "volume" }
        for _, name in ipairs(held) do
            local z = find_zone(name)
            if drag or (z and inside(z)) then return end -- the next mouse move re-arms
        end
        hide(which)
    end)
end

local function reveal(which)
    show[which] = true
    if which == "panel" then watch_time(true) end
    arm(which, which == "panel" and o.hide_after or o.volume_hide_after)
    render()
    bind_mouse()
end

-- ---- mouse ----
local function seek_to_mouse(exact)
    local z = find_zone("seek")
    if not z then return end
    local frac = math.min(1, math.max(0, (mouse.x - z.x) / z.w))
    mp.commandv("no-osd", "seek", frac * 100, exact and "absolute-percent+exact" or "absolute-percent+keyframes")
end

local function volume_to_mouse()
    local z = find_zone("level")
    if not z then return end
    local top = math.max(100, mp.get_property_number("volume-max", 130))
    local frac = math.min(1, math.max(0, (z.y + z.h - mouse.y) / z.h))
    mp.set_property_number("volume", math.floor(frac * top + 0.5))
    mp.set_property_bool("mute", false)
end

local function open(binding)
    hide("panel")
    hide("volume")
    mp.commandv("script-binding", binding)
end

local actions = {
    play = function() mp.commandv("no-osd", "cycle", "pause") end,
    prev = function() mp.commandv("playlist-prev") end,
    next = function() mp.commandv("playlist-next") end,
    full = function() mp.commandv("cycle", "fullscreen") end,
    volume = function() mp.commandv("no-osd", "cycle", "mute") end,
    subs = function() open("select/select-sid") end,
    audio = function() open("select/select-aid") end,
    menu = function() open("select/menu") end,
}

local function click(event)
    if event.event == "down" or event.event == "press" then
        local z = zone_at()
        if not z then return end
        if z.name == "seek" then
            drag = "seek"
            seek_to_mouse(false)
        elseif z.name == "level" then
            drag = "volume"
            volume_to_mouse()
        elseif actions[z.name] then
            actions[z.name]()
        end
        if event.event == "press" then drag = nil end
    elseif event.event == "up" and drag then
        if drag == "seek" then seek_to_mouse(true) end
        drag = nil
        if show.panel then arm("panel", o.hide_after) end
        if show.volume then arm("volume", o.volume_hide_after) end
        render()
        bind_mouse()
    end
end

local function wheel(step)
    local z = zone_at()
    if z and (z.name == "volume" or z.name == "meter" or z.name == "level") then
        mp.commandv("no-osd", "add", "volume", step)
    elseif z and z.name == "seek" then
        mp.commandv("no-osd", "seek", step * 5 / 2)
    end
end

-- Take the mouse buttons only while the pointer is on the panel or the meter.
-- Forced bindings still let mpv drag the window, so switch that off meanwhile.
local window_dragging -- the user's value, kept while we override it
bind_mouse = function()
    local over = drag ~= nil or zone_at() ~= nil
    if over == bound then return end
    bound = over
    if over then
        window_dragging = mp.get_property_bool("window-dragging")
        mp.set_property_bool("window-dragging", false)
        mp.add_forced_key_binding("MBTN_LEFT", "panel-click", click, { complex = true })
        mp.add_forced_key_binding("MBTN_LEFT_DBL", "panel-dbl", function() end)
        mp.add_forced_key_binding("WHEEL_UP", "panel-up", function() wheel(2) end)
        mp.add_forced_key_binding("WHEEL_DOWN", "panel-down", function() wheel(-2) end)
    else
        mp.set_property_bool("window-dragging", window_dragging)
        for _, name in ipairs({ "panel-click", "panel-dbl", "panel-up", "panel-down" }) do
            mp.remove_key_binding(name)
        end
    end
end

mp.observe_property("mouse-pos", "native", function(_, p)
    if not p then return end
    local moved = p.x ~= mouse.x or p.y ~= mouse.y
    local left = mouse.hover and not p.hover
    mouse = { x = p.x, y = p.y, hover = p.hover }
    if left and not drag then
        hide("panel")
        hide("volume")
        return
    end
    if not (moved and p.hover) then return end
    if drag == "seek" then seek_to_mouse(false) elseif drag == "volume" then volume_to_mouse() end
    reveal("panel")
    local z = zone_at()
    if z and (z.name == "volume" or z.name == "meter" or z.name == "level") then reveal("volume") end
end)

-- ---- playback state ----
local seen = {} -- the first notification of each property is its initial value
local function on_change(name, handler)
    mp.observe_property(name, "native", function()
        if seen[name] then handler() else seen[name] = true end
    end)
end

on_change("volume", function() reveal("volume") end)
on_change("mute", function() reveal("volume") end)
on_change("pause", function() reveal("panel") end)
on_change("fullscreen", render)
mp.register_event("seek", function() reveal("panel") end)
mp.register_event("file-loaded", render)
mp.observe_property("osd-dimensions", "native", render)
