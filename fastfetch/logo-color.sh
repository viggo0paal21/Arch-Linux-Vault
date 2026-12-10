#!/usr/bin/env bash
# Made by wallust: paints the Arch logo for fastfetch in the accent color
cd ~/.config/fastfetch
magick archlinux-logo-source.png -fill '#FFFFFF' -colorize 100 archlinux-logo-white.png