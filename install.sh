#!/usr/bin/env bash
# ==========================================================================
#  install.sh - puts MY OWN rice from this vault onto an Arch Linux PC
#
#  My own setup, built and understood by me (state 13.12.2026):
#  Hyprland (Lua) + Waybar + rofi + kitty + fastfetch + starship + matugen,
#  Neovim with LazyVim,
#  GTK 3 with adw-gtk3-dark + my gtk.css, GTK 4 / libadwaita with my gtk.css.
#  The old AI-made rice is in legacy-ai/, installed by legacy-ai-help-version.sh.
#
#  1. installs the programs my configs need (pacman --needed, AUR via yay)
#  2. old AI rice still there (Quickshell & co.)? Moves it into the backup
#     folder so it can't start anymore (asks first, nothing is deleted)
#  3. backs up every file it is about to replace, then copies my config files;
#     my home folder (/home/viggo) in them becomes your home folder; another
#     Neovim config (not LazyVim) is moved into the backup as a whole
#  4. fits the rice to this PC: your monitors in hyprland.lua (outputs,
#     resolution, refresh rate, arrangement), the MangoHud FPS limit for your
#     refresh rate, Waypaper -> matugen, the folder for the lock screen picture,
#     the first accent color from the wallpaper on your screen
#  5. small extras (bluetooth at boot, Nautilus as file manager, GTK theme),
#     "ultra low latency" in every game: builds the Vulkan layer
#     low_latency_layer-noapi and adds its lines to /etc/environment
#
#  Not touched: ~/.zshrc, the SDDM theme, anything else in /etc.
#
#  Usage (as your normal user, NOT with sudo), just this one line:
#      bash <(curl -fsSL https://raw.githubusercontent.com/viggo0paal21/Arch-Linux-Vault/main/install.sh)
#  The script downloads the vault to ~/config-backup by itself (or updates it
#  if it is already there) and then installs from there.
#  Best started from a terminal inside Hyprland: then it reads your monitors
#  exactly (resolution + refresh rate) from Hyprland itself.
#
#  Or from an existing copy of the vault:
#      ~/config-backup/install.sh
#
#  Options:  --yes          no questions (the old rice is moved without asking)
#            --no-packages  only copy the files, install nothing
# ==========================================================================

set -euo pipefail
shopt -s dotglob nullglob

# ---- settings ------------------------------------------------------------

# Every program my configs need. pacman installs what it knows, anything it
# can't find is installed from the AUR with yay instead.
PACKAGES=(
    # Hyprland and its tools
    hyprland hyprpolkitagent
    hyprlock                           # lock screen (hypr/hyprlock.conf, looks like my old SDDM theme)
    xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    grim slurp wl-clipboard            # screenshots (Super + Shift + S area, Print whole screen) -> ~/Pictures/Screenshots + clipboard
    cliphist                           # clipboard history (Super + Shift + V, picked in rofi)
    swayosd                            # volume pop-up for the volume keys (swayosd/)
    # bar, launcher, notifications, terminal (all started in hypr/hyprland.lua)
    waybar rofi swaync kitty
    blueman bluez bluez-utils          # blueman-applet in the autostart (pairing agent, auto-connect)
    adw-bluetooth                      # Bluetooth window (libadwaita), click on the Waybar bluetooth module
    nm-wifi-gui                        # Wi-Fi GUI (libadwaita), click on the Waybar network module
    awww                               # wallpaper daemon (awww-daemon in the autostart)
    waypaper                           # wallpaper picker; after every change it runs sddm-wallpaper + matugen
    # terminal
    fastfetch starship
    btop                               # system monitor; theme "matugen" in the accent color (btop/, matugen/templates/btop.theme)
    # fonts: Inter for the interface (Waybar, rofi, GTK, Qt, hyprlock, Discord, riceoverview) with
    # JetBrainsMono Nerd Font Propo behind it for the icons, the normal JetBrainsMono Nerd Font in kitty;
    # Noto as fallback
    fontconfig noto-fonts inter-font ttf-jetbrains-mono-nerd
    # GTK and Qt look
    gtk3 gtk4 libadwaita
    adw-gtk-theme                      # GTK 3 theme adw-gtk3-dark (looks like libadwaita)
    adwaita-icon-theme                 # my icon theme "rice" takes everything except the folders from it
    breeze                             # mouse cursor breeze_cursors (hypr/system.lua)
    xsettingsd                         # theme for X11 apps (Zen runs on XWayland)
    qt6ct qt6-wayland                  # QT_QPA_PLATFORMTHEME=qt6ct (hypr/system.lua), my Qt look in qt6ct/
    # apps
    nautilus
    code                               # Code - OSS, my editor
    matugen                            # accent color from the wallpaper (config + templates in matugen/)
    imagemagick                        # magick: paints the fastfetch logo in the accent color (fastfetch/logo-color.sh)
    python-gobject                     # riceoverview (overview of the rice, ~/.local/bin/riceoverview; GTK 4 for Python)
    python                             # the folder icon scripts (make.py / make-accent.py, run by matugen)
    imv                                # image viewer (default for JPEG/PNG in mimeapps.list)
    mpv                                # video player (default for MP4 in mimeapps.list)
    micro                              # terminal editor (default for empty files in mimeapps.list)
    # Neovim with LazyVim (config in nvim/; the first start of nvim downloads LazyVim and the plugins)
    neovim
    git curl unzip                     # lazy.nvim clones the plugins with git; curl + unzip for downloads (blink.cmp, Mason)
    gcc tree-sitter-cli                # nvim-treesitter builds its language parsers
    fzf ripgrep fd                     # LazyVim's pickers: find files (Space Space), search text (Space /)
    lazygit                            # git in Neovim (Space g g)
    discord                            # Vencord for the glass themes in Vencord/themes: official installer, see the end
    zen-browser-bin                    # starts through XWayland, see home/.local/share/applications/zen.desktop
    arch-update                        # update icon in the tray (hypr/system.lua)
    vibrantlinux                       # per-app color saturation
    # gaming (MANGOHUD=1 in hypr/performance.lua, settings in MangoHud/)
    mangohud lib32-mangohud
    gamemode lib32-gamemode            # started automatically for game windows by performance.lua (no launch options)
    steam                              # needs the [multilib] repo
    millennium                         # Steam themes/plugins (AUR), my Quick CSS in millennium/
    cmake vulkan-headers vulkan-utility-libraries   # to build the low latency Vulkan layer (step 5)
    vulkan-tools                       # vulkaninfo: lll-check uses it to test if the layer loads
    flatpak                            # TIDAL (tidal-hifi) comes from Flathub, my theme in home/.var/
)

