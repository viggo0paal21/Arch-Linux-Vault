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
#  Two looks of the same rice:
#    glass (this script):    see-through + blur, rounded, Inter
#    flat  (install-flat.sh): solid "surface" color from the wallpaper, square,
#                             JetBrainsMono everywhere, Adwaita cursor.
#                             = everything from glass + the files in flat/ on top
#  Running the other one switches between them (old files go to the backup).
#  Each run also saves its look for the switcher "rice" (~/.local/bin/rice):
#  after running both scripts once, "rice glass" / "rice flat" switch in one go.
#
#  1. pacman.conf: [multilib] (Steam, lib32-*), Color, ParallelDownloads;
#     makepkg builds on all CPU cores; then installs the programs my configs
#     need (pacman --needed, AUR via yay)
#  2. old AI rice still there (Quickshell & co.)? Moves it into the backup
#     folder so it can't start anymore (asks first, nothing is deleted)
#  3. backs up every file it is about to replace, then copies my config files;
#     my home folder (/home/viggo) in them becomes your home folder; another
#     Neovim config (not LazyVim) is moved into the backup as a whole;
#     also ~/.zshrc (your old one goes into the backup)
#  4. fits the rice to this PC (found before copying, written while copying):
#     your monitors in hyprland.lua (how many, outputs, resolution, refresh
#     rate, arrangement), the MangoHud FPS limit for your refresh rate, your
#     keyboard layout, your name in fastfetch, your picture on the lock screen;
#     Waypaper -> matugen, the folder for the lock screen picture, the first
#     accent color from the wallpaper on your screen
#  5. system (as root, every replaced file backed up as <file>.bak-rice):
#     my SDDM login theme, MangoHud + low latency lines in /etc/environment,
#     the low latency Vulkan layer, zsh as login shell, sysctl, earlyoom,
#     zram, GPU always at full speed (NVIDIA or AMD), services
#  6. apps and extras: glass in Zen, Discord (Vencord is installed),
#     Steam (Millennium) and TIDAL switched on; bluetooth at boot, Nautilus as
#     file manager, GTK theme, fonts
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
#  Options:  --yes          no questions (the old rice is moved without asking)
#            --no-packages  only copy the files, install nothing
#            --flat         the flat look (same as install-flat.sh)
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
    breeze breeze-cursors              # mouse cursor breeze_cursors (hypr/system.lua)
    adwaita-cursors                    # mouse cursor of the flat look (flat/hypr/system.lua)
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
    earlyoom                           # kills the biggest program before the PC freezes when RAM runs out (system/etc/default/earlyoom)
    zram-generator                     # compressed swap in RAM (system/etc/systemd/zram-generator.conf)
    # login screen and shell
    sddm                               # login screen, my theme "rice" (system/usr/share/sddm/themes/rice)
    zsh zsh-autosuggestions zsh-syntax-highlighting   # my shell (home/.zshrc)
    eza                                # ls / ll / tree in ~/.zshrc
    fetch-git                          # rotating 3D logo (alias fetch in ~/.zshrc, AUR)
    vulkan-tools                       # vulkaninfo: lll-check uses it to test if the layer loads
    flatpak                            # TIDAL (tidal-hifi) comes from Flathub, my theme in home/.var/
)

# Vault folders that are NOT ~/.config folders
SKIP_DIRS=(home legacy-ai system zen-profile flat)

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
RICE=glass

for arg in "$@"; do
    case "$arg" in
        --yes|-y)      ASSUME_YES=1 ;;
        --no-packages) DO_PACKAGES=0 ;;
        --flat)        RICE=flat ;;
        --glass)       RICE=glass ;;
        -h|--help)     sed -n '2,58p' "$SCRIPT" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *)             echo "unknown option: $arg (see --help)"; exit 1 ;;
    esac
done

# what differs between the two looks outside the copied files
if [ "$RICE" = flat ]; then
    CURSOR=Adwaita; UI_FONT='JetBrainsMono Nerd Font Propo 11'
else
    CURSOR=breeze_cursors; UI_FONT='JetBrainsMono Nerd Font Propo 11'
