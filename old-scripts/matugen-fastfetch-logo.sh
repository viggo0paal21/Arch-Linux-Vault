#!/usr/bin/env bash
# Made by matugen: paints the Arch logo for fastfetch in the accent color
cd ~/.config/fastfetch
magick archlinux-logo-source.png -fill '{{colors.primary.default.hex}}' -colorize 100 archlinux-logo-white.png