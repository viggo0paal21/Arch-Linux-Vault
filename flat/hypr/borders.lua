-- borders.lua - window borders
--
--   * the active window has the accent border, inactive ones the darker solid
--     accent (border_dim in colors.lua, made by matugen)
--   * a single tiled window, or a maximized one, always has the darker inactive
--     border, also while it has the focus
--   * focus changes fade the border between the two colors
--
-- One moment needs extra care: when a second tiled window opens next to a
-- window that was alone, Hyprland takes the rule color (the darker one) away
-- from the old window and, in the same moment, fades its border starting from
-- the bright active color.
-- That is the short flash on the old window. So exactly then the fade is
-- paused (the old border gets the darker color at once - it had it before anyway)
-- and switched back on PAUSE_MS later. Every other focus change keeps fading.
--
-- The pause starts on "window.open_early": that event comes before Hyprland
-- moves the focus and rechecks the rules, so the old window is still the
-- active one. ("window.open" comes only at the very end, when the new window
-- is already focused - too late to see which window was there before.)
--
-- Loaded from hyprland.lua:  require("borders").setup({ colors = colors, tempo = tempo })

local M = {}

local PAUSE_MS = 200                  -- how long the fade stays off after such a window opened
local DEBUG    = false                -- true: write what happens to /tmp/borders.log

local function log(text)
    if not DEBUG then return end
    local f = io.open("/tmp/borders.log", "a")
    if f then
        f:write(os.date("%H:%M:%S "), text, "\n")
        f:close()
    end
end

-- true if `old` had the single-window border before `new` opened: it was the
-- only tiled window on its workspace, or it is maximized / fullscreen
local function was_alone(old, new)
    if not old or not new or old.address == new.address then return false end
    if old.floating or new.floating then return false end
    if not old.workspace or not new.workspace or old.workspace.id ~= new.workspace.id then return false end
    if (old.fullscreen or 0) ~= 0 then return true end
    for _, w in ipairs(hl.get_workspace_windows(old.workspace)) do
        if w.address ~= old.address and w.address ~= new.address and not w.floating and not w.hidden then
            return false      -- another tiled window was there: the old one had the normal border
        end
    end
    return true
end

function M.setup(opts)
    local colors = opts.colors
    local tempo  = opts.tempo or 1

    -- a single tiled window or a maximized one: always the darker inactive border, also
    -- while it has the focus. Only the color changes, the size stays 2 px: with
    -- border_size = 0 a lone window was 2 px bigger on every side and jumped by 2 px
    -- as soon as a second window opened.
    local single = colors.border_dim or colors.border_off
    hl.window_rule({ match = { float = false, workspace = "w[tv1]" }, border_color = single })
    hl.window_rule({ match = { float = false, workspace = "f[1]" },   border_color = single })

    -- the fade: soft start and end, about 0.2 s
    hl.curve("smartBorderFade", { type = "bezier", points = { {0.25, 0.1}, {0.25, 1} } })
    local fade = { leaf = "border", enabled = false, speed = 3 / tempo, bezier = "smartBorderFade" }
    hl.animation(fade)

    local pause_id = 0                -- counts the pauses, so only the newest one switches the fade back on

    hl.on("window.open_early", function(new)
        local old = hl.get_active_window()
        local quiet = was_alone(old, new)
        log(string.format("open %s (old: %s) -> %s", new and new.class or "?", old and old.class or "none",
                          quiet and "pause fade" or "fade as usual"))
        if not quiet then return end

        pause_id = pause_id + 1
        local this_pause = pause_id
        hl.animation({ leaf = "border", enabled = false })
        hl.timer(function()
            if this_pause ~= pause_id then return end   -- a newer window opened meanwhile: its timer does it
            hl.animation(fade)
            log("fade back on")
        end, { timeout = PAUSE_MS, type = "oneshot" })
    end)
end

return M
