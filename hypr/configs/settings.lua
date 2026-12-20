------------------
---- SETTINGS ----
------------------

-- Misc
hl.config({
    misc = {
        -- awww draws the wallpaper: skip Hyprland's own
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
    },
})

-- XWayland
hl.config({
    xwayland = {
        enabled = true,
        force_zero_scaling = true,
    },
})