fi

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
    # theme.conf decides the look (Main.qml is the same for both): glass or flat/system/...
    # on someone else's PC no avatar file = the account picture of that user
    local conf="$VAULT/system/usr/share/sddm/themes/rice/theme.conf"
    [ "$RICE" = flat ] && [ -f "$VAULT/flat/system/usr/share/sddm/themes/rice/theme.conf" ] \
        && conf="$VAULT/flat/system/usr/share/sddm/themes/rice/theme.conf"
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
        info "SDDM: theme rice ($RICE look), starts at boot"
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

# the Zen profiles that are really used (installs.ini, else the default in profiles.ini)
zen_profiles() {
    local dir
    for dir in "$HOME/.config/zen" "$HOME/.zen"; do
        [ -f "$dir/profiles.ini" ] || continue
        python3 - "$dir" <<'PY' || true
import configparser, os, sys
d = sys.argv[1]
def read(name):
    c = configparser.ConfigParser(interpolation=None, strict=False)
    c.optionxform = str
    c.read(os.path.join(d, name))
    return c
paths = []
ins, prof = read('installs.ini'), read('profiles.ini')
for sec in ins.sections():
    if ins[sec].get('Default'):
        paths.append(ins[sec]['Default'])
if not paths:
    for sec in prof.sections():
        if sec.startswith('Install') and prof[sec].get('Default'):
            paths.append(prof[sec]['Default'])
if not paths:
    for sec in prof.sections():
        if prof[sec].get('Default') == '1' and prof[sec].get('Path'):
            paths.append(prof[sec]['Path'])
for p in dict.fromkeys(paths):
    full = p if os.path.isabs(p) else os.path.join(d, p)
    if os.path.isdir(full):
        print(full)
PY
    done
}

# Zen glass: the mod "Transparent Zen" + its settings (zen-profile/), in every used profile
fit_zen() {
    local prof f rel mods=0 profs=()
    mapfile -t profs < <(zen_profiles)
    if [ "${#profs[@]}" -eq 0 ]; then
        info "Zen: no profile yet (start Zen once, then run install.sh again for the glass)"
        return 0
    fi
    if pgrep -x zen >/dev/null || pgrep -x zen-bin >/dev/null; then
        warn "Zen is open: close it and run install.sh again for the glass (Zen would overwrite the mod list)"
        return 0
    fi
    for prof in "${profs[@]}"; do
        # the mod's own files
        while IFS= read -r -d '' f; do
            rel="${f#"$VAULT"/zen-profile/}"
            [ "$rel" = "user.js" ] || [ "$rel" = "zen-themes.json" ] || [ "$rel" = "chrome/zen-themes.css" ] && continue
            put_file "$f" "$prof/$rel"
        done < <(find "$VAULT/zen-profile" -type f -print0)
        # mod list: my mod added, mods you already have stay
        mods="$(python3 - "$VAULT/zen-profile/zen-themes.json" "$prof/zen-themes.json" "$TMP_FILE" <<'PY'
import json, os, sys
mine, theirs, out = sys.argv[1:4]
m = json.load(open(mine))
try:
    t = json.load(open(theirs)) if os.path.exists(theirs) else {}
except Exception:
    t = {}
others = [k for k in t if k not in m]
t.update(m)
json.dump(t, open(out, 'w'), indent=2)
print(len(others))
PY
)"
        if [ ! -f "$prof/zen-themes.json" ] || ! python3 -c 'import json,sys; sys.exit(json.load(open(sys.argv[1])) != json.load(open(sys.argv[2])))' "$TMP_FILE" "$prof/zen-themes.json" 2>/dev/null; then
            [ -f "$prof/zen-themes.json" ] && back_up "$prof/zen-themes.json"
            cat "$TMP_FILE" > "$prof/zen-themes.json"
        fi
        # the CSS Zen builds from the mods: mine, unless you have other mods (Zen rebuilds it then)
        if [ "$mods" = "0" ]; then
            put_file "$VAULT/zen-profile/chrome/zen-themes.css" "$prof/chrome/zen-themes.css"
        else
            warn "Zen: you have $mods other mod(s); if the glass doesn't show, switch 'Transparent Zen' off and on in Zen's settings (Zen Mods)"
        fi
        # settings: my user_pref lines replace the same prefs, the rest of your user.js stays
        zsrc="$VAULT/zen-profile/user.js"
        if [ "$RICE" = flat ]; then
            # flat look: solid surface color from matugen instead of the glass black
            surface="$(sed -n 's/^@define-color surface \(#[0-9a-fA-F]\{6\}\);.*/\1/p' "$HOME/.config/waybar/colors.css" 2>/dev/null | head -n1)"
            sed "s|\"mod.sameerasw.zen_transparency_color\", \"#[0-9a-fA-F]*\"|\"mod.sameerasw.zen_transparency_color\", \"${surface:-#131313}\"|" \
                "$VAULT/zen-profile/user.js" > "$TMP_FILE.zen"
            zsrc="$TMP_FILE.zen"
        fi
        python3 - "$zsrc" "$prof/user.js" "$TMP_FILE" <<'PY'
