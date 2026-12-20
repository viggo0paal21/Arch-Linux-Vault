#!/usr/bin/env bash
# ==========================================================================
#  install.sh - puts MY OWN rice from this vault onto an Arch Linux PC
#
#  My own setup, built and understood by me (state 20.12.2026):
#  Catppuccin Mocha with the Lavender accent, everywhere the same colours,
#  switchable to other themes (Tokyo Night) with Super + T (rice-theme).
#  Every program reads its colours from ~/.config/themes/current.
#  Hyprland (Lua) + Waybar + rofi + kitty + swaync + starship + fastfetch,
#  GTK 3 (adw-gtk3-dark) and GTK 4 / libadwaita in the theme colours,
#  Neovim with LazyVim, cava + btop in the theme colours,
#  Inter for the bar and apps, JetBrainsMono Nerd Font in the terminal,
#  both in SemiBold (fontconfig/fonts.conf).
#  The old looks (glass/flat with matugen) are in the git branch old-glass-flat,
#  their scripts in old-scripts/.
#
#  1. pacman.conf: [multilib] (Steam, lib32-*), Color, ParallelDownloads;
#     makepkg builds on all CPU cores; then installs the programs my configs
#     need (pacman --needed, AUR via yay)
#  2. leftovers of an old rice (the old AI rice with Quickshell & co., or the
#     old glass/flat look with matugen) are moved into the backup folder so they
#     can't start anymore or get in the way (asks first, nothing is deleted)
#  3. backs up every file it is about to replace, then copies my config files;
#     my home folder (/home/viggo) in them becomes your home folder; another
#     Neovim config (not LazyVim) is moved into the backup as a whole;
#     also ~/.zshrc (your old one goes into the backup)
#  4. fits the rice to this PC (found before copying, written while copying):
#     your monitors in hypr/hyprland.lua (how many, outputs, resolution,
#     refresh rate, arrangement), the MangoHud FPS limit for your refresh rate,
#     your keyboard layout in hypr/settings.lua, your name in fastfetch
#  5. system (as root, every replaced file backed up as <file>.bak-rice):
#     my SDDM login theme, MangoHud + low latency lines in /etc/environment,
#     the low latency Vulkan layer, zsh as login shell, sysctl, earlyoom,
#     zram, GPU always at full speed (NVIDIA or AMD), services
#  6. apps and extras: bluetooth at boot, Nautilus as file manager, GTK theme,
#     fonts, Vencord for Discord; then it asks if Discord, Steam, TIDAL,
#     ZapZap and Zen should get Catppuccin too (catppuccin-apps.sh)
#
#  Not copied (would break another PC): fstab, boot/kernel settings,
#  hostname, users, keyboard layout and language, network/DNS/VPN/firewall.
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
#  Options:  --yes          no questions (old leftovers are moved, the app
#                           themes are NOT installed without asking)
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
    hyprlock                           # lock screen (Super + L)
    xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    grim slurp wl-clipboard            # screenshots (Super + Shift + S area, Print whole screen) -> ~/Pictures/Screenshots + clipboard
    cliphist                           # clipboard history (Super + Shift + V, picked in rofi)
    swayosd                            # volume pop-up for the volume keys
    # bar, launcher, notifications, terminal
    waybar rofi swaync kitty
    libnotify                          # notify-send: rice-theme says which theme is on
    blueman bluez bluez-utils          # bluetooth
    adw-bluetooth                      # Bluetooth window (libadwaita), click on the Waybar bluetooth module
    nm-wifi-gui                        # Wi-Fi GUI (libadwaita), click on the Waybar network module
    awww waypaper                      # wallpaper daemon + picker
    # terminal
    fastfetch starship
    btop cava                          # system monitor + audio visualizer, both in the theme colours (btop/, cava/)
    # fonts: Inter for the bar, rofi, notifications and GTK apps, JetBrainsMono Nerd Font for
    # the terminal and as icon fallback (both made SemiBold by fontconfig/fonts.conf), Noto as fallback
    fontconfig noto-fonts inter-font ttf-jetbrains-mono-nerd
    # GTK and Qt look
    gtk3 gtk4 libadwaita
    adw-gtk-theme                      # GTK 3 theme adw-gtk3-dark (looks like libadwaita), my theme colours on top
    adwaita-icon-theme
    xcursor-simp1e-catpuccin-mocha     # mouse cursor Simp1e-Catppuccin-Mocha (hypr/fixes.lua), from the AUR
    qt6-wayland
    # apps
    nautilus
    code                               # Code - OSS, my editor
    python                             # install.sh and catppuccin-apps.sh use it
    imv                                # image viewer (default for JPEG/PNG in mimeapps.list)
    mpv                                # video player (default for MP4 in mimeapps.list)
    micro                              # terminal editor (default for empty files in mimeapps.list)
    # Neovim with LazyVim (config in nvim/; the first start of nvim downloads LazyVim and the plugins)
    neovim
    git curl unzip                     # lazy.nvim clones the plugins with git; curl + unzip for downloads (blink.cmp, Mason)
    gcc tree-sitter-cli                # nvim-treesitter builds its language parsers
    fzf ripgrep fd                     # LazyVim's pickers: find files (Space Space), search text (Space /)
    lazygit                            # git in Neovim (Space g g)
    discord                            # Vencord is installed in step 6 (Catppuccin theme: catppuccin-apps.sh)
    zen-browser-bin                    # starts through XWayland, see home/.local/share/applications/zen.desktop
    arch-update                        # update icon in the tray
    vibrantlinux                       # per-app color saturation
    # gaming (MANGOHUD=1 in hypr/performance.lua, settings in MangoHud/)
    mangohud lib32-mangohud
    gamemode lib32-gamemode            # started automatically for game windows by performance.lua (no launch options)
    steam                              # needs the [multilib] repo
    millennium                         # Steam themes (AUR); catppuccin-apps.sh makes its theme "Catppuccin Mocha Lavender"
    cmake vulkan-headers vulkan-utility-libraries   # to build the low latency Vulkan layer (step 5)
    earlyoom                           # kills the biggest program before the PC freezes when RAM runs out (system/etc/default/earlyoom)
    zram-generator                     # compressed swap in RAM (system/etc/systemd/zram-generator.conf)
    # login screen and shell
    sddm                               # login screen, my theme "rice" (system/usr/share/sddm/themes/rice)
    zsh zsh-autosuggestions zsh-syntax-highlighting   # my shell (home/.zshrc)
    eza                                # ls / ll / tree in ~/.zshrc
    fetch-git                          # rotating 3D logo (alias fetch in ~/.zshrc, AUR)
    vulkan-tools                       # vulkaninfo: lll-check uses it to test if the layer loads
    flatpak                            # TIDAL (tidal-hifi) comes from Flathub
)

