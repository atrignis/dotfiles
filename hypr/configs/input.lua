---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us,ara",
        kb_variant = "",
        kb_model   = "pc105",
        kb_options = "grp:alt_shift_toggle",
        kb_rules   = "",

        numlock_by_default = true,

        repeat_rate = 40,
        repeat_delay = 600,
        follow_mouse = 1,

        -- -1.0 - 1.0, 0 means no modification.
        sensitivity = 0,

        touchpad = {
            natural_scroll = false,
            disable_while_typing = true,
            clickfinger_behavior = false,
            middle_button_emulation = true,
            tap_to_click = true,
            drag_lock = false,
        },
    },
})

-- The workspace swipe gesture is in configs/user.lua (settings window).