import os, re, sys
mine, theirs, out = sys.argv[1:4]
BEGIN, END = '// >>> Arch-Linux-Vault (install.sh) >>>', '// <<< Arch-Linux-Vault (install.sh) <<<'
pref = re.compile(r'^\s*user_pref\(\s*"([^"]+)"')
m = open(mine).read().splitlines()
names = {pref.match(l).group(1) for l in m if pref.match(l)}
t = open(theirs).read().splitlines() if os.path.exists(theirs) else []
keep, inside = [], False
for l in t:
    if l.strip() == BEGIN:
        inside = True
    elif l.strip() == END:
        inside = False
    elif not inside and not (pref.match(l) and pref.match(l).group(1) in names):
        keep.append(l)
while keep and not keep[-1].strip():
    keep.pop()
lines = keep + ([''] if keep else []) + [BEGIN] + m + [END]
open(out, 'w').write('\n'.join(lines) + '\n')
PY
        if ! cmp -s "$TMP_FILE" "$prof/user.js"; then
            [ -f "$prof/user.js" ] && back_up "$prof/user.js"
            cat "$TMP_FILE" > "$prof/user.js"
        fi
        if [ "$RICE" = flat ]; then
            # from now on matugen writes this profile's user.js with every new wallpaper
            [ -f "$HOME/.config/matugen/config.toml" ] && sed -i "s|^output_path = '~/.config/zen/[^']*/user.js'|output_path = '$prof/user.js'|" "$HOME/.config/matugen/config.toml"
            info "Zen: flat look in profile $(basename "$prof") (mod Transparent Zen, solid surface color)"
        else
            info "Zen: glass on in profile $(basename "$prof") (mod Transparent Zen, 0.75 black, blur)"
        fi
    done
}

# Steam: its start menu entry (and steam:// links) start steam-glass instead. Since the Steam update
# of 16.12.2026 the main window would get no transparency flags; steam-glass sets them in Steam's
# UI before Steam starts (both looks, Steam's own files are patched with the same size; see the script)
fit_steam() {
    local sys=/usr/share/applications/steam.desktop d="$HOME/.local/share/applications/steam.desktop"
    [ -f "$sys" ] || return 0          # Steam not installed: nothing to do
    sed -E "s#^Exec=(/usr/bin/)?steam( |\$)#Exec=$HOME/.local/bin/steam-glass\\2#" "$sys" > "$TMP_FILE"
    if [ -e "$d" ] && ! cmp -s "$TMP_FILE" "$d"; then back_up "$d"; fi
    install -D -m 644 "$TMP_FILE" "$d"
    info "Steam: start menu entry and steam:// links start steam-glass (see-through main window)"
}

