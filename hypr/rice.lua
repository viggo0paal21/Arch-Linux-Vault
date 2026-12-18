local colors = require("themes.mocha")

local accent = colors.lavender

hl.config({
    general = {
        border_size = 2,

        gaps_in = 10,
        gaps_out = { top = 10, right = 20, bottom = 20, left = 20 },

        col = {
			active_border = accent,
			inactive_border = colors.surface0,
        }
    },

    decoration = {

        rounding = 15,
    }
})

hl.window_rule({ match = { float = false, workspace = "w[tv1]" }, border_color = colors.surface0 })
hl.window_rule({ match = { float = false, workspace = "f[1]" },   border_color = colors.surface0 })