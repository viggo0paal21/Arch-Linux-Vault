-- misc.lua - everything that is not about looks

-- ==== MONITOR ==== --
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" }) -- any other monitor
hl.monitor({ output = "DP-1", mode = "2560x1440@170", position = "auto", scale = "auto" })

-- ==== CURSOR AND PORTALS ==== --
hl.env("XCURSOR_THEME", "breeze_cursors") -- Breeze Dark
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("GTK_USE_PORTAL", "1") -- needs xdg-desktop-portal-gtk
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("MANGOHUD", "1")

-- ==== AUTOSTART ==== --
hl.on("hyprland.start", function()
	hl.exec_cmd("systemctl --user start hyprpolkitagent") -- password prompt for admin actions
	hl.exec_cmd("swaync") -- notifications
	hl.exec_cmd("wl-paste --watch cliphist store") -- clipboard history
	hl.exec_cmd("waybar") -- status bar
	hl.exec_cmd("awww-daemon") -- wallpaper daemon
	hl.exec_cmd("sh -c 'sleep 1 && waypaper --restore'") -- last wallpaper
end)

-- ==== SETTINGS ==== --
hl.config({
	input = {
		kb_layout = "de",
		accel_profile = "flat", -- no mouse acceleration
		sensitivity = 0,
	},
	dwindle = {
		preserve_split = true,
		force_split = 2, -- new windows always right / below
	},
	general = {
		layout = "dwindle",
		allow_tearing = true, -- games may tear (less input lag)
	},
	render = {
		direct_scanout = true, -- fullscreen games bypass Hyprland
		cm_auto_hdr = 0, -- no automatic HDR
	},
	quirks = {
		skip_non_kms_dmabuf_formats = true, -- NVIDIA: direct scanout for native Wayland games
	},
	misc = {
		vrr = 2, -- G-Sync only in fullscreen
		force_default_wallpaper = 0, -- no Hyprland mascot
		enable_anr_dialog = false, -- no "Application Not Responding" window
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = "rgb(000000)",
	},
	cursor = {
		no_break_fs_vrr = 1, -- mouse movement doesn't break G-Sync
		no_hardware_cursors = 0, -- hardware cursor on
		min_refresh_rate = 48,
		hide_on_key_press = true, -- any key hides the cursor until the mouse moves
		no_warps = true, -- keyboard focus doesn't move the cursor
	},
})

-- ==== WINDOW RULES ==== --
-- apps can't maximize themselves
hl.window_rule({ name = "suppress-maximize-events", match = { class = ".*" }, suppress_event = "maximize" })

-- fixes dragging issues under XWayland
hl.window_rule({
	name = "fix-xwayland-drags",
	match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
	no_focus = true,
})

-- videos: no tearing, no G-Sync (otherwise it flickers)
hl.window_rule({
	name = "no-tearing-video",
	match = { class = "zen|crunchyroll|firefox" },
	no_vrr = true,
	immediate = false,
})

-- DOOM in real fullscreen
hl.window_rule({
	name = "doom-fullscreen",
	match = { class = "steam_app_379720" },
	fullscreen_state = "2 2",
})

-- hyprland-run window: bottom left, floating
hl.window_rule({
	name = "move-hyprland-run",
	match = { class = "hyprland-run" },
	move = "20 monitor_h-120",
	float = true,
})

-- ==== SCRIPT: FLOATING (Super + V) ==== --
-- first time: 5:3 in the center, half the screen width
-- after that: Hyprland remembers size and position
local FLOAT_SHARE = 0.5
local already_floated = {}

local function toggle_float()
	local w = hl.get_active_window()
	if not w then
		return
	end
	if w.floating then
		hl.dispatch(hl.dsp.window.float({ action = "unset" }))
		return
	end
	hl.dispatch(hl.dsp.window.float({ action = "set" }))
	if already_floated[w.address] then
		return
	end
	already_floated[w.address] = true
	local m = w.monitor
	local width = math.floor(m.width / m.scale * FLOAT_SHARE)
	local height = math.floor(width * 3 / 5)
	hl.dispatch(hl.dsp.window.resize({ x = width, y = height, relative = false }))
	hl.dispatch(hl.dsp.window.center())
end

hl.on("window.close", function(w)
	already_floated[w.address] = nil
end)

-- ==== SCRIPT: FOCUS (Super + arrows) ==== --
-- Hyprland's own focus fakes a mouse movement, so the hidden cursor flashes up.
-- Focusing a window by its address doesn't. So this looks for the neighbor itself.
-- focus the window in that direction: "left", "right", "up" or "down"
local function focus_go(dir)
	local active = hl.get_active_window()
	if not active or (active.fullscreen or 0) ~= 0 then
		hl.dispatch(hl.dsp.focus({ direction = dir }))   -- nothing focused or fullscreen: Hyprland's own way
		return
	end

	local a = { x = active.at.x, y = active.at.y, w = active.size.x, h = active.size.y }
	local best

	for _, w in ipairs(hl.get_windows()) do
		-- windows on the same workspace, or on the shown workspace of another monitor
		local same_ws   = w.workspace and active.workspace and w.workspace.id == active.workspace.id
		local other_mon = w.workspace and w.workspace.active and w.monitor and active.monitor
						  and w.monitor.id ~= active.monitor.id
		if w.address ~= active.address and w.visible and not w.hidden and (same_ws or other_mon) then
			local b = { x = w.at.x, y = w.at.y, w = w.size.x, h = w.size.y }
			-- gap: space between the two windows in that direction
			-- overlap: how much they lie next to each other on the other axis
			local gap, overlap
			if dir == "left" then
				gap, overlap = a.x - (b.x + b.w), math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
			elseif dir == "right" then
				gap, overlap = b.x - (a.x + a.w), math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
			elseif dir == "up" then
				gap, overlap = a.y - (b.y + b.h), math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
			else
				gap, overlap = b.y - (a.y + a.h), math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
			end
			-- nearest window wins, then the longer shared edge, then the one focused last
			if gap > -5 and overlap > 0 then
				local c = { address = w.address, gap = gap, overlap = overlap, history = w.focus_history_id or 0 }
				if not best or c.gap < best.gap
				   or (c.gap == best.gap and (c.overlap > best.overlap
					   or (c.overlap == best.overlap and c.history < best.history))) then
					best = c
				end
			end
		end
	end

	if best then
		hl.dispatch(hl.dsp.focus({ window = "address:" .. best.address }))
	else
		hl.dispatch(hl.dsp.focus({ direction = dir }))   -- nothing there (e.g. an empty other monitor): Hyprland's own way
	end