# sets my glass settings in an app's JSON config; a different old file goes into the backup
# ZapZap (WhatsApp): its start menu entry starts zapzap-glass instead, which makes ZapZap glass in the
# glass look and starts it normally in the flat look (ZapZap's own files are never changed)
fit_zapzap() {
    local sys d="$HOME/.local/share/applications/com.rtosta.zapzap.desktop"
    sys="$(ls /usr/share/applications/*zapzap*.desktop 2>/dev/null | head -n1)"
    [ -n "$sys" ] || return 0          # ZapZap not installed: nothing to do
    sed "s|^Exec=[^ ]*|Exec=$HOME/.local/bin/zapzap-glass|" "$sys" > "$TMP_FILE"
    if [ -e "$d" ] && ! cmp -s "$TMP_FILE" "$d"; then back_up "$d"; fi
    install -D -m 644 "$TMP_FILE" "$d"
    info "ZapZap: start menu entry starts zapzap-glass (glass only in the glass look)"
    # ZapZap loads ~/.local/share/ZapZap/customizations/global/css/*.css (rice-font.css: JetBrains
    # for WhatsApp) only with "custom CSS" switched on: [custom] global\css\enabled=true
    local c="$HOME/.config/ZapZap/ZapZap.conf" state
    state="$(python3 - "$c" "$TMP_FILE" <<'PY'
import os, re, sys
f, out = sys.argv[1:3]
s = open(f, encoding='utf-8').read() if os.path.exists(f) else ''
key = 'global\\css\\enabled=true'
m = re.search(r'^\[custom\]\n((?:(?!\[).*\n?)*)', s, re.M)
if m and re.search(r'^global\\css\\enabled=true$', m.group(1), re.M): print('same'); sys.exit(0)
if m:
    body = re.sub(r'^global\\css\\enabled=.*\n?', '', m.group(1), flags=re.M)
    s = s[:m.start(1)] + key + '\n' + body + s[m.end(1):]
else:
    s = '[custom]\n' + key + '\n' + ('\n' + s if s else '')
open(out, 'w', encoding='utf-8').write(s); print('changed')
PY
)"
    if [ "$state" = changed ]; then
        [ -e "$c" ] && back_up "$c"
        install -D -m 600 "$TMP_FILE" "$c"
        info "ZapZap: custom CSS on (rice-font.css: JetBrainsMono Nerd Font Propo for WhatsApp)"
    fi
}

json_glass() {         # json_glass <file> <vencord|millennium|tidal>
    local f="$1" state
    state="$(python3 - "$f" "$2" "$TMP_FILE" <<'PY'
import json, os, sys
f, what, out = sys.argv[1:4]
try:
    d = json.load(open(f)) if os.path.exists(f) else {}
except Exception:
    print('broken'); sys.exit(0)
before = json.dumps(d, sort_keys=True)
if what in ('vencord', 'vencord-flat'):
    flat = what == 'vencord-flat'
    d['transparent'] = not flat
    d['useQuickCss'] = True
    t = d.setdefault('enabledThemes', [])
    on, off = ('flat.theme.css', 'glass.theme.css') if flat else ('glass.theme.css', 'flat.theme.css')
    if off in t:
        t.remove(off)
    if on not in t:
        t.append(on)
elif what == 'millennium':
    d.setdefault('themes', {})['activeTheme'] = 'transparent-steam'
    p = d.setdefault('plugins', {}).setdefault('enabledPlugins', [])
    if 'steam-linux-transparency' not in p:
        p.append('steam-linux-transparency')
elif what == 'tidal':
    d['theme'] = 'user:glass.css'
    d['windowTransparency'] = True
if json.dumps(d, sort_keys=True) == before and os.path.exists(f):
    print('same'); sys.exit(0)
json.dump(d, open(out, 'w'), indent=2)
print('changed')
PY
)"
    case "$state" in
        same)    return 0 ;;
        broken)  warn "$f is not valid JSON: left as it is"; return 1 ;;
        changed) [ -f "$f" ] && back_up "$f"
                 mkdir -p "$(dirname "$f")"
                 cat "$TMP_FILE" > "$f" ;;
    esac
}

