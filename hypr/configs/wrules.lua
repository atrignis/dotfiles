----------------
---- WRULES ----
----------------

local function float_center(class)
    hl.window_rule({
        match = { class = class },
        float = true,
        center = true,
    })
end

hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})

float_center("xdg-desktop-portal-gtk")

-- Quickshell's settings window (quickshell/settings/SettingsWindow.qml)
hl.window_rule({
    name  = "desktop-settings",
    match = { title = "^Desktop settings$" },
    float  = true,
    center = true,
})

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})