# Vault folders that are NOT ~/.config folders
SKIP_DIRS=(home legacy-ai)

# My home folder. Some configs have it written in them (hyprlock avatar,
# fastfetch logo, Waybar/rofi/swayosd imports, qt6ct, GTK bookmarks). While
# copying it is changed to the home folder of whoever runs this script.
OLD_HOME="/home/viggo"

# My monitor and the FPS limit that belongs to it. On another PC both are
# changed to fit its monitors (step 4).
MY_FPS_CAP=162                         # 170 Hz - 170² / 3600 = 162 (G-Sync stays active below the refresh rate)

# What Waypaper runs after every wallpaper change (see README, notes). Written into its
# config as it is: Waypaper itself fills in ~ and $wallpaper later.
# shellcheck disable=SC2016,SC2088
WAYPAPER_POST='~/.local/bin/sddm-wallpaper $wallpaper ; matugen image $wallpaper --source-color-index 0 -q -t scheme-content'
LOCK_PICTURE_DIR=/var/lib/sddm-wallpaper

# "Ultra low latency" in every Vulkan game (also native Linux games): the layer
# low_latency_layer-noapi, built from source (not in pacman/AUR), always on.
# Check it in a running game with: lll-check
LLL_REPO=https://github.com/DatCaptainHorse/low_latency_layer-noapi
LLL_DIR="$HOME/src/low_latency_layer-noapi"
ENV_FILE=/etc/environment
# lines for /etc/environment (read at login, so every program gets them).
# For every GPU:
LOW_LATENCY_ENV=(
    "LOW_LATENCY_LAYER=1"                # layer on (it is opt-in)
    "LOW_LATENCY_LAYER_HOTKEY=off"       # no Shift+F10 toggle: always on
    "LOW_LATENCY_LAYER_MODE=drain"       # wait until the GPU finished the last frame (like Reflex); fits G-Sync
    "VKD3D_SWAPCHAIN_LATENCY_FRAMES=1"   # DX12 games (Proton): 1 frame queued instead of 3
    "DXVK_CONFIG_FILE=__HOME__/.config/dxvk.conf"   # DX9/10/11 games (Proton): maxFrameLatency 1 (dxvk.conf)
)
# Only with an NVIDIA card:
LOW_LATENCY_ENV_NVIDIA=(
    "__GL_MaxFramesAllowed=1"            # OpenGL games: 1 frame queued
    "PROTON_ENABLE_NVAPI=1"              # Proton games can offer NVIDIA Reflex
)

# The old AI rice (Quickshell shell "oled-bw" and its helpers): on a PC that
# still has it, these would keep it running or get in the way of this rice.
OLD_RICE=(
    ".config/quickshell" ".config/oled-bw" ".config/quickshell-old-design" ".config/quickshell (opencode box)"
    ".local/state/quickshell"
    ".config/hyprpanel" ".config/nwg-dock-hyprland"     # the old bar and dock
    ".local/bin/kitty-shell"                             # old kitty shell wrapper
    ".config/fontconfig/conf.d/60-qs-system-font.conf"   # old Quickshell font setting: every "sans-serif" app got Noto Sans
    ".config/hypr/hyprland.conf"                         # old-style config next to hyprland.lua
    ".config/waybar/config"                              # Waybar would read it instead of config.jsonc
)
OLD_SCRIPTS=(qs "qs-*" quickshell dock fastfetch-fit fastfetch-logo fastfetch-show fastfetch-revert-variants fastfetch-round-logo)
OLD_FONTS_CONF="c042e3b9e4c142e3"      # sha256 (start) of the old rice's ~/.config/fontconfig/fonts.conf

# ---- helpers -------------------------------------------------------------

REPO_URL="${VAULT_REPO:-https://github.com/viggo0paal21/Arch-Linux-Vault.git}"
CLONE_DIR="$HOME/config-backup"
SCRIPT="${BASH_SOURCE[0]:-}"
VAULT="$(cd "$(dirname "$(readlink -f "${SCRIPT:-.}")")" 2>/dev/null && pwd || true)"   # empty if started via curl
BACKUP="$HOME/.config-backup-before-install-$(date +%Y%m%d-%H%M%S)"
ASSUME_YES=0
DO_PACKAGES=1

for arg in "$@"; do
    case "$arg" in
        --yes|-y)      ASSUME_YES=1 ;;
        --no-packages) DO_PACKAGES=0 ;;
        -h|--help)     sed -n '2,38p' "$SCRIPT" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *)             echo "unknown option: $arg (see --help)"; exit 1 ;;
    esac
done

# questions are read from the keyboard, even when the script itself comes from curl
if { : < /dev/tty; } 2>/dev/null; then TTY=/dev/tty; else TTY=/dev/stdin; fi

say()  { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '\033[33m    ! %s\033[0m\n' "$*"; }

in_list() {            # in_list <word> <list...>
    local w="$1"; shift
    local x
    for x in "$@"; do [ "$x" = "$w" ] && return 0; done
    return 1
}

# your home folder, safe to use as the replacement text in sed (\ & # escaped)
ME="$(id -un)"
HOME_SED="$(printf '%s' "$HOME" | sed 's/[\\&#]/\\&/g')"
OLD_HOME_RE="${OLD_HOME//./\\.}([^A-Za-z0-9._-]|$)"   # /home/viggo, but not /home/viggo2

# changes /home/viggo to your home folder in a text file (binary files are left alone)
fix_home_in() {        # fix_home_in <file>
    [ "$HOME" = "$OLD_HOME" ] && return 0
    grep -qIE "$OLD_HOME_RE" "$1" 2>/dev/null || return 0
    sed -i -E "s#$OLD_HOME_RE#$HOME_SED\\1#g" "$1"
}

# writes a copy of a vault file with $OLD_HOME changed to your home folder
home_fixed() {         # home_fixed <source> <copy>
    local src="$1" out="$2" esc=$'\e' b64 path new
    cp "$src" "$out"
    [ "$HOME" = "$OLD_HOME" ] && return 0
    # text files: /home/viggo/... -> /home/<you>/... (-I skips pictures)
    fix_home_in "$out"
    # kitty picture commands that load a file (t=f), like the fastfetch logo .raw:
    # there the path is base64 after the ';', so decode it, change it, encode again
    while IFS= read -r b64; do
        path="$(printf '%s' "$b64" | base64 -d 2>/dev/null)" || continue
        [[ "$path" == "$OLD_HOME"/* ]] || continue
        new="$(printf '%s' "$HOME/${path#"$OLD_HOME"/}" | base64 -w0)"
        sed -i "s|;$b64$esc|;$new$esc|g" "$out"
    done < <(grep -aoE "${esc}_G[^;]*t=f[^;]*;[A-Za-z0-9+/=]+" "$out" | sed 's/.*;//' | sort -u)
}

# keeps a copy of a file that is about to change in the backup folder
back_up() {            # back_up <file in ~>
    local rel="${1#"$HOME"/}"
    mkdir -p "$BACKUP/$(dirname "$rel")"
    cp -a "$1" "$BACKUP/$rel"
    BACKED_UP=$((BACKED_UP + 1))
}

# copies one file to its target; backs up the old one first if it differs
COPIED=0
BACKED_UP=0
put_file() {           # put_file <source> <target>
    local src="$1" dst="$2"
    home_fixed "$src" "$TMP_FILE"
    if [ -e "$dst" ] && ! cmp -s "$TMP_FILE" "$dst"; then
        back_up "$dst"
    fi
    # scripts get 755 (executable), everything else 644 (normal file you can edit)
    local mode=644
    [ -x "$src" ] && mode=755
    install -D -m "$mode" "$TMP_FILE" "$dst"
    COPIED=$((COPIED + 1))
}

# sets "key = value" in the [Settings] part of an ini file (Waypaper)
set_ini_key() {        # set_ini_key <file> <key> <value>
    if grep -qE "^$2[[:space:]]*=" "$1"; then
        K="$2" V="$3" awk '
            BEGIN { k = ENVIRON["K"]; v = ENVIRON["V"] }
            $0 ~ "^" k "[[:space:]]*=" { if (!done) print k " = " v; done = 1; skip = 1; next }
            skip && /^[ \t]/ { next }          # lines that continued the old value
            { skip = 0; print }' "$1" > "$TMP_FILE"
    else
        K="$2" V="$3" awk '
            BEGIN { k = ENVIRON["K"]; v = ENVIRON["V"] }
            { print }
            /^\[Settings\]/ { print k " = " v }' "$1" > "$TMP_FILE"
    fi
    cat "$TMP_FILE" > "$1"
}

# is there an NVIDIA graphics card? (PCI vendor 0x10de)
has_nvidia() {
    local v
    # one file at a time: with nullglob and no card, grep would wait for the keyboard
    for v in /sys/class/drm/card*/device/vendor; do
        grep -qsx '0x10de' "$v" && return 0
    done
    return 1
}

# adds KEY=value to /etc/environment if KEY isn't set there yet (an existing
# line is left exactly as it is); the first change backs the file up once
ENV_ADDED=0
env_line() {           # env_line KEY=value
    local key="${1%%=*}" now
    if grep -qs "^${key}=" "$ENV_FILE"; then
        now="$(grep -m1 "^${key}=" "$ENV_FILE")"
        if [ "$now" = "$1" ]; then
            info "$ENV_FILE: $key already set, left as it is"
        else
            warn "$ENV_FILE has $now, the vault would set $1 (left as it is: check it)"
        fi
        return 0
    fi
    if [ "$ENV_ADDED" -eq 0 ]; then
        if [ -e "$ENV_FILE" ] && [ ! -e "$ENV_FILE.bak-lowlatency" ]; then
            sudo cp -a "$ENV_FILE" "$ENV_FILE.bak-lowlatency" \
                && info "backup: $ENV_FILE.bak-lowlatency"
        fi
        # the file has to end with a line break before something is added
        if [ -s "$ENV_FILE" ] && [ -n "$(tail -c1 "$ENV_FILE")" ]; then
            echo | sudo tee -a "$ENV_FILE" >/dev/null
        fi
    fi
    printf '%s\n' "$1" | sudo tee -a "$ENV_FILE" >/dev/null
    ENV_ADDED=$((ENV_ADDED + 1))
    info "$ENV_FILE: added $1"
}

# everything of the old AI rice that is on this PC, one path (relative to ~) per line
old_rice_found() {
    local rel name f
    for rel in "${OLD_RICE[@]}"; do
        [ -e "$HOME/$rel" ] && printf '%s\n' "$rel"
    done
    # its helper scripts (only scripts: a real program with the same name stays)
    for name in "${OLD_SCRIPTS[@]}"; do
        for f in "$HOME"/.local/bin/$name; do
            [ -f "$f" ] && [ "$(head -c 2 "$f")" = '#!' ] && printf '%s\n' "${f#"$HOME"/}"
        done
    done
    # D-Bus file of the old shell ("no notification daemon may start"): swaync would get no notifications
    f="$HOME/.local/share/dbus-1/services/org.freedesktop.Notifications.service"
    [ -f "$f" ] && ! grep -q swaync "$f" && printf '%s\n' "${f#"$HOME"/}"
    # the old rice's font settings (only if it is exactly that file)
    f="$HOME/.config/fontconfig/fonts.conf"
    [ -f "$f" ] && [ "$(sha256sum "$f" | cut -c1-16)" = "$OLD_FONTS_CONF" ] && printf '%s\n' "${f#"$HOME"/}"
    # autostart entries and user services that start the old shell or its dock/bar
    for f in "$HOME"/.config/autostart/*.desktop "$HOME"/.config/systemd/user/*.service; do
        [ -f "$f" ] && grep -qE 'quickshell|qs-start|qs-dock|nwg-dock|hyprpanel' "$f" && printf '%s\n' "${f#"$HOME"/}"
    done
    return 0
}

# your monitors from the running Hyprland, one line each:
#   <output> <width>x<height> <refresh rate> <x>x<y> <scale>
# biggest resolution it can do, highest rate at that resolution, and where it sits now
# (so a left/right arrangement you already have stays)
hypr_monitors() {
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || return 0
    command -v hyprctl >/dev/null && command -v python3 >/dev/null || return 0
    local json
    json="$(hyprctl monitors -j 2>/dev/null)" || return 0
    python3 - "$json" <<'PY' || true
import json, re, sys
for m in json.loads(sys.argv[1]):
    best = None
    for mode in m.get('availableModes') or []:
        x = re.match(r'(\d+)x(\d+)@([\d.]+)', mode)
        if x:
            w, h, r = int(x[1]), int(x[2]), float(x[3])
            if best is None or (w * h, r) > (best[0] * best[1], best[2]):
                best = (w, h, r)
    if best is None:
        best = (m['width'], m['height'], m['refreshRate'])
    num = lambda v: f'{v:.2f}'.rstrip('0').rstrip('.')
    print(m['name'], f'{best[0]}x{best[1]}', num(best[2]), f"{m.get('x', 0)}x{m.get('y', 0)}", num(m.get('scale') or 1))
PY
}

# without a running Hyprland: the connected outputs from the kernel (no refresh rate there)
kernel_monitors() {
    local s n
    for s in /sys/class/drm/card*-*/status; do
        [ "$(cat "$s" 2>/dev/null)" = connected ] || continue
        n="$(basename "$(dirname "$s")")"
        printf '%s\n' "${n#card*-}"
    done
}

# replaces the monitor line(s) in hyprland.lua with this PC's monitors; sets FIT_HZ
FIT_HZ=""
fit_monitors() {
    local lua="$HOME/.config/hypr/hyprland.lua" mons=() lines=() line name res rate pos scale same=1 how order=""
    [ -f "$lua" ] || return 0
    mapfile -t mons < <(hypr_monitors)
    if [ "${#mons[@]}" -gt 0 ]; then
        how="from Hyprland"
        for line in "${mons[@]}"; do
            read -r name res rate pos scale <<< "$line"
            [[ "$name" =~ ^[A-Za-z0-9._-]+$ ]] || continue
            lines+=("hl.monitor({ output = \"$name\", mode = \"$res@$rate\", position = \"${pos:-auto}\", scale = \"${scale:-auto}\" })")
            grep -qE "^hl\.monitor\(.*output *= *\"$name\".*mode *= *\"${res}[@\"]" "$lua" || same=0
            if [ -z "$FIT_HZ" ] || awk -v a="$rate" -v b="$FIT_HZ" 'BEGIN { exit !(a > b) }'; then FIT_HZ="$rate"; fi
        done
        # left to right, as Hyprland has them now
        order="$(printf '%s\n' "${mons[@]}" | awk '{ split($4, p, "x"); print p[1], $1 }' | sort -n | awk '{ printf "%s%s", sep, $2; sep = ", " }')"
    elif [ -n "$PREV_MONITORS" ]; then
        # can't ask Hyprland now: keep the lines an earlier run wrote
        how="from the last run of install.sh"
        mapfile -t lines <<< "$PREV_MONITORS"
        same=0
        FIT_HZ="$(printf '%s\n' "$PREV_MONITORS" | sed -nE 's/.*mode *= *"[0-9]+x[0-9]+@([0-9.]+)".*/\1/p' | sort -g | tail -n1)"
    else
        how="from the kernel (no refresh rate: Hyprland picks the biggest resolution, then the highest rate)"
        while IFS= read -r name; do
            [[ "$name" =~ ^[A-Za-z0-9._-]+$ ]] || continue
            lines+=("hl.monitor({ output = \"$name\", mode = \"highres\", position = \"auto\", scale = \"auto\" })")
            grep -qE "^hl\.monitor\(.*output *= *\"$name\"" "$lua" || same=0
        done < <(kernel_monitors)
    fi
    if [ "${#lines[@]}" -eq 0 ]; then
        warn "no monitor found: hyprland.lua keeps mine (DP-1, 2560x1440 at 170 Hz), other monitors get Hyprland's default"
        warn "  set yours by hand: hyprland.lua, section MONITOR (names: hyprctl monitors)"
        return 0
    fi
    if [ "$same" -eq 1 ]; then
        info "monitors: hyprland.lua already fits this PC"
        return 0
    fi
    NEW="-- set by install.sh for this PC's monitors ($(date +%d.%m.%Y))
$(printf '%s\n' "${lines[@]}")" awk '
        /^hl\.monitor\(/ { if (!done) print ENVIRON["NEW"]; done = 1; next }
        { print }
        END { if (!done) print ENVIRON["NEW"] }' "$lua" > "$TMP_FILE"
    cat "$TMP_FILE" > "$lua"
    info "monitors $how:"
    for line in "${lines[@]}"; do info "  $line"; done
    if [ -n "$order" ] && [ "${#lines[@]}" -gt 1 ]; then
        info "  arrangement left to right: $order (wrong? swap the position values in hyprland.lua, section MONITOR)"
    fi
}

# FPS limit for the highest refresh rate here (my 162 for 170 Hz, same rule)
fit_fps_cap() {        # fit_fps_cap <refresh rate>
    local hz="$1" cap f changed=0
    awk -v r="$hz" 'BEGIN { exit !(r >= 30) }' || return 0
    cap="$(awk -v r="$hz" 'BEGIN { printf "%d", r - r * r / 3600 + 0.5 }')"
    if [ "$cap" = "$MY_FPS_CAP" ]; then
        info "MangoHud FPS limit stays $cap (fits $hz Hz)"
        return 0
    fi
    for f in "$HOME"/.config/MangoHud/*.conf; do
        if grep -qE "^fps_limit=$MY_FPS_CAP([^0-9]|$)" "$f"; then
            sed -i -E "s/^fps_limit=$MY_FPS_CAP([^0-9]|$)/fps_limit=$cap\\1/" "$f"
            changed=1
        fi
    done
    [ "$changed" -eq 1 ] && info "MangoHud FPS limit $MY_FPS_CAP -> $cap for $hz Hz (refresh rate - refresh rate² / 3600, keeps G-Sync active)"
    return 0
}

# Waypaper: awww as backend, after every wallpaper change sddm-wallpaper + matugen
fit_waypaper() {
    local ini="$HOME/.config/waypaper/config.ini" work
    if [ ! -f "$ini" ]; then
        mkdir -p "$(dirname "$ini")"
        printf '[Settings]\nlanguage = en\nfolder = ~/Wallpapers\nbackend = awww\nmonitors = All\nfill = fill\npost_command = %s\n' \
            "$WAYPAPER_POST" > "$ini"
        info "Waypaper: new config (wallpapers from ~/Wallpapers, after every change: sddm-wallpaper + matugen)"
        return 0
    fi
    work="$(mktemp)"
    cp "$ini" "$work"
    set_ini_key "$work" backend awww
    set_ini_key "$work" post_command "$WAYPAPER_POST"
    fix_home_in "$work"
    if cmp -s "$work" "$ini"; then
        info "Waypaper: already set up"
    else
        back_up "$ini"
        cat "$work" > "$ini"
        info "Waypaper: backend awww, after every change sddm-wallpaper + matugen (old config.ini is in the backup)"
    fi
    rm -f "$work"
}

# the first accent color right away: matugen with the wallpaper that is on the screen now
# (awww knows it), or the one Waypaper set last; same as Waypaper's post_command does
first_accent() {
    local wp="" w
    command -v matugen >/dev/null || { info "accent color: white until matugen is installed and you pick a wallpaper"; return 0; }
    if command -v awww >/dev/null; then
        wp="$(awww query 2>/dev/null | sed -n 's/.*image: //p' | head -n1)"
    fi
    if [ ! -f "$wp" ] && [ -f "$HOME/.config/waypaper/config.ini" ]; then
        while IFS= read -r w; do
            w="${w/#\~/$HOME}"
            if [ -f "$w" ]; then wp="$w"; break; fi
        done < <(awk '/^wallpaper[ \t]*=/ { sub(/^wallpaper[ \t]*=[ \t]*/, ""); print; f = 1; next }
                       f && /^[ \t]/ { sub(/^[ \t]+/, ""); print; next }
                       { f = 0 }' "$HOME/.config/waypaper/config.ini")
    fi
    if [ ! -f "$wp" ]; then
        info "accent color: white until you pick a wallpaper in Waypaper"
        return 0
    fi
    [ -w "$LOCK_PICTURE_DIR" ] && cp -f "$wp" "$LOCK_PICTURE_DIR/current"
    if matugen image "$wp" --source-color-index 0 -q -t scheme-content >/dev/null 2>&1; then
        info "accent color from your wallpaper $(basename "$wp"): matugen colored the rice (also the lock screen picture)"
    else
        warn "matugen could not color the rice: pick a wallpaper in Waypaper once"
    fi
}

# ---- checks --------------------------------------------------------------

if [ "$(id -u)" -eq 0 ]; then
    echo "Run this as your normal user, not with sudo (it asks for the password itself)."
    exit 1
fi
if ! command -v pacman >/dev/null; then
    echo "pacman not found: this installer is for Arch Linux."
    exit 1
fi

# Started on its own (e.g. with curl) instead of from inside the vault?
# Then download the vault first and start the install.sh in there.
if [ ! -f "$SCRIPT" ] || [ -z "$VAULT" ] || [ ! -d "$VAULT/hypr" ] || [ ! -d "$VAULT/legacy-ai" ]; then
    say "Getting the vault"
    if ! command -v git >/dev/null; then
        info "git is missing, installing it"
        # shellcheck disable=SC2024  # reading the keyboard as the normal user is intended
        sudo pacman -Syu --needed git < "$TTY"
    fi
    if [ -d "$CLONE_DIR/.git" ]; then
        # ~/config-backup must be a copy of THIS repo, not of an old/archived one
        origin="$(git -C "$CLONE_DIR" remote get-url origin 2>/dev/null || true)"
        if ! [[ "$origin" =~ [/:]viggo0paal21/Arch-Linux-Vault(\.git)?/?$ ]]; then
            warn "$CLONE_DIR is a copy of another repo: ${origin:-unknown}"
            warn "Move it away first (mv ~/config-backup ~/config-backup-old) and start again."
            exit 1
        fi
        info "updating $CLONE_DIR"
        git -C "$CLONE_DIR" pull --ff-only || warn "could not update, using the copy that is already there"
    else
        info "downloading to $CLONE_DIR"
        git clone "$REPO_URL" "$CLONE_DIR"
    fi
    # questions (this script, pacman, yay) must come from the keyboard, not from curl
    exec bash "$CLONE_DIR/install.sh" "$@" < "$TTY"
fi

say "Arch-Linux-Vault: my own rice"
info "Vault:   $VAULT"
info "Home:    $HOME"
[ "$DO_PACKAGES" -eq 1 ] && info "1. install programs (pacman --needed, AUR via yay)"
info "2. old AI rice (Quickshell & co.) still there: moved into the backup (asks first)"
info "3. copy my config files (old versions go to $BACKUP; another Neovim config that is not LazyVim is moved there as a whole)"
info "4. fit to this PC: monitors in hyprland.lua, MangoHud FPS limit, Waypaper -> matugen, lock screen picture folder, first accent color"
info "5. extras: bluetooth at boot, your user into the group gamemode, Nautilus as file manager, GTK theme adw-gtk3-dark, icons rice, font Inter, blueman tray icon off, font cache, Steam theme + plugin for Millennium, low latency in every game (Vulkan layer + /etc/environment)"
info "not touched: ~/.zshrc, the SDDM theme, /etc (only exceptions: the gamemode group entry and the low latency lines in /etc/environment)"

if [ "$ASSUME_YES" -eq 0 ]; then
    printf '\nContinue? [y/N] '
    read -r answer < "$TTY"
    case "$answer" in y|Y|yes|j|J|ja) ;; *) echo "Cancelled, nothing changed."; exit 0 ;; esac
fi

# put_file and the fitting steps build every file here first
TMP_FILE="$(mktemp)"
trap 'rm -f "$TMP_FILE"' EXIT

# ---- 1. programs ---------------------------------------------------------

if [ "$DO_PACKAGES" -eq 1 ]; then
    say "1. Installing programs"

    # full system upgrade first (-Syu). Only after that it is safe to install
    # single packages with -S (a plain -Sy + -S is a partial upgrade and breaks Arch)
    sudo pacman -Syu

    # sort into "pacman knows it" and "try the AUR"
    official=()
    aur=()
    for p in "${PACKAGES[@]}"; do
        if pacman -Si "$p" >/dev/null 2>&1; then
            official+=("$p")
        elif [[ "$p" == lib32-* || "$p" == steam ]]; then
            warn "$p skipped: needs the [multilib] repo (enable it in /etc/pacman.conf)"
        else
            aur+=("$p")
        fi
    done

    sudo pacman -S --needed "${official[@]}"

    if [ "${#aur[@]}" -gt 0 ]; then
        if ! command -v yay >/dev/null; then
            info "yay (AUR helper) is missing, installing it"
            sudo pacman -S --needed git base-devel
            tmp="$(mktemp -d)"
            git clone https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
            (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
            rm -rf "$tmp"
        fi
        yay -S --needed "${aur[@]}" || warn "some AUR packages failed, see the output above"
    fi

    # TIDAL as Flatpak (system-wide, like on my PC: settings in ~/.var/app/com.mastermindzh.tidal-hifi)
    if command -v flatpak >/dev/null; then
        { sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo \
            && sudo flatpak install -y flathub com.mastermindzh.tidal-hifi; } \
            || warn "TIDAL (tidal-hifi) could not be installed from Flathub"
    fi
else
    say "1. Skipping programs (--no-packages)"
fi

# ---- 2. old rice ---------------------------------------------------------

mapfile -t OLD_FOUND < <(old_rice_found | sort -u)
if [ "${#OLD_FOUND[@]}" -eq 0 ]; then
    say "2. No old rice found"
else
    say "2. Old AI rice found"
    info "These belong to the old rice (Quickshell & co.); they would start it again or get in the way:"
    for rel in "${OLD_FOUND[@]}"; do info "  ~/$rel"; done
    info "They are moved to $BACKUP/old-rice (nothing is deleted)."
    move_old=1
    if [ "$ASSUME_YES" -eq 0 ]; then
        printf '    Move them? [Y/n] '
        read -r answer < "$TTY"
        case "$answer" in n|N|no|nein) move_old=0 ;; esac
    fi
    if [ "$move_old" -eq 1 ]; then
        for rel in "${OLD_FOUND[@]}"; do
            case "$rel" in
                .config/systemd/user/*) systemctl --user disable --now "$(basename "$rel")" >/dev/null 2>&1 || true ;;
            esac
            mkdir -p "$BACKUP/old-rice/$(dirname "$rel")"
            mv "$HOME/$rel" "$BACKUP/old-rice/$rel"
        done
        info "${#OLD_FOUND[@]} old things moved; the old shell no longer starts after logging in again"
    else
        info "left as they are"
    fi
fi

# ---- 3. files ------------------------------------------------------------

say "3. Copying files"
[ "$HOME" != "$OLD_HOME" ] && info "your home folder is $HOME: $OLD_HOME in my configs is changed to it"

# another Neovim config (no lazyvim.json = not LazyVim): its files would mix with mine,
# so it is moved into the backup as a whole, with its plugins and data (nothing is deleted)
OLD_NVIM=0
if [ -d "$HOME/.config/nvim" ] && [ ! -e "$HOME/.config/nvim/lazyvim.json" ]; then
    for rel in .config/nvim .local/share/nvim .local/state/nvim .cache/nvim; do
        [ -e "$HOME/$rel" ] || continue
        mkdir -p "$BACKUP/old-nvim/$(dirname "$rel")"
        mv "$HOME/$rel" "$BACKUP/old-nvim/$rel"
    done
    OLD_NVIM=1
    info "another Neovim config was there: moved to $BACKUP/old-nvim (config, plugins, data)"
fi

# monitor lines an earlier run of this script wrote (used when the monitors can't be read now)
PREV_MONITORS=""
if grep -qs '^-- set by install.sh for this PC' "$HOME/.config/hypr/hyprland.lua"; then
    PREV_MONITORS="$(grep -E '^hl\.monitor\(' "$HOME/.config/hypr/hyprland.lua" || true)"
fi

# config folders -> ~/.config/<folder>
for dir in "$VAULT"/*/; do
    dir="${dir%/}"
    name="$(basename "$dir")"
    [ "$name" = ".git" ] && continue
    in_list "$name" "${SKIP_DIRS[@]}" && continue
    while IFS= read -r -d '' f; do
        put_file "$f" "$HOME/.config/${f#"$VAULT"/}"
    done < <(find "$dir" -type f -print0)
done

# single files -> ~/.config (starship prompt, Zen as default browser, DXVK low latency)
put_file "$VAULT/starship.toml" "$HOME/.config/starship.toml"
put_file "$VAULT/mimeapps.list" "$HOME/.config/mimeapps.list"
put_file "$VAULT/dxvk.conf" "$HOME/.config/dxvk.conf"

# home/ -> ~ (scripts in ~/.local/bin, Zen starter in ~/.local/share/applications, Flatpak overrides,
#            icon theme rice in ~/.local/share/icons)
while IFS= read -r -d '' f; do
    put_file "$f" "$HOME/${f#"$VAULT"/home/}"
done < <(find "$VAULT/home" -type f -print0)

# older files that were already in these folders (e.g. variants, .bak files): their
# /home/viggo paths point to a home folder that doesn't exist here, so fix them too
FIXED=0
if [ "$HOME" != "$OLD_HOME" ]; then
    for dir in "$VAULT"/*/ "$VAULT/waypaper"; do
        name="$(basename "${dir%/}")"
        in_list "$name" "${SKIP_DIRS[@]}" && continue
        [ -d "$HOME/.config/$name" ] || continue
        while IFS= read -r -d '' f; do
            if grep -qIE "$OLD_HOME_RE" "$f" 2>/dev/null; then
                back_up "$f"
                fix_home_in "$f"
                FIXED=$((FIXED + 1))
            fi
        done < <(find "$HOME/.config/$name" -type f -size -1000k -print0)
    done
fi

info "$COPIED files copied, $BACKED_UP old versions backed up"
[ "$FIXED" -gt 0 ] && info "$FIXED older files in these folders had $OLD_HOME in them: changed to $HOME"

# ---- 4. fit to this PC ---------------------------------------------------

say "4. Fitting the rice to this PC"
fit_monitors
if [ -n "$FIT_HZ" ]; then
    fit_fps_cap "$FIT_HZ"
else
    info "MangoHud FPS limit stays $MY_FPS_CAP (refresh rate unknown: start install.sh again from a terminal in Hyprland to fit it)"
fi
fit_waypaper
# the lock screen (and my SDDM theme) show the wallpaper from here; sddm-wallpaper copies it in
if [ ! -d "$LOCK_PICTURE_DIR" ] || [ ! -w "$LOCK_PICTURE_DIR" ]; then
    sudo install -d -o "$ME" -g "$(id -gn)" -m 755 "$LOCK_PICTURE_DIR" \
        && info "folder $LOCK_PICTURE_DIR ready (the lock screen shows the wallpaper from there)"
fi
if [ -w "$LOCK_PICTURE_DIR" ] && [ ! -e "$LOCK_PICTURE_DIR/current" ]; then
    cp "$VAULT/sddm/rice/background.jpg" "$LOCK_PICTURE_DIR/current" \
        && info "lock screen picture for now: sddm/rice/background.jpg (until you pick a wallpaper in Waypaper)"
fi

first_accent

# ---- 5. extras -----------------------------------------------------------

say "5. Extras"

if command -v systemctl >/dev/null && systemctl list-unit-files bluetooth.service >/dev/null 2>&1; then
    sudo systemctl enable --now bluetooth.service && info "bluetooth starts at boot"
fi
# GameMode may only change CPU settings (governor, P-cores, split lock) for members of
# the group gamemode, otherwise pkexec refuses ("This incident has been reported")
if getent group gamemode >/dev/null && ! id -nG "$ME" | tr ' ' '\n' | grep -qx gamemode; then
    sudo usermod -aG gamemode "$ME" && info "added $ME to the group gamemode (active after logging in again)"
fi
if command -v xdg-mime >/dev/null; then
    xdg-mime default org.gnome.Nautilus.desktop inode/directory && info "Nautilus is the default file manager"
fi
if command -v gsettings >/dev/null; then
    # Wayland GTK apps read the theme from here; the same values are in
    # gtk-3.0/settings.ini (fallback) and xsettingsd/xsettingsd.conf (X11 apps)
    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' 2>/dev/null \
        && gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null \
        && gsettings set org.gnome.desktop.interface cursor-theme 'breeze_cursors' 2>/dev/null \
        && gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null \
        && gsettings set org.gnome.desktop.interface icon-theme 'rice' 2>/dev/null \
        && gsettings set org.gnome.desktop.interface font-name 'Inter 11' 2>/dev/null \
        && gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 11' 2>/dev/null \
        && info "GTK: theme adw-gtk3-dark, dark mode, cursor breeze_cursors 24, icons rice (white folders), font Inter 11"
    # no blueman icon in the tray (Waybar has its own bluetooth module); blueman-applet keeps running
    gsettings set org.blueman.general plugin-list '["!StatusNotifierItem"]' 2>/dev/null \
        && info "blueman tray icon off"
fi
mkdir -p "$HOME/Pictures/Screenshots" "$HOME/Wallpapers" && info "folders ~/Pictures/Screenshots and ~/Wallpapers ready"
if command -v fc-cache >/dev/null; then
    fc-cache -f >/dev/null && info "font cache rebuilt"
fi
# Steam glass: theme transparent-steam + plugin Steam Linux Transparency (STLT) for Millennium,
# my Quick CSS (0.6 black over the theme) was copied from millennium/ above
if [ -d /usr/lib/millennium ]; then   # Millennium is installed (millennium or millennium-git)
    st_theme="$HOME/.local/share/Steam/millennium/themes/transparent-steam"
    if [ -d "$st_theme/.git" ]; then
        git -C "$st_theme" pull --ff-only >/dev/null 2>&1 && info "Steam theme transparent-steam updated"
    elif [ ! -e "$st_theme" ]; then
        git clone --depth 1 https://github.com/undyingwraith/transparent-steam "$st_theme" >/dev/null 2>&1 \
            && info "Steam theme transparent-steam downloaded" \
            || warn "could not download the Steam theme transparent-steam"
    fi
    stlt="$HOME/.local/share/millennium/plugins/steam-linux-transparency.star"
    mkdir -p "$(dirname "$stlt")"
    if curl -fsSL -o "$stlt.tmp" https://github.com/NJMRgit/STLT/releases/latest/download/steam-linux-transparency.star; then
        mv "$stlt.tmp" "$stlt" && info "Steam plugin Steam Linux Transparency downloaded"
    else
        rm -f "$stlt.tmp"
        warn "could not download the Steam plugin Steam Linux Transparency"
    fi
fi

# "Ultra low latency" in every game: Vulkan layer low_latency_layer-noapi (built from
# source) + its lines in /etc/environment. Check it in a running game with: lll-check
if [ "$DO_PACKAGES" -eq 1 ]; then
    # the AUR package has the same layer name: Vulkan would load only one of the two
    if pacman -Q vulkan-low-latency-layer >/dev/null 2>&1; then
        warn "vulkan-low-latency-layer (AUR) is installed and has the same layer name as low_latency_layer-noapi"
        warn "  remove it: sudo pacman -Rns vulkan-low-latency-layer"
    fi
    if [ -d "$LLL_DIR/.git" ]; then
        git -C "$LLL_DIR" pull --ff-only >/dev/null 2>&1 || warn "could not update $LLL_DIR, building the copy that is there"
    else
        mkdir -p "$(dirname "$LLL_DIR")"
        git clone --depth 1 "$LLL_REPO" "$LLL_DIR" >/dev/null 2>&1 || warn "could not download low_latency_layer-noapi"
    fi
    if [ -f "$LLL_DIR/CMakeLists.txt" ]; then
        if cmake -S "$LLL_DIR" -B "$LLL_DIR/build" >/dev/null \
            && cmake --build "$LLL_DIR/build" >/dev/null \
            && sudo cmake --install "$LLL_DIR/build" >/dev/null; then
            info "low latency layer built and installed (/usr/local, source in $LLL_DIR)"
        else
            warn "could not build the low latency layer, see the output above"
        fi
    fi
fi
for line in "${LOW_LATENCY_ENV[@]}"; do
    env_line "${line//__HOME__/$HOME}"
done
if has_nvidia; then
    for line in "${LOW_LATENCY_ENV_NVIDIA[@]}"; do
        env_line "$line"
    done
else
    info "no NVIDIA card: __GL_MaxFramesAllowed and PROTON_ENABLE_NVAPI not set"
fi
if [ "$ENV_ADDED" -gt 0 ]; then
    info "$ENV_ADDED low latency lines added to $ENV_FILE (active after the next login)"
fi

say "Done"
[ "$BACKED_UP" -gt 0 ] || [ "${#OLD_FOUND[@]}" -gt 0 ] || [ "$OLD_NVIM" -eq 1 ] && info "backup of everything replaced or moved: $BACKUP"
info "Log out and back in (or reboot) so Hyprland, Waybar and the environment variables load."
info "Accent color: put pictures into ~/Wallpapers and pick one in Waypaper; matugen then colors the whole rice."
info "Overview of every keybind and feature: riceoverview"
info "Neovim: the first start of nvim downloads LazyVim and its plugins (needs internet, takes a moment)."
[ "$HOME" != "$OLD_HOME" ] && info "The lock screen shows my picture (~/.config/hypr/avatar.png): replace it with yours (same name)."
info "Discord glass: close Discord, then install Vencord with the official installer (newest version):"
info "  curl -L -o ~/vencord-installer https://github.com/Vencord/Installer/releases/latest/download/VencordInstallerCli-linux && chmod +x ~/vencord-installer && ~/vencord-installer -install"
info "  ('permission denied' at the end: sudo ~/vencord-installer -install; Discord updated itself and Vencord is gone: run it again)"
info "  then in Discord: Settings > Vencord > enable 'Enable window transparency', Themes > enable glass.theme.css"
info "Steam glass: Steam > Millennium > Themes: use 'Transparent', Plugins: enable 'Steam Linux Transparency'."
info "  Main window still black: open Big Picture once and leave it again."
info "TIDAL glass: Ctrl+= > General > System: enable 'Window transparency', Theming > Current theme: glass,"
info "  then restart TIDAL."