# glass on in Discord (Vencord), Steam (Millennium) and TIDAL: what I switch on by hand
fit_apps() {
    local vi
    # Discord: Vencord settings (window transparency + glass.theme.css), then Vencord itself
    if [ "$RICE" = flat ]; then
        json_glass "$HOME/.config/Vencord/settings/settings.json" vencord-flat \
            && info "Discord: Vencord theme flat.theme.css on, window transparency off"
    else
        json_glass "$HOME/.config/Vencord/settings/settings.json" vencord \
            && info "Discord: Vencord window transparency + theme glass.theme.css on"
    fi
    if [ "$DO_PACKAGES" -eq 1 ] && pacman -Q discord >/dev/null 2>&1; then
        vi="$(mktemp)"
        if curl -fsSL -o "$vi" https://github.com/Vencord/Installer/releases/latest/download/VencordInstallerCli-linux \
            && chmod +x "$vi" && timeout 300 sudo "$vi" -install -branch stable >/dev/null 2>&1; then
            info "Discord: Vencord installed (Discord updated itself and the glass is gone? run install.sh again)"
        else
            warn "Vencord could not be installed by itself; do it by hand (see the end)"
            VENCORD_MANUAL=1
        fi
        rm -f "$vi"
    fi
    # Steam: Millennium theme transparent-steam + plugin Steam Linux Transparency active
    if pgrep -x steam >/dev/null || pgrep -x steamwebhelper >/dev/null; then
        warn "Steam is open: close it and run install.sh again to switch on its glass (Millennium would overwrite it)"
    elif [ -d /usr/lib/millennium ]; then
        json_glass "$HOME/.config/millennium/config.json" millennium \
            && info "Steam: Millennium theme transparent-steam + plugin Steam Linux Transparency active"
    fi
    # TIDAL: theme glass + window transparency
    if [ -d "$HOME/.var/app/com.mastermindzh.tidal-hifi" ] || flatpak info com.mastermindzh.tidal-hifi >/dev/null 2>&1; then
        json_glass "$HOME/.var/app/com.mastermindzh.tidal-hifi/config/tidal-hifi/config.json" tidal \
            && info "TIDAL: theme glass + window transparency on"
    fi
    return 0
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

# picture on the lock screen (hyprlock): yours, not mine
AVATAR_SRC=""
AVATAR_FROM=""
detect_avatar() {
    local f
    [ "$ME" = "$(basename "$OLD_HOME")" ] && return 0     # my own PC: my picture
    for f in "/var/lib/AccountsService/icons/$ME" "$HOME/.face.icon" "$HOME/.face"; do
        if [ -r "$f" ] && [ -s "$f" ]; then
            AVATAR_SRC="$f"
            AVATAR_FROM="your account picture ($f)"
            return 0
        fi
    done
    AVATAR_SRC="$VAULT/fastfetch/archlinux-logo-white.png"
    AVATAR_FROM="the white Arch logo (no account picture found; yours: replace ~/.config/hypr/avatar.png)"
}

# applies everything above to the copy of one file before it is compared and installed
fit_for_pc() {         # fit_for_pc <target> <copy>
    case "$1" in
        "$HOME/.config/hypr/hyprland.lua")  apply_monitors "$2"; apply_keyboard "$2" ;;
        "$HOME"/.config/MangoHud/*.conf)    apply_fps "$2" ;;
        "$HOME/.config/fastfetch/ff.jsonc") apply_name "$2" ;;
        "$HOME/.config/hypr/avatar.png")    [ -z "$AVATAR_SRC" ] || cp "$AVATAR_SRC" "$2" ;;
    esac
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
        wp="$(awww query 2>/dev/null | sed -n 's/.*image: //p' | head -n1 || true)"
    fi
    # awww not running: the picture awww set last (its cache: NUL-separated, the path comes last)
    if [ ! -f "$wp" ]; then
        w="$(ls -t "${XDG_CACHE_HOME:-$HOME/.cache}"/awww/*/* 2>/dev/null | head -n1 || true)"
        [ -n "$w" ] && wp="$(tr '\0' '\n' < "$w" | tail -n1)"
    fi
    # last resort: Waypaper's config (it also keeps old entries, e.g. the one for "All" monitors)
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

say "Arch-Linux-Vault: my own rice ($RICE look)"
info "Vault:   $VAULT"
info "Home:    $HOME"
[ "$DO_PACKAGES" -eq 1 ] && info "1. pacman.conf ([multilib], Color, ParallelDownloads), makepkg on all cores, then install programs (pacman --needed, AUR via yay)"
info "2. old AI rice (Quickshell & co.) still there: moved into the backup (asks first)"
info "3. copy my config files and ~/.zshrc (old versions go to $BACKUP; another Neovim config that is not LazyVim is moved there as a whole)"
info "4. fit to this PC: monitors (number, resolution, Hz, arrangement), MangoHud FPS limit, keyboard layout, your name, your lock screen picture, Waypaper -> matugen, first accent color"
info "5. system (sudo): SDDM theme rice, MangoHud + low latency lines in /etc/environment, low latency Vulkan layer, zsh as login shell, sysctl, earlyoom, zram, GPU at full speed (NVIDIA/AMD)"
info "6. apps and extras: $RICE look in Zen, Discord (Vencord), Steam (Millennium), TIDAL; bluetooth, group gamemode, Nautilus, GTK theme, icons, font ${UI_FONT% *}, font cache"
info "not copied: fstab, boot/kernel settings, hostname, users, keyboard layout + language, network/DNS/VPN/firewall"

