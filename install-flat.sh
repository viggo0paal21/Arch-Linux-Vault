#!/usr/bin/env bash
# install-flat.sh - puts the FLAT look of my rice onto this PC:
# solid "surface" color from the wallpaper instead of glass, square corners,
# JetBrainsMono everywhere, Adwaita cursor.
# Same as install.sh (glass), plus the files in flat/ on top. Options: see install.sh --help
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/viggo0paal21/Arch-Linux-Vault/main/install-flat.sh)
#   or from a copy of the vault:  ~/config-backup/install-flat.sh
here="$(dirname "$(readlink -f "${BASH_SOURCE[0]:-}")" 2>/dev/null)"
if [ -f "$here/install.sh" ]; then
    exec bash "$here/install.sh" --flat "$@"
fi
# started with curl: get install.sh, it downloads the whole vault itself
exec bash <(curl -fsSL https://raw.githubusercontent.com/viggo0paal21/Arch-Linux-Vault/main/install.sh) --flat "$@"
