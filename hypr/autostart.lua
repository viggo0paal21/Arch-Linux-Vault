-- autostart.lua - programs at login (nothing about looks)

hl.on("hyprland.start", function()
	hl.exec_cmd("systemctl --user start hyprpolkitagent") -- password prompt for admin actions
	hl.exec_cmd("swaync") -- notifications (Super+Home scanout check)
	hl.exec_cmd("swayosd-server") -- volume popup (volume keys)
	hl.exec_cmd("wl-paste --watch cliphist store") -- clipboard history (Super+Shift+V)
end)
