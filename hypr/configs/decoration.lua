--------------------
---- DECORATION ----
--------------------

-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
-- Colours, border sizes, gaps, rounding, opacity, blur and the borders-plus-plus
-- double border come from the theme: configs/theme.lua -> theme/generated/hyprland-theme.lua.
hl.config({
    general = {
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
    },

    decoration = {
        shadow = {
            enabled = false,
        },
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
    dwindle = {
        preserve_split = true,
    },
})