# Vault folders that are NOT ~/.config folders
SKIP_DIRS=(home system old-scripts)

# My home folder. Some configs have it written in them (GTK bookmarks, imports).
# While copying it is changed to the home folder of whoever runs this script.
OLD_HOME="/home/viggo"

# My monitor and the FPS limit that belongs to it. On another PC both are
# changed to fit its monitors (step 4).
MY_FPS_CAP=162                         # 170 Hz - 170² / 3600 = 162 (G-Sync stays active below the refresh rate)

# the picture my SDDM login theme shows (system/usr/share/sddm/themes/rice/theme.conf)
LOCK_PICTURE_DIR=/var/lib/sddm-wallpaper

# "Ultra low latency" in every Vulkan game (also native Linux games): the layer
# low_latency_layer-noapi, built from source (not in pacman/AUR), always on.
# Check it in a running game with: lll-check
LLL_REPO=https://github.com/DatCaptainHorse/low_latency_layer-noapi
LLL_DIR="$HOME/src/low_latency_layer-noapi"
ENV_FILE=/etc/environment
# lines for /etc/environment (read at login, so every program gets them).
# For every GPU:
ENV_LINES=(
    "MANGOHUD=1"                         # MangoHud in every game (FPS limit, vsync from MangoHud/)
    "MANGOHUD_DLSYM=1"                   # MangoHud also in OpenGL games ...
    'LD_PRELOAD=/usr/$LIB/mangohud/libMangoHud_opengl.so'   # ... without launch options ($LIB = lib or lib32)
    "MANGOHUD_CONFIG=read_cfg,no_display,legacy_layout=1"   # read MangoHud.conf, overlay hidden (Shift+F12)
    "LOW_LATENCY_LAYER=1"                # layer on (it is opt-in)
    "LOW_LATENCY_LAYER_HOTKEY=off"       # no Shift+F10 toggle: always on
    "LOW_LATENCY_LAYER_MODE=drain"       # wait until the GPU finished the last frame (like Reflex); fits G-Sync
    "VKD3D_SWAPCHAIN_LATENCY_FRAMES=1"   # DX12 games (Proton): 1 frame queued instead of 3
    "DXVK_CONFIG_FILE=__HOME__/.config/dxvk.conf"   # DX9/10/11 games (Proton): maxFrameLatency 1 (dxvk.conf)
)
# Only with an NVIDIA card:
ENV_LINES_NVIDIA=(
    "__GL_SYNC_TO_VBLANK=1"              # OpenGL vsync (with G-Sync below the FPS limit = no tearing)
    "__GL_MaxFramesAllowed=1"            # OpenGL games: 1 frame queued
    "PROTON_ENABLE_NVAPI=1"              # Proton games can offer NVIDIA Reflex
)

# Leftovers of an old rice: on a PC that still has them, these would keep it
# running or get in the way of this rice.
OLD_RICE=(
    # the old AI rice (Quickshell shell "oled-bw" and its helpers)
    ".config/quickshell" ".config/oled-bw" ".config/quickshell-old-design" ".config/quickshell (opencode box)"
    ".local/state/quickshell"
    ".config/hyprpanel" ".config/nwg-dock-hyprland"     # the old bar and dock
    ".local/bin/kitty-shell"                             # old kitty shell wrapper
    ".config/fontconfig/conf.d/60-qs-system-font.conf"   # old Quickshell font setting: every "sans-serif" app got Noto Sans
    ".config/fontconfig/conf.d/50-jetbrains.conf"        # font file of the old glass/flat look (fonts.conf does it now)
    ".config/hypr/hyprland.conf"                         # old-style config next to hyprland.lua
    ".config/waybar/config"                              # Waybar would read it instead of config.jsonc
    # the old glass/flat look: matugen would keep writing its colours into the configs
    ".config/matugen"
)
OLD_SCRIPTS=(qs "qs-*" quickshell dock fastfetch-fit fastfetch-logo fastfetch-show fastfetch-revert-variants fastfetch-round-logo)
OLD_FONTS_CONF="c042e3b9e4c142e3"      # sha256 (start) of the old AI rice's ~/.config/fontconfig/fonts.conf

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
        -h|--help)     sed -n '2,50p' "$SCRIPT" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *)             echo "unknown option: $arg (see --help)"; exit 1 ;;
    esac
done

CURSOR=Simp1e-Catppuccin-Mocha
UI_FONT='Inter 11'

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
    fit_for_pc "$dst" "$TMP_FILE"
    if [ -e "$dst" ] && ! cmp -s "$TMP_FILE" "$dst"; then
        back_up "$dst"
    fi
    # scripts get 755 (executable), everything else 644 (normal file you can edit)
    local mode=644
    [ -x "$src" ] && mode=755
    install -D -m "$mode" "$TMP_FILE" "$dst"
    COPIED=$((COPIED + 1))
}

# graphics cards (PCI vendor in /sys/class/drm/card*/device/vendor)
SYS_DRM="${SYS_DRM:-/sys/class/drm}"
has_gpu() {            # has_gpu <vendor id>: 0x10de = NVIDIA, 0x1002 = AMD
    local v
    # one file at a time: with nullglob and no card, grep would wait for the keyboard
    for v in "$SYS_DRM"/card*/device/vendor; do
        grep -qsx "$1" "$v" && return 0
    done
    return 1
}
has_nvidia() { has_gpu 0x10de; }
has_amd()    { has_gpu 0x1002; }

