hl.config({
    input = {
        kb_layout = "us,ru",
        kb_options = "grp:alt_shift_toggle",
        follow_mouse = 1,
        sensitivity = 0.2,
        touchpad = {
            natural_scroll = true,
            scroll_factor = 0.4,
            tap_to_click = true,
            disable_while_typing = true,
            clickfinger_behavior = true,
        },
    },
})

-- В исходном конфиге свайп тремя пальцами был выключен.
-- hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
