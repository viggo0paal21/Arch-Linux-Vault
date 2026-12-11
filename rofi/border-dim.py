#!/usr/bin/env python3
# Writes ~/.config/rofi/border-dim.rasi = the darker solid accent of Hyprland's
# inactive window border, for rofi's border. rofi can't mix colors itself, so this
# does the same math as solid() in ~/.config/matugen/templates/hyprland.lua and
# takes the brightness from there. matugen runs it after every color change
# (post_hook of the rofi template in ~/.config/matugen/config.toml).
import os, re
home = os.path.expanduser('~')
colors = open(home + '/.config/rofi/colors.rasi').read()
accent = re.search(r'(?m)^\s*foreground:\s*#([0-9a-fA-F]{6})', colors).group(1)
template = open(home + '/.config/matugen/templates/hyprland.lua').read()
m = re.search(r'border_dim = solid\(([\d.]+)\)', template)
brightness = float(m.group(1)) if m else 0.45
dim = ''.join('%02x' % int(int(accent[i:i + 2], 16) * brightness + 0.5) for i in (0, 2, 4))
with open(home + '/.config/rofi/border-dim.rasi', 'w') as f:
    f.write('/* made by border-dim.py after every color change - do not edit */\n* {\n    border-dim: #' + dim + ';\n}\n')