if [ "$ASSUME_YES" -eq 0 ]; then
    printf '\nContinue? [y/N] '
    read -r answer < "$TTY"
    case "$answer" in y|Y|yes|j|J|ja) ;; *) echo "Cancelled, nothing changed."; exit 0 ;; esac
fi

# put_file and the fitting steps build every file here first
TMP_FILE="$(mktemp)"
trap 'rm -f "$TMP_FILE" "$TMP_FILE.zen"' EXIT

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

# the look switcher "rice" knows which look is on: save it first, with your changes in it
if [ -x "$HOME/.local/bin/rice" ] && [ -s "$HOME/.local/share/rice-switch/current" ]; then
    "$HOME/.local/bin/rice" save >/dev/null 2>&1 \
        && info "rice: the look that was on ($(cat "$HOME/.local/share/rice-switch/current")) is saved, with your changes" \
        || warn "rice: could not save the look that was on (the backup folder still has every replaced file)"
fi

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

# this PC's monitors, keyboard, name and picture: found now, written while copying (step 4 shows them)
detect_monitors
detect_keyboard
detect_name
detect_avatar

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

# flat look: the files in flat/ on top (only what is different from glass)
if [ "$RICE" = flat ]; then
    while IFS= read -r -d '' f; do
        rel="${f#"$VAULT"/flat/}"
        case "$rel" in
            system/*) ;;                                     # SDDM theme.conf: fit_sddm takes it
            home/*) put_file "$f" "$HOME/${rel#home/}" ;;
            *)      put_file "$f" "$HOME/.config/$rel" ;;
        esac
    done < <(find "$VAULT/flat" -type f -print0)
    info "flat look: the files from flat/ are on top"
else
    # coming back from flat: these only exist in the flat look and would still change it
    for rel in .config/matugen/templates/steam.css .config/matugen/templates/zen-user.js \
               .config/matugen/templates/hyprtoolkit.conf .config/matugen/templates/vencord.css .config/Vencord/themes/flat.theme.css; do
        if [ -e "$HOME/$rel" ]; then
            back_up "$HOME/$rel" && rm -f "$HOME/$rel" && info "flat-only file moved to the backup: ~/$rel"
        fi
    done
fi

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

say "4. Fitted to this PC"
if [ "${#MON_LINES[@]}" -eq 0 ]; then
    warn "no monitor found: hyprland.lua keeps mine (DP-1, 2560x1440 at 170 Hz), other monitors get Hyprland's default"
elif [ "$MON_EXACT" -eq 0 ] && [ "$ME" = "$(basename "$OLD_HOME")" ]; then
    info "monitors: my line in hyprland.lua stays (only the names were readable here)"
elif [ "$MON_SAME" -eq 1 ]; then
    info "monitors $MON_HOW: the lines in hyprland.lua already fit (${#MON_LINES[@]} monitor(s), same resolution and refresh rate)"
else
    info "monitors $MON_HOW (${#MON_LINES[@]} in hyprland.lua, section MONITOR):"
    for line in "${MON_LINES[@]}"; do info "  $line"; done
    if [ -n "$MON_ORDER" ] && [ "${#MON_LINES[@]}" -gt 1 ]; then
        info "  arrangement left to right: $MON_ORDER (wrong? swap the position values in hyprland.lua, section MONITOR)"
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
    info "keyboard: $KB_LAYOUT${KB_VARIANT:+ ($KB_VARIANT)}${KB_OPTIONS:+, options $KB_OPTIONS} from $KB_FROM"
else
    warn "keyboard layout of this PC not found: hyprland.lua keeps mine (de)"
fi
[ "$FF_NAME" != "Viggo" ] && info "name in fastfetch (ff): $FF_NAME"
[ -n "$AVATAR_SRC" ] && info "lock screen picture: $AVATAR_FROM"
fit_waypaper
# the lock screen (and my SDDM theme) show the wallpaper from here; sddm-wallpaper copies it in
if [ ! -d "$LOCK_PICTURE_DIR" ] || [ ! -w "$LOCK_PICTURE_DIR" ]; then
    sudo install -d -o "$ME" -g "$(id -gn)" -m 755 "$LOCK_PICTURE_DIR" \
        && info "folder $LOCK_PICTURE_DIR ready (the lock screen shows the wallpaper from there)"
fi
if [ -w "$LOCK_PICTURE_DIR" ] && [ ! -e "$LOCK_PICTURE_DIR/current" ]; then
    install -m 644 "$VAULT/sddm/rice/background.jpg" "$LOCK_PICTURE_DIR/current" \
        && info "lock screen picture for now: sddm/rice/background.jpg (until you pick a wallpaper in Waypaper)"
fi

first_accent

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
    # Wayland GTK apps read the theme from here; the same values are in
    # gtk-3.0/settings.ini (fallback) and xsettingsd/xsettingsd.conf (X11 apps)
    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' 2>/dev/null \
        && gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null \
        && gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR" 2>/dev/null \
        && gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null \
        && gsettings set org.gnome.desktop.interface icon-theme 'rice' 2>/dev/null \
        && gsettings set org.gnome.desktop.interface font-name "$UI_FONT" 2>/dev/null \
        && gsettings set org.gnome.desktop.interface document-font-name "$UI_FONT" 2>/dev/null \
        && gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 11' 2>/dev/null \
        && info "GTK: theme adw-gtk3-dark, dark mode, cursor $CURSOR 24, icons rice, font $UI_FONT"
    # text snapped to the pixel grid (same as gtk-4.0/settings.ini): without it GTK 4 puts the 2nd and
    # later lines of a text off the grid and the tops of capitals look cut; grayscale = no "Smooth text"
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
    fc-cache -f >/dev/null && info "font cache rebuilt"
fi
# Steam glass: theme transparent-steam + plugin Steam Linux Transparency (STLT) for Millennium,
# my Quick CSS (0.75 black over the theme) was copied from millennium/ above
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


fit_zen
fit_apps
fit_zapzap
fit_steam

# the look switcher "rice": this look is saved as it is now, so "rice glass" / "rice flat" can bring it back
# (only when gsettings works: the saved look also holds the font and cursor settings)
if [ -x "$HOME/.local/bin/rice" ] && command -v gsettings >/dev/null \
    && gsettings get org.gnome.desktop.interface font-name >/dev/null 2>&1; then
    if "$HOME/.local/bin/rice" save-as "$RICE" >/dev/null 2>&1; then
        info "rice: the $RICE look is saved (~/.local/share/rice-switch/$RICE.tar.gz)"
    else
        warn "rice: could not save the $RICE look; later: rice save-as $RICE"
    fi
fi

say "Done"
[ "$BACKED_UP" -gt 0 ] || [ "${#OLD_FOUND[@]}" -gt 0 ] || [ "$OLD_NVIM" -eq 1 ] && info "backup of everything replaced or moved: $BACKUP"
info "Reboot now: SDDM with my theme, zsh, the environment variables, zram and the GPU settings load at boot."
info "Accent color: put pictures into ~/Wallpapers and pick one in Waypaper; matugen then colors the whole rice."
info "Overview of every keybind and feature: riceoverview"
if [ "$RICE" = flat ]; then other=glass; other_cmd="$VAULT/install.sh --no-packages"
else other=flat; other_cmd="$VAULT/install-flat.sh --no-packages"; fi
if [ -f "$HOME/.local/share/rice-switch/$other.tar.gz" ]; then
    info "Switch the look with one command: rice $other / rice $RICE (look first: rice $other --dry)"
else
    info "Both looks with one command: run $other_cmd once, then switch with rice $RICE / rice $other"
fi
info "Neovim: the first start of nvim downloads LazyVim and its plugins (needs internet, takes a moment)."
if [ "$VENCORD_MANUAL" -eq 1 ]; then
    info "Discord by hand: close Discord, then:"
    info "  curl -L -o ~/vencord-installer https://github.com/Vencord/Installer/releases/latest/download/VencordInstallerCli-linux && chmod +x ~/vencord-installer && sudo ~/vencord-installer -install -branch stable"
fi
info "Steam: start it from the start menu (steam-glass sets the window transparency); check: steam-glass --check"
