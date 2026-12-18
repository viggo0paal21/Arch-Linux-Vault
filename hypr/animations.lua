local tempo = 3

hl.animation({ leaf = "global", enabled = true, speed = 8 / tempo, bezier = "default" })

-- ==== BORDER FIX ==== --
-- When a second window opens next to a window that was alone, Hyprland takes
-- the surface0 rule color away from the old window and fades its border
-- starting from the bright accent color. That is the short flash.
-- So exactly then the border fade is switched off for a moment.

local border_fade = { leaf = "border", enabled = true, speed = 8 / tempo, bezier = "default" }
hl.animation(border_fade)

-- true if `old` was the only tiled window on its workspace (or maximized) before `new` opened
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
			return false -- another tiled window was there: no flash
		end
	end
	return true
end

local pause_id = 0 -- counts the pauses, so only the newest one switches the fade back on

-- "open_early" comes before the focus moves, so the old window is still the active one
hl.on("window.open_early", function(new)
	if not was_alone(hl.get_active_window(), new) then
		return
	end

	pause_id = pause_id + 1
	local this_pause = pause_id
	hl.animation({ leaf = "border", enabled = false })
	hl.timer(function()
		if this_pause ~= pause_id then
			return
		end
		hl.animation(border_fade)
	end, { timeout = 200, type = "oneshot" })
end)