end

-- ==== PROGRAMS FOR THE KEYBINDS ==== --
local mod = "SUPER"
local terminal = "kitty"
local filemanager = "nautilus"
local menu = "rofi -show drun"


-- ==== QUIET WORKSPACE ==== --
local quiet = {}

hl.bind(mod .. " + X", function()
	local id = hl.get_active_workspace().id

	if quiet[id] then
		quiet[id]:set_enabled(not quiet[id]:is_enabled())
	else
		quiet[id] = hl.window_rule({
			match = { workspace = id, float = true },
			border_color = INACTIVE_BORDER,
		})
	end
end)
hl.on("window.close", function(w)
	local id = w.workspace and w.workspace.id
	if not quiet[id] then
		return
	end

	hl.timer(function()
		for _, other in ipairs(hl.get_windows({ floating = true })) do
			if other.workspace and other.workspace.id == id then
				return
			end
		end
		quiet[id]:set_enabled(false)
	end, { timeout = 300, type = "oneshot" })
end)




-- ==== KEYS: APPS ==== --
hl.bind(mod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mod .. " + E", hl.dsp.exec_cmd(filemanager))
hl.bind(mod .. " + L", hl.dsp.exec_cmd("pidof hyprlock || hyprlock"))

hl.bind(mod .. " + SHIFT + V", hl.dsp.exec_cmd("cliphist list | rofi -dmenu -display-columns 2 | cliphist decode | wl-copy"))
hl.bind(mod .. " + Home", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/check-direct-scanout"))

-- ==== KEYS: SCREENSHOTS ==== --
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd([[f=~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png; grim -g "$(slurp)" "$f" && wl-copy < "$f"]]))
hl.bind("Print", hl.dsp.exec_cmd([[f=~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png; grim "$f" && wl-copy < "$f"]]))

-- ==== KEYS: WINDOWS ==== --
hl.bind(mod .. " + C", hl.dsp.window.close())
hl.bind(mod .. " + SHIFT + C", hl.dsp.window.kill())
hl.bind(mod .. " + M", hl.dsp.exit())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mod .. " + V", toggle_float)
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + S", hl.dsp.workspace.toggle_special("special1"))
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- ==== KEYS: FOCUS / MOVE / SWAP ==== --
for _, dir in ipairs({ "left", "right", "up", "down" }) do
	hl.bind(mod .. " + " .. dir, function()
		focus_go(dir)
	end)
	hl.bind(mod .. " + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }))
end
hl.bind(mod .. " + CTRL + left", hl.dsp.window.swap({ direction = "left" }))
hl.bind(mod .. " + CTRL + right", hl.dsp.window.swap({ direction = "right" }))

-- ==== KEYS: VOLUME ==== --
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("swayosd-client --output-volume raise --max-volume 100"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("swayosd-client --output-volume lower"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true })

-- media keys (need playerctl)
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })

-- ==== KEYS: WORKSPACES 1-10 ==== --
for i = 1, 10 do
	local key = i % 10
	hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- ==== BORDER: single window stays grey ==== --
local grey = INACTIVE_BORDER or "rgba(595959aa)" -- INACTIVE_BORDER is set in hyprland.lua

hl.window_rule({ match = { float = false, workspace = "w[tv1]" }, border_color = grey })
hl.window_rule({ match = { float = false, workspace = "f[1]" }, border_color = grey })

-- ==== BORDER FADE FIX ==== --
-- When a second window opens next to a single one, the old window's border
-- flashes in the active color. So the border fade pauses for 200 ms then.
hl.curve("smartBorderFade", { type = "bezier", points = { { 0.25, 0.1 }, { 0.25, 1 } } })
local border_fade = { leaf = "border", enabled = true, speed = 2, bezier = "smartBorderFade" }
hl.animation(border_fade)

-- true if `old` was the only tiled window (or fullscreen) before `new` opened
local function was_alone(old, new)
	if not old or not new or old.address == new.address then
		return false
	end
	if old.floating or new.floating then
		return false
	end
	if not old.workspace or not new.workspace or old.workspace.id ~= new.workspace.id then
		return false
	end
	if (old.fullscreen or 0) ~= 0 then
		return true
	end
	for _, w in ipairs(hl.get_workspace_windows(old.workspace)) do
		if w.address ~= old.address and w.address ~= new.address and not w.floating and not w.hidden then
			return false
		end
	end
	return true
end

local pause_id = 0

hl.on("window.open_early", function(new)
	if not was_alone(hl.get_active_window(), new) then
		return
	end
	pause_id = pause_id + 1
	local this_pause = pause_id
	hl.animation({ leaf = "border", enabled = false })
	hl.timer(function()
		if this_pause == pause_id then
			hl.animation(border_fade)
		end
	end, { timeout = 200, type = "oneshot" })
end)