# adds KEY=value to /etc/environment if KEY isn't set there yet (an existing
# line is left exactly as it is); the first change backs the file up once
VENCORD_MANUAL=0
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

# ---- system files (as root) ----------------------------------------------

# puts a prepared file to a system path; an existing different file is kept
# once as <file>.bak-rice next to it (that name is never read by the programs)
SYS_CHANGED=0
sys_install() {        # sys_install <prepared file> </absolute/target> [mode]
    local src="$1" dst="$2" mode="${3:-644}"
    if [ -e "$dst" ] && sudo cmp -s "$src" "$dst"; then
        return 0
    fi
    if [ -e "$dst" ] && [ ! -e "$dst.bak-rice" ]; then
        sudo cp -a "$dst" "$dst.bak-rice"
    fi
    sudo install -D -m "$mode" "$src" "$dst"
    SYS_CHANGED=$((SYS_CHANGED + 1))
    info "  $dst"
}

# vault file system/<path> -> /<path> (my home folder in it becomes yours)
sys_put() {            # sys_put <path under system/> [mode]
    home_fixed "$VAULT/system/$1" "$TMP_FILE"
    sys_install "$TMP_FILE" "/$1" "${2:-644}"
}

# systemctl as root, quiet; a failure is only a warning
sysd() {               # sysd <enable|enable --now|restart ...> <unit>
    sudo systemctl "$@" >/dev/null 2>&1
}

# pacman.conf: [multilib] on (steam, lib32-mangohud, lib32-gamemode are only there),
# Color and ParallelDownloads like on my PC. A value you set yourself stays.
fit_pacman_conf() {
    local f=/etc/pacman.conf
    [ -f "$f" ] || return 0
    cp "$f" "$TMP_FILE"
    sed -i -E '/^#[[:space:]]*\[multilib\][[:space:]]*$/,/^#[[:space:]]*Include/ s/^#[[:space:]]*//' "$TMP_FILE"
    sed -i -E 's/^#[[:space:]]*Color[[:space:]]*$/Color/' "$TMP_FILE"
    sed -i -E 's/^#[[:space:]]*ParallelDownloads[[:space:]]*=.*/ParallelDownloads = 5/' "$TMP_FILE"
    if cmp -s "$TMP_FILE" "$f"; then
        info "pacman.conf: [multilib], Color, ParallelDownloads already on"
        return 0
    fi
    [ -e "$f.bak-rice" ] || sudo cp -a "$f" "$f.bak-rice"
    sudo install -m 644 "$TMP_FILE" "$f"
    info "pacman.conf: [multilib] on (Steam, lib32-*), Color, ParallelDownloads = 5 (old one: $f.bak-rice)"
}

# AUR packages build on every CPU core (like MAKEFLAGS in my makepkg.conf)
fit_makepkg() {
    local files=(/etc/makepkg.conf /etc/makepkg.conf.d/*.conf)
    if grep -qsE '^[[:space:]]*MAKEFLAGS=.*-j' "${files[@]}"; then
        info "makepkg: MAKEFLAGS already set"
        return 0
    fi
    # shellcheck disable=SC2016  # $(nproc) is meant for makepkg, not for this script
    printf '%s\n' '# install.sh (Arch-Linux-Vault): build AUR packages on every CPU core' 'MAKEFLAGS="-j$(nproc)"' > "$TMP_FILE"
    sudo install -D -m 644 "$TMP_FILE" /etc/makepkg.conf.d/rice.conf \
        && info "makepkg: builds on every CPU core (/etc/makepkg.conf.d/rice.conf)"
}

# my SDDM login theme "rice" + /etc/sddm.conf selecting it
fit_sddm() {
    local f
    if [ ! -d /usr/share/sddm ]; then
        info "SDDM is not installed: login theme skipped"
        return 0
    fi
    for f in Main.qml metadata.desktop avatar.png background.jpg; do
        sys_put "usr/share/sddm/themes/rice/$f"
    done
    # theme.conf decides the look
    # on someone else's PC no avatar file = the account picture of that user
    local conf="$VAULT/system/usr/share/sddm/themes/rice/theme.conf"
    home_fixed "$conf" "$TMP_FILE"
    [ "$ME" != "$(basename "$OLD_HOME")" ] && sed -i 's/^avatar=.*/avatar=/' "$TMP_FILE"
    sys_install "$TMP_FILE" /usr/share/sddm/themes/rice/theme.conf
    # /etc/sddm.conf wins over sddm.conf.d: Current=rice there. Other themes put a
    # virtual keyboard over the login screen (InputMethod / GreeterEnvironment): off
    if [ -f /etc/sddm.conf ]; then
        cp /etc/sddm.conf "$TMP_FILE"
        if grep -q '^Current=' "$TMP_FILE"; then
            sed -i 's/^Current=.*/Current=rice/' "$TMP_FILE"
        elif grep -q '^\[Theme\]' "$TMP_FILE"; then
            sed -i '/^\[Theme\]/a Current=rice' "$TMP_FILE"
        else
            printf '\n[Theme]\nCurrent=rice\n' >> "$TMP_FILE"
        fi
        sed -i -e 's/^InputMethod=.*/InputMethod=/' -e 's/^GreeterEnvironment=/#GreeterEnvironment=/' "$TMP_FILE"
        sys_install "$TMP_FILE" /etc/sddm.conf
    else
        sys_put etc/sddm.conf
    fi
    sys_put etc/sddm.conf.d/session-log.conf
    if sysd enable sddm.service; then
        info "SDDM: theme rice, starts at boot"
    else
        warn "SDDM: theme rice is set, but SDDM is not enabled (another display manager is active: disable it first)"
    fi
}

# zsh as login shell (my ~/.zshrc keeps its history in ~/.local/state/zsh)
fit_shell() {
    local zsh_bin shell
    mkdir -p "$HOME/.local/state/zsh"
    zsh_bin="$(command -v zsh || true)"
    if [ -z "$zsh_bin" ]; then
        warn "zsh is not installed: login shell not changed"
        return 0
    fi
    shell="$(getent passwd "$ME" | cut -d: -f7)"
    case "$shell" in
        */zsh) info "login shell: zsh already" ;;
        *) if sudo chsh -s "$zsh_bin" "$ME" >/dev/null; then
               info "login shell: zsh (was ${shell:-unknown}; from the next login)"
           else
               warn "could not make zsh the login shell: chsh -s $zsh_bin"
           fi ;;
    esac
}

# graphics card always at full speed, like "Prefer maximum performance" on Windows
fit_maxperf() {
    local clocks gpu mem
    if has_nvidia; then
        clocks="$(nvidia-smi --query-gpu=clocks.max.graphics,clocks.max.memory --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -d ' ')" || true
        gpu="${clocks%%,*}"
        mem="${clocks##*,}"
        if [[ "$gpu" =~ ^[0-9]+$ && "$mem" =~ ^[0-9]+$ ]]; then
            printf '#!/bin/sh\nnvidia-smi -lgc %s,%s\nnvidia-smi -lmc %s,%s\n' "$gpu" "$gpu" "$mem" "$mem" > "$TMP_FILE"
            sys_install "$TMP_FILE" /usr/local/bin/nvidia-maxperf.sh 755
            sys_put etc/systemd/system/nvidia-clocks.service
            sysd daemon-reload
            sysd enable --now nvidia-persistenced.service || warn "nvidia-persistenced could not be enabled"
            if sysd enable nvidia-clocks.service && sysd restart nvidia-clocks.service; then
                info "NVIDIA: core $gpu MHz and memory $mem MHz locked to the maximum (nvidia-clocks.service)"
            else
                warn "NVIDIA: nvidia-clocks.service could not start (systemctl status nvidia-clocks)"
            fi
        else
            warn "NVIDIA: maximum clocks not readable (nvidia-smi), full speed skipped"
        fi
    fi
    if has_amd; then
        sys_put usr/local/bin/amdgpu-maxperf.sh 755
        sys_put etc/systemd/system/amdgpu-clocks.service
        sysd daemon-reload
        if sysd enable amdgpu-clocks.service && sysd restart amdgpu-clocks.service; then
            info "AMD: highest clock level for core and memory (amdgpu-clocks.service)"
        else
            warn "AMD: amdgpu-clocks.service could not start (systemctl status amdgpu-clocks)"
        fi
    fi
}

# small system settings from my PC
fit_system_tweaks() {
    sys_put etc/sysctl.d/99-gaming.conf
    sudo sysctl -q -p /etc/sysctl.d/99-gaming.conf >/dev/null 2>&1 || true
    info "sysctl: split lock mitigation and NMI watchdog off (games stutter less)"
    sys_put etc/modules-load.d/i2c-dev.conf
    sudo modprobe i2c-dev >/dev/null 2>&1 || true
    if [ -e /sys/class/powercap/intel-rapl/intel-rapl:0/energy_uj ]; then
        sys_put etc/tmpfiles.d/intel-rapl.conf
        sudo systemd-tmpfiles --create /etc/tmpfiles.d/intel-rapl.conf >/dev/null 2>&1 || true
        info "Intel CPU: power readable without root (MangoHud shows the CPU watts)"
    fi
    sys_put etc/default/earlyoom
    if sysd enable --now earlyoom.service; then
        info "earlyoom: on (closes the biggest browser tab/program before RAM runs out, never Hyprland/Steam/games)"
    fi
    sys_put etc/systemd/zram-generator.conf
    sysd daemon-reload
    sysd start systemd-zram-setup@zram0.service || true
    info "zram: compressed swap in RAM (zstd), at the latest after a reboot"
}

# everything of an old rice that is on this PC, one path (relative to ~) per line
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
    # the old glass/flat look: Steam and ZapZap start menu entries that start its *-glass scripts
    for f in "$HOME/.local/share/applications/steam.desktop" "$HOME/.local/share/applications/com.rtosta.zapzap.desktop"; do
        [ -f "$f" ] && grep -q -- '-glass' "$f" && printf '%s\n' "${f#"$HOME"/}"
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
    for s in "$SYS_DRM"/card*-*/status; do
        [ "$(cat "$s" 2>/dev/null)" = connected ] || continue
        n="$(basename "$(dirname "$s")")"
        printf '%s\n' "${n#card*-}"
    done
}

# Hyprland runs, but this script was started outside of it (TTY, ssh): find it anyway
find_hyprland() {
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && return 0
    local d newest=""
    for d in "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/hypr/*/; do
        [ -S "$d.socket.sock" ] || continue
        if [ -z "$newest" ] || [ "$d" -nt "$newest" ]; then newest="$d"; fi
    done
    if [ -n "$newest" ]; then
        HYPRLAND_INSTANCE_SIGNATURE="$(basename "$newest")"
        export HYPRLAND_INSTANCE_SIGNATURE
    fi
    return 0
}

# ---- this PC: found BEFORE copying, applied to every file while it is copied ----
# (so a second run finds everything already right and backs nothing up again)

# monitors: hl.monitor lines for this PC (MON_LINES), highest refresh rate (FIT_HZ)
MON_LINES=()
MON_HOW=""
MON_ORDER=""
MON_SAME=0             # 1 = the monitor lines in hyprland.lua already fit
MON_EXACT=1            # 1 = resolution + rate known (Hyprland, last run), 0 = only the names (kernel)
FIT_HZ=""
FIT_CAP=""
detect_monitors() {
    local mons=() line name res rate pos scale
    find_hyprland
    mapfile -t mons < <(hypr_monitors)
    if [ "${#mons[@]}" -gt 0 ]; then
        MON_HOW="from Hyprland"
        for line in "${mons[@]}"; do
            read -r name res rate pos scale <<< "$line"
            [[ "$name" =~ ^[A-Za-z0-9._-]+$ ]] || continue
            MON_LINES+=("hl.monitor({ output = \"$name\", mode = \"$res@$rate\", position = \"${pos:-auto}\", scale = \"${scale:-auto}\" })")
            if [ -z "$FIT_HZ" ] || awk -v a="$rate" -v b="$FIT_HZ" 'BEGIN { exit !(a > b) }'; then FIT_HZ="$rate"; fi
        done
        # left to right, as Hyprland has them now
        MON_ORDER="$(printf '%s\n' "${mons[@]}" | awk '{ split($4, p, "x"); print p[1], $1 }' | sort -n | awk '{ printf "%s%s", sep, $2; sep = ", " }')"
    elif [ -n "$PREV_MONITORS" ]; then
        # can't ask Hyprland now: keep the lines an earlier run wrote
        MON_HOW="from the last run of install.sh"
        mapfile -t MON_LINES <<< "$PREV_MONITORS"
        FIT_HZ="$(printf '%s\n' "$PREV_MONITORS" | sed -nE 's/.*mode *= *"[0-9]+x[0-9]+@([0-9.]+)".*/\1/p' | sort -g | tail -n1)"
    else
        MON_HOW="from the kernel (no refresh rate there: Hyprland takes the biggest resolution with its highest rate)"
        MON_EXACT=0
        while IFS= read -r name; do
            [[ "$name" =~ ^[A-Za-z0-9._-]+$ ]] || continue
            MON_LINES+=("hl.monitor({ output = \"$name\", mode = \"highres\", position = \"auto\", scale = \"auto\" })")
        done < <(kernel_monitors)
    fi
    # FPS limit for the highest refresh rate here (my 162 for 170 Hz: rate - rate² / 3600, keeps G-Sync active)
    if [ -n "$FIT_HZ" ] && awk -v r="$FIT_HZ" 'BEGIN { exit !(r >= 30) }'; then
        FIT_CAP="$(awk -v r="$FIT_HZ" 'BEGIN { printf "%d", r - r * r / 3600 + 0.5 }')"
    fi
}

# writes MON_LINES into a copy of hyprland.lua (unless the lines there already fit)
apply_monitors() {     # apply_monitors <copy of hyprland.lua>
    [ "${#MON_LINES[@]}" -gt 0 ] || return 0
    # only the names known, and this is my own PC: my exact line stays
    [ "$MON_EXACT" -eq 0 ] && [ "$ME" = "$(basename "$OLD_HOME")" ] && return 0
    local rc=0
    MON_EXACT="$MON_EXACT" python3 - "$1" "${MON_LINES[@]}" <<'PY' || rc=$?
import os, re, sys
f, new = sys.argv[1], sys.argv[2:]
s = open(f).read()
cur = re.findall(r'^hl\.monitor\(.*$', s, re.M)
def parse(line):
    o = re.search(r'output *= *"([^"]+)"', line)
    m = re.search(r'mode *= *"([^"]+)"', line)
    return (o.group(1) if o else None, m.group(1) if m else '')
def same_mode(a, b):
    x, y = re.match(r'(\d+x\d+)@([\d.]+)', a), re.match(r'(\d+x\d+)@([\d.]+)', b)
    if x and y:
        return x.group(1) == y.group(1) and abs(float(x.group(2)) - float(y.group(2))) < 1
    return a == b
if os.environ['MON_EXACT'] == '1' and len(cur) == len(new):
    have = dict(parse(l) for l in cur)
    if all(parse(l)[0] in have and same_mode(have[parse(l)[0]], parse(l)[1]) for l in new):
        sys.exit(10)   # the lines there already fit this PC
out, done = [], False
for line in s.split('\n'):
    if line.startswith('-- set by install.sh for this PC'):
        continue
    if line.startswith('hl.monitor('):
        if not done:
            out.append("-- set by install.sh for this PC's monitors")
            out.extend(new)
            done = True
        continue
    out.append(line)
if not done:
    out += ["-- set by install.sh for this PC's monitors"] + new
open(f, 'w').write('\n'.join(out))
PY
    [ "$rc" -eq 10 ] && MON_SAME=1
    return 0
}

# MangoHud: my FPS limit 162 -> the one for this PC's refresh rate (files with their own limit stay)
apply_fps() {          # apply_fps <copy of a MangoHud .conf>
    [ -n "$FIT_CAP" ] && [ "$FIT_CAP" != "$MY_FPS_CAP" ] || return 0
    sed -i -E "s/^fps_limit=$MY_FPS_CAP([^0-9]|$)/fps_limit=$FIT_CAP\\1/" "$1"
}

# keyboard layout of this PC: the system setting (the same one the login screen uses),
# else the running Hyprland. Plain xkb names only, nothing else gets into hyprland.lua
KB_LAYOUT=""
KB_VARIANT=""
KB_OPTIONS=""
KB_FROM=""
detect_keyboard() {
    local l="" v="" o="" st x11=/etc/X11/xorg.conf.d/00-keyboard.conf vc=/etc/vconsole.conf
    if command -v localectl >/dev/null && st="$(localectl status 2>/dev/null)"; then
        l="$(sed -nE 's/^ *X11 Layout: *//p' <<< "$st")"
        v="$(sed -nE 's/^ *X11 Variant: *//p' <<< "$st")"
        o="$(sed -nE 's/^ *X11 Options: *//p' <<< "$st")"
        [ "$l" = n/a ] && l=""
        [ "$v" = n/a ] && v=""
        [ "$o" = n/a ] && o=""
        [ -n "$l" ] && KB_FROM="the system (localectl)"
    fi
    if [ -z "$l" ] && [ -f "$x11" ]; then
        l="$(sed -nE 's/.*Option *"XkbLayout" *"([^"]*)".*/\1/p' "$x11" | head -n1)"
        v="$(sed -nE 's/.*Option *"XkbVariant" *"([^"]*)".*/\1/p' "$x11" | head -n1)"
        o="$(sed -nE 's/.*Option *"XkbOptions" *"([^"]*)".*/\1/p' "$x11" | head -n1)"
        [ -n "$l" ] && KB_FROM="the system ($x11)"
    fi
    if [ -z "$l" ] && [ -f "$vc" ]; then
        l="$(sed -nE 's/^XKBLAYOUT=//p' "$vc" | tr -d '"' | head -n1)"
        v="$(sed -nE 's/^XKBVARIANT=//p' "$vc" | tr -d '"' | head -n1)"
        o="$(sed -nE 's/^XKBOPTIONS=//p' "$vc" | tr -d '"' | head -n1)"
        if [ -z "$l" ]; then
            # console keymap: de-latin1 -> de, uk -> gb
            l="$(sed -nE 's/^KEYMAP=//p' "$vc" | tr -d '"' | head -n1)"
            l="${l%%-*}"
            [ "$l" = uk ] && l=gb
        fi
        [ -n "$l" ] && KB_FROM="the system ($vc)"
    fi
    if [ -z "$l" ] && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null; then
        IFS='|' read -r l v o < <(hyprctl devices -j 2>/dev/null | python3 -c '
import json, sys
try:
    k = json.load(sys.stdin).get("keyboards", [])
except Exception:
    k = []
k = [x for x in k if x.get("main")] or k
print("|".join(str(k[0].get(f, "")) for f in ("layout", "variant", "options")) if k else "||")' 2>/dev/null) || true
        [ -n "$l" ] && KB_FROM="the running Hyprland"
    fi
    # terminate:ctrl_alt_bksp only kills an X server: nothing for Hyprland
    o="$(tr ',' '\n' <<< "$o" | grep -v '^terminate:' | paste -sd, - || true)"
    [[ "$l" =~ ^[A-Za-z0-9_,()-]+$ ]] || l=""
    [[ "$v" =~ ^[A-Za-z0-9_,()-]*$ ]] || v=""
    [[ "$o" =~ ^[A-Za-z0-9_,:()+-]*$ ]] || o=""
    [ -n "$l" ] || KB_FROM=""
    KB_LAYOUT="$l"
    KB_VARIANT="$v"
    KB_OPTIONS="$o"
}

# writes the keyboard layout into a copy of hyprland.lua (input = { kb_layout ... })
apply_keyboard() {     # apply_keyboard <copy of hyprland.lua>
    [ -n "$KB_LAYOUT" ] || return 0
    KB_LAYOUT="$KB_LAYOUT" KB_VARIANT="$KB_VARIANT" KB_OPTIONS="$KB_OPTIONS" python3 - "$1" <<'PY'
import os, re, sys
f = sys.argv[1]
s = open(f).read()
want = [('kb_layout', os.environ['KB_LAYOUT']), ('kb_variant', os.environ['KB_VARIANT']), ('kb_options', os.environ['KB_OPTIONS'])]
line = re.compile(r'^([ \t]*)(kb_layout|kb_variant|kb_options)[ \t]*=[ \t]*"[^"\n]*"[ \t]*,?[ \t]*\n', re.M)
first = line.search(s)
if not first:
    sys.exit(0)
have = dict(re.findall(r'^[ \t]*(kb_layout|kb_variant|kb_options)[ \t]*=[ \t]*"([^"\n]*)"', s, re.M))
if all(have.get(k, '') == v for k, v in want):
    sys.exit(0)
new = ''.join(f'{first.group(1)}{k} = "{v}",\n' for k, v in want if v or k == 'kb_layout')
s = line.sub('', s)
s = s[:first.start()] + new + s[first.start():]
open(f, 'w').write(s)
PY
}

# name in the small fastfetch (ff): yours (full name of the account, else the login name)
FF_NAME=""
detect_name() {
    local gecos
    gecos="$(getent passwd "$ME" | cut -d: -f5 | cut -d, -f1)"
    FF_NAME="${gecos:-${ME^}}"
    FF_NAME="${FF_NAME//[\"\\]/}"
}
apply_name() {         # apply_name <copy of fastfetch/ff.jsonc>
    [ -n "$FF_NAME" ] && [ "$FF_NAME" != "Viggo" ] || return 0
    FF_NAME="$FF_NAME" python3 - "$1" <<'PY'
import os, re, sys
f = sys.argv[1]
s = open(f).read()
s = re.sub(r'("key":\s*"User:",\s*"format":\s*)"Viggo"', lambda m: m.group(1) + '"' + os.environ['FF_NAME'] + '"', s)
open(f, 'w').write(s)
PY
}

# applies everything above to the copy of one file before it is compared and installed
fit_for_pc() {         # fit_for_pc <target> <copy>
    case "$1" in
        "$HOME/.config/hypr/hyprland.lua")  apply_monitors "$2" ;;
        "$HOME/.config/hypr/settings.lua")  apply_keyboard "$2" ;;
        "$HOME"/.config/MangoHud/*.conf)    apply_fps "$2" ;;
        "$HOME/.config/fastfetch/ff.jsonc") apply_name "$2" ;;
    esac
    return 0
}

# Catppuccin for Discord, Steam, TIDAL, ZapZap and Zen (asks first; the apps must be closed)
fit_app_themes() {
    local answer=n
    if [ "$ASSUME_YES" -eq 1 ]; then
        info "app themes: not installed with --yes; later: $VAULT/catppuccin-apps.sh"
        return 0
    fi
    printf '    Catppuccin for Discord, Steam, TIDAL, ZapZap and Zen too (catppuccin-apps.sh)? [Y/n] '
    read -r answer < "$TTY" || answer=n
    case "$answer" in n|N|no|nein) info "app themes skipped; later: $VAULT/catppuccin-apps.sh"; return 0 ;; esac
    if bash "$VAULT/catppuccin-apps.sh"; then
        info "app themes installed (undo: $VAULT/catppuccin-apps.sh undo)"
    else
        warn "app themes not installed (an app was still open?): close the apps, then run $VAULT/catppuccin-apps.sh"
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
if [ ! -f "$SCRIPT" ] || [ -z "$VAULT" ] || [ ! -d "$VAULT/hypr" ] || [ ! -f "$VAULT/catppuccin-apps.sh" ]; then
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

say "Arch-Linux-Vault: my own rice (Catppuccin Mocha, Lavender)"
info "Vault:   $VAULT"
info "Home:    $HOME"
[ "$DO_PACKAGES" -eq 1 ] && info "1. pacman.conf ([multilib], Color, ParallelDownloads), makepkg on all cores, then install programs (pacman --needed, AUR via yay)"
info "2. leftovers of an old rice (old AI rice, old glass/flat look with matugen): moved into the backup (asks first)"
info "3. copy my config files and ~/.zshrc (old versions go to $BACKUP; another Neovim config that is not LazyVim is moved there as a whole)"
info "4. fit to this PC: monitors (number, resolution, Hz, arrangement), MangoHud FPS limit, keyboard layout, your name in fastfetch"
info "5. system (sudo): SDDM theme rice, MangoHud + low latency lines in /etc/environment, low latency Vulkan layer, zsh as login shell, sysctl, earlyoom, zram, GPU at full speed (NVIDIA/AMD)"
info "6. apps and extras: bluetooth, group gamemode, Nautilus, GTK theme, font ${UI_FONT% *}, font cache, Vencord; asks about Catppuccin for Discord/Steam/TIDAL/ZapZap/Zen"
info "not copied: fstab, boot/kernel settings, hostname, users, keyboard layout + language, network/DNS/VPN/firewall"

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

    # [multilib] etc. first: Steam and the lib32 packages are only there
    fit_pacman_conf
    fit_makepkg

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
    say "2. Leftovers of an old rice found"
    info "These belong to an old rice (old AI rice or the old glass/flat look); they would start it again or get in the way:"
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
        info "${#OLD_FOUND[@]} old things moved; nothing of the old rice starts anymore after logging in again"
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

# this PC's monitors, keyboard and name: found now, written while copying (step 4 shows them)
detect_monitors
detect_keyboard
detect_name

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

# single files -> ~/.config (starship prompt, default apps, DXVK low latency)
put_file "$VAULT/starship.toml" "$HOME/.config/starship.toml"
put_file "$VAULT/mimeapps.list" "$HOME/.config/mimeapps.list"
put_file "$VAULT/dxvk.conf" "$HOME/.config/dxvk.conf"

# home/ -> ~ (scripts in ~/.local/bin, Zen starter in ~/.local/share/applications, ~/.zshrc)
while IFS= read -r -d '' f; do
    put_file "$f" "$HOME/${f#"$VAULT"/home/}"
done < <(find "$VAULT/home" -type f -print0)

# theme switcher (rice-theme, Super + T): every program reads its colours through the link
# ~/.config/themes/current, btop and cava through their own link to it. The loops above copy
# only real files, not links, so the links are made here. A theme already picked here stays.
THEMES_DIR="$HOME/.config/themes"
THEME="$(basename "$(readlink "$THEMES_DIR/current" 2>/dev/null)")"
if [ -z "$THEME" ] || [ ! -d "$THEMES_DIR/$THEME" ]; then
    THEME=catppuccin-mocha
fi
ln -sfn "$THEME" "$THEMES_DIR/current"
mkdir -p "$HOME/.config/btop/themes" "$HOME/.config/cava/themes"
ln -sfn ../../themes/current/btop.theme "$HOME/.config/btop/themes/current.theme"
ln -sfn ../../themes/current/cava "$HOME/.config/cava/themes/current"
# starship can't load other files: its palette line has to name the same theme
sed -i "s/^palette = .*/palette = \"$THEME\"/" "$HOME/.config/starship.toml"
info "colour theme: $THEME (switch with Super + T, or: rice-theme <name>)"

info "$COPIED files copied, $BACKED_UP old versions backed up"

# ---- 4. fit to this PC ---------------------------------------------------

say "4. Fitted to this PC"
if [ "${#MON_LINES[@]}" -eq 0 ]; then
    warn "no monitor found: hyprland.lua keeps mine (DP-1, 2560x1440 at 170 Hz), other monitors get Hyprland's default"
elif [ "$MON_EXACT" -eq 0 ] && [ "$ME" = "$(basename "$OLD_HOME")" ]; then
    info "monitors: my line in hyprland.lua stays (only the names were readable here)"
elif [ "$MON_SAME" -eq 1 ]; then
    info "monitors $MON_HOW: the lines in hyprland.lua already fit (${#MON_LINES[@]} monitor(s), same resolution and refresh rate)"
else
    info "monitors $MON_HOW (${#MON_LINES[@]} in hyprland.lua, at the end):"
    for line in "${MON_LINES[@]}"; do info "  $line"; done
    if [ -n "$MON_ORDER" ] && [ "${#MON_LINES[@]}" -gt 1 ]; then
        info "  arrangement left to right: $MON_ORDER (wrong? swap the position values in hyprland.lua)"
    fi
fi
if [ -n "$FIT_CAP" ]; then
    info "MangoHud FPS limit $FIT_CAP for $FIT_HZ Hz (mine: $MY_FPS_CAP for 170 Hz; files with their own limit stay)"
else
    info "MangoHud FPS limit stays $MY_FPS_CAP for now (refresh rate unknown)"
fi
if [ "$MON_EXACT" -eq 0 ] || [ "${#MON_LINES[@]}" -eq 0 ]; then
    warn "resolution/refresh rate not readable outside of Hyprland: after the first login into Hyprland run once more:"
    warn "  ~/config-backup/install.sh --yes --no-packages"
fi
if [ -n "$KB_LAYOUT" ]; then
    info "keyboard: $KB_LAYOUT${KB_VARIANT:+ ($KB_VARIANT)}${KB_OPTIONS:+, options $KB_OPTIONS} from $KB_FROM (hypr/settings.lua)"
else
    warn "keyboard layout of this PC not found: settings.lua keeps mine (de)"
fi
[ "$FF_NAME" != "Viggo" ] && info "name in fastfetch (ff): $FF_NAME"
# my SDDM login theme shows the picture from here
if [ ! -d "$LOCK_PICTURE_DIR" ] || [ ! -w "$LOCK_PICTURE_DIR" ]; then
    sudo install -d -o "$ME" -g "$(id -gn)" -m 755 "$LOCK_PICTURE_DIR" \
        && info "folder $LOCK_PICTURE_DIR ready (the login screen shows the picture from there)"
fi
if [ -w "$LOCK_PICTURE_DIR" ] && [ ! -e "$LOCK_PICTURE_DIR/current" ]; then
    install -m 644 "$VAULT/system/usr/share/sddm/themes/rice/background.jpg" "$LOCK_PICTURE_DIR/current" \
        && info "login screen picture: the one of my SDDM theme (yours: copy a picture to $LOCK_PICTURE_DIR/current)"
fi

# ---- 5. system -----------------------------------------------------------

say "5. System (as root; a replaced file is kept as <file>.bak-rice next to it)"

fit_sddm

# MangoHud + low latency lines in /etc/environment (the NVIDIA ones only with NVIDIA)
for line in "${ENV_LINES[@]}"; do
    # MangoHud for OpenGL through LD_PRELOAD only if MangoHud is there (else every program would complain)
    if [[ "$line" == LD_PRELOAD=* ]] && [ ! -e /usr/lib/mangohud/libMangoHud_opengl.so ]; then
        warn "MangoHud is not installed: LD_PRELOAD line left out (run install.sh again after installing mangohud)"
        continue
    fi
    env_line "${line//__HOME__/$HOME}"
done
if has_nvidia; then
    for line in "${ENV_LINES_NVIDIA[@]}"; do
        env_line "$line"
    done
else
    info "no NVIDIA card: __GL_SYNC_TO_VBLANK, __GL_MaxFramesAllowed and PROTON_ENABLE_NVAPI not set"
fi
if [ "$ENV_ADDED" -gt 0 ]; then
    info "$ENV_ADDED lines added to $ENV_FILE (active after the next login)"
fi

# "Ultra low latency" in every game: Vulkan layer low_latency_layer-noapi, built from
# source. Check it in a running game with: lll-check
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

fit_shell
fit_system_tweaks
fit_maxperf
[ "$SYS_CHANGED" -gt 0 ] && info "$SYS_CHANGED system files written"

# ---- 6. apps and extras ---------------------------------------------------

say "6. Apps and extras"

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
    # Wayland GTK apps read theme, cursor and font from here (my colours are in gtk-3.0/ and gtk-4.0/)
    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' 2>/dev/null \
        && gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null \
        && gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR" 2>/dev/null \
        && gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null \
        && gsettings set org.gnome.desktop.interface font-name "$UI_FONT" 2>/dev/null \
        && gsettings set org.gnome.desktop.interface document-font-name "$UI_FONT" 2>/dev/null \
        && gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 11' 2>/dev/null \
        && info "GTK: theme adw-gtk3-dark, dark mode, cursor $CURSOR 24, font $UI_FONT"
    # text snapped to the pixel grid (same as gtk-4.0/settings.ini); grayscale = no "Smooth text"
    gsettings set org.gnome.desktop.interface font-hinting 'slight' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface font-antialiasing 'grayscale' 2>/dev/null || true
    if gsettings range org.gnome.desktop.interface font-rendering >/dev/null 2>&1; then
        gsettings set org.gnome.desktop.interface font-rendering 'manual' 2>/dev/null || true
    fi
    # no blueman icon in the tray (Waybar has its own bluetooth module); blueman-applet keeps running
    gsettings set org.blueman.general plugin-list '["!StatusNotifierItem"]' 2>/dev/null \
        && info "blueman tray icon off"
fi
mkdir -p "$HOME/Pictures/Screenshots" "$HOME/Wallpapers" && info "folders ~/Pictures/Screenshots and ~/Wallpapers ready"
if command -v fc-cache >/dev/null; then
    fc-cache -f >/dev/null && info "font cache rebuilt (Inter + JetBrainsMono in SemiBold, fontconfig/fonts.conf)"
fi

# Discord: Vencord (it loads the Catppuccin theme from catppuccin-apps.sh)
if [ "$DO_PACKAGES" -eq 1 ] && pacman -Q discord >/dev/null 2>&1; then
    vi="$(mktemp)"
    if curl -fsSL -o "$vi" https://github.com/Vencord/Installer/releases/latest/download/VencordInstallerCli-linux \
        && chmod +x "$vi" && timeout 300 sudo "$vi" -install -branch stable >/dev/null 2>&1; then
        info "Discord: Vencord installed (Discord updated itself and the theme is gone? run install.sh again)"
    else
        warn "Vencord could not be installed by itself; do it by hand (see the end)"
        VENCORD_MANUAL=1
    fi
    rm -f "$vi"
fi

# Catppuccin for the apps (asks first)
fit_app_themes

say "Done"
[ "$BACKED_UP" -gt 0 ] || [ "${#OLD_FOUND[@]}" -gt 0 ] || [ "$OLD_NVIM" -eq 1 ] && info "backup of everything replaced or moved: $BACKUP"
info "Reboot now: SDDM with my theme, zsh, the environment variables, zram and the GPU settings load at boot."
info "Neovim: the first start of nvim downloads LazyVim and its plugins (needs internet, takes a moment)."
info "After a Steam update run $VAULT/catppuccin-apps.sh steam again (Steam renames its classes)."
if [ "$VENCORD_MANUAL" -eq 1 ]; then
    info "Discord by hand: close Discord, then:"
    info "  curl -L -o ~/vencord-installer https://github.com/Vencord/Installer/releases/latest/download/VencordInstallerCli-linux && chmod +x ~/vencord-installer && sudo ~/vencord-installer -install -branch stable"
fi
