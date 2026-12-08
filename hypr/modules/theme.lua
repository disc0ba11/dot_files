local colors = require("modules.colors")

hl.config({
    general = {
        col = {
            active_border = { colors = { colors.accent_soft, colors.accent }, angle = 270 },
            inactive_border = colors.inactive,
        },
        border_size = 1,
        gaps_in = 5,
        gaps_out = 12,
    },
    decoration = {
        rounding = 10,
        blur = { size = 0, passes = 1 },
    },
})

hl.animation({ leaf = "borderangle", enabled = true, speed = 100, bezier = "linear", style = "loop" })

-- Глобальная прозрачность окон была закомментирована в исходной теме.
-- hl.window_rule({ match = { class = ".*" }, opacity = "0.94 0.9 1.0" })
