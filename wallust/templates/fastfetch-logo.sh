{% from "strength" import s, g %}{% set c = color7 | rgb | split(",") | map("int") | list %}{% set s = s if (c | max) - (c | min) > g else 0 -%}
#!/usr/bin/env bash
# Made by wallust: paints the Arch logo for fastfetch in the accent color
cd ~/.config/fastfetch
magick archlinux-logo-source.png -fill '{{color7 | saturate(s)}}' -colorize 100 archlinux-logo-white.png