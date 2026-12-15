-- ==========================================================
--  _  ___   _____ ___ _      _   _  _ ___    _   _   _  _
-- | || \ \ / / _ \ _ \ |    /_\ | \| |   \  | | | | | |/_\
-- | __ |\ V /|  _/   / |__ / _ \| .` | |) | | |_| |_| / _ \
-- |_||_| |_| |_| |_|_\____/_/ \_\_|\_|___/  |____\___/_/ \_\
-- ==========================================================


-- ==== REQUIREMENTS ==== --
require("system") --Background stuff
require("performance") --Gaming, Mangohud, Latency, etc.

--matugen--
package.loaded["colors"] = nil
local ok, colors = pcall(require, "colors")
if not ok then colors = { border = "rgba(b0b0b0ff)", border_off = "rgba(b0b0b000)" } end



-- ==== VARIABLES ==== --
local mod = "SUPER"
local terminal = "kitty"
local filemanager = "nautilus"
local menu = "rofi -show drun"
local tempo = 1.25




-- ==== MONITOR ==== --
hl.monitor({ output = "DP-1", mode = "2560x1440@170", position = "auto", scale = "auto" })


-- ==== AUTOSTART ==== --
hl.on("hyprland.start", function()
hl.exec_cmd("waybar")
hl.exec_cmd("swaync")
hl.exec_cmd("awww-daemon")
hl.exec_cmd("sleep 1 && ~/.local/bin/wallpaper-restore")   -- letztes Wallpaper (Waypaper oder Linux Wallpaper Engine)
hl.exec_cmd("blueman-applet")
hl.exec_cmd("xsettingsd")   -- Theme/Schrift fuer X11-Programme (Zen, Datei-Dialog)
hl.exec_cmd("wl-paste --watch cliphist store")
hl.exec_cmd("swayosd-server")
end)



-- ==== WINDOW RULES ==== --
hl.window_rule({ match = { title  = "Noctis Mini Player" }, border_size = 0, })
--hl.window_rule({ match = { float = true }, border_size = 0 })
--hl.window_rule({ match = { class = "fl64.exe" }, suppress_event = "fullscreen maximize" })





-- ==== SETTINGS ==== --
hl.config({
    input = {
        kb_layout = "de"
    },
    general = {
        gaps_in = 10,
        gaps_out = { top = 5, right = 20, bottom = 20, left = 20 },
        border_size = 2,
        col = {
            active_border   = colors.border,
            inactive_border = colors.border_dim or "rgba(00000000)",
        },
        --==== FLOATING WINDOW SNAPPING ====--
        snap = {
            enabled      = false,
            window_gap   = 15,
            monitor_gap  = 15,
            respect_gaps = true,
        },
    },

        dwindle = {
        preserve_split = true,
        force_split    = 2,
    },

    decoration = {
        rounding = 15,
        shadow = {
            enabled        = false,
            range          = 12,                 -- how far the shadow reaches (px)
            render_power   = 3,                  -- how fast it fades: 1 = long and soft, 4 = short and hard
            offset         = { 0, 4 },           -- 4 px lower: light from above
            color          = "rgba(000000b3)",   -- active window: black at 70 %
            color_inactive = "rgba(00000066)",   -- inactive windows: black at 40 %
        },
        blur = {
            enabled = true,
            size = 2,                    -- sharp tinted glass
            passes = 0,
            contrast = 1.0,              -- neutral: no grey haze (default 0.8916)
            brightness = 1.0,            -- neutral: same brightness as without blur
            vibrancy = 0.0,              -- neutral: same colors as without blur
            noise = 0.0,                 -- no grain
            popups = true,   -- auch Rechtsklick- und Aufklapp-Menues (Popups) blurren
        }
    },

        quirks = {
        skip_non_kms_dmabuf_formats = true,
    },
})


-- ==== KEYBINDS ==== --
hl.bind(mod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mod .. " + E", hl.dsp.exec_cmd(filemanager))
hl.bind(mod .. " + C", hl.dsp.window.close())
hl.bind(mod .. " + S", hl.dsp.workspace.toggle_special("special1"))
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
--hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + M", hl.dsp.exit())
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd([[f=~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png; grim -g "$(slurp)" "$f" && wl-copy < "$f"]]))
hl.bind("Print", hl.dsp.exec_cmd([[f=~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png; grim "$f" && wl-copy < "$f"]]))
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + SHIFT + C", hl.dsp.window.kill())
hl.bind(mod .. " + SHIFT + V", hl.dsp.exec_cmd("cliphist list | rofi -dmenu -display-columns 2 | cliphist decode | wl-copy"))

hl.bind(mod .. " + SHIFT + left",  hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down" }))

-- move focus with the arrow keys (focus.lua: without the mouse cursor flashing up)
local focus = require("focus")
hl.bind(mod .. " + left",  function() focus.go("left") end)
hl.bind(mod .. " + right", function() focus.go("right") end)
hl.bind(mod .. " + up",    function() focus.go("up") end)
hl.bind(mod .. " + down",  function() focus.go("down") end)

hl.bind(mod .. " + L", hl.dsp.exec_cmd("pidof hyprlock || hyprlock"))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("swayosd-client --output-volume raise --max-volume 100"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("swayosd-client --output-volume lower"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true })

-- switch with neighbor
hl.bind(mod .. " + CTRL + left",  hl.dsp.window.swap({ direction = "left" }))
hl.bind(mod .. " + CTRL + right", hl.dsp.window.swap({ direction = "right" }))

for i = 1, 10 do 
    local key = i% 10
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i}))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end


-- ==== ANIMATIONS ==== --
hl.curve("wind",         { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.05} } })
hl.curve("winIn",        { type = "bezier", points = { {0.1, 1.1},  {0.1, 1.1}  } })
hl.curve("winOut",       { type = "bezier", points = { {0.3, -0.3}, {0, 1}      } })
hl.curve("liner",        { type = "bezier", points = { {1, 1},      {1, 1}      } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5},  {0.75, 1.0} } })

-- speed = Dauer in Zehntelsekunden. Geteilt durch tempo: tempo 1.5 = alles 1.5x schneller
hl.animation({ leaf = "windows",     enabled = true, speed = 6 / tempo,    bezier = "wind",   style = "slide" })
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 6 / tempo,    bezier = "winIn",  style = "slide" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 5 / tempo,    bezier = "winOut", style = "slide" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 5 / tempo,    bezier = "wind",   style = "slide" })
hl.animation({ leaf = "border",      enabled = true, speed = 1 / tempo,    bezier = "liner" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 30 / tempo,   bezier = "liner",  style = "loop" })
hl.animation({ leaf = "layers",      enabled = true, speed = 6 / tempo,    bezier = "wind",   style = "popin 90%" })
hl.animation({ leaf = "layersIn",    enabled = true, speed = 6 / tempo,    bezier = "winIn",  style = "popin 90%" })
hl.animation({ leaf = "layersOut",   enabled = true, speed = 5 / tempo,    bezier = "winOut", style = "popin 90%" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 5 / tempo,    bezier = "wind" })
hl.animation({ leaf = "fadeIn",      enabled = true, speed = 1.73 / tempo, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",     enabled = true, speed = 1.46 / tempo, bezier = "almostLinear" })
hl.animation({ leaf = "fade",        enabled = true, speed = 3.03 / tempo, bezier = "almostLinear" })

require("borders").setup({ colors = colors, tempo = tempo })

--====LAYER RULES====--
hl.layer_rule({ match = { namespace = "rofi" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ match = { namespace = "waybar" }, blur = true, blur_popups = true,ignore_alpha = 0 })
hl.layer_rule({ match = { namespace = "swaync-.*" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ match = { namespace = "swayosd" }, blur = true, ignore_alpha = 0 })

--====================================================================================--
--====================================================================================--

-- ===== Super + V: float the window, the first time at 5:3 in the center =====
local FLOAT_SHARE = 0.5      -- width = 50 % of the screen width
local already_floated = {}   -- memory: which windows have floated before

local function toggle_float()
    local w = hl.get_active_window()
    if not w then return end

    -- already floating -> back to normal tiling
    if w.floating then
        hl.dispatch(hl.dsp.window.float({ action = "unset" }))
        return
    end

    -- make it float
    hl.dispatch(hl.dsp.window.float({ action = "set" }))

    -- floated before? then do nothing else, Hyprland restores size and position by itself
    if already_floated[w.address] then return end
    already_floated[w.address] = true

    -- first time: resize to 5:3 and center it
    local m      = w.monitor
    local width  = math.floor(m.width / m.scale * FLOAT_SHARE)
    local height = math.floor(width * 3 / 5)

    hl.dispatch(hl.dsp.window.resize({ x = width, y = height, relative = false }))
    hl.dispatch(hl.dsp.window.center())
end

-- window closed -> remove it from memory
hl.on("window.close", function(w) already_floated[w.address] = nil end)

hl.bind(mod .. " + V", toggle_float)
--====================================================================================--
--====================================================================================--


hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")


--[[

--====================================================================================--
--====================================================================================--
-- ==== SMART GAPS: only 1 tiled window = no gaps, no border ==== --
hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })

hl.window_rule({ match = { float = false, workspace = "w[tv1]" }, rounding = 0,border_size = 0 })
hl.window_rule({ match = { float = false, workspace = "f[1]" }, rounding = 0, border_size = 0 })
--====================================================================================--
--====================================================================================--
]]



--==== SMART BORDERS: only 1 tiled window = no border ====--




