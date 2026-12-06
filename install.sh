#!/usr/bin/env bash
# ==========================================================================
#  install.sh - puts MY OWN rice from this vault onto an Arch Linux PC
#
#  My own setup, built and understood by me (state 06.12.2026):
#  Hyprland (Lua) + Waybar + rofi + kitty + fastfetch + starship + Zed,
#  GTK 3 with adw-gtk3-dark + my gtk.css, GTK 4 / libadwaita with my gtk.css.
#  The old AI-made rice is in legacy-ai/, installed by legacy-ai-help-version.sh.
#
#  1. installs the programs my configs need (pacman --needed, AUR via yay)
#  2. backs up every file it is about to replace
#  3. copies my config files to their place on the PC; paths with my home
#     folder (/home/viggo/...) in them are changed to your home folder
#  4. small extras (bluetooth at boot, Nautilus as file manager, GTK theme)
#
#  Not touched: ~/.zshrc, SDDM, anything in /etc.
#
#  Usage (as your normal user, NOT with sudo), just this one line:
#      bash <(curl -fsSL https://raw.githubusercontent.com/viggo0paal21/Arch-Linux-Vault/main/install.sh)
#  The script downloads the vault to ~/config-backup by itself (or updates it
#  if it is already there) and then installs from there.
#
#  Or from an existing copy of the vault:
#      ~/config-backup/install.sh
#
#  Options:  --yes          no question at the start
#            --no-packages  only copy the files, install nothing
# ==========================================================================

set -euo pipefail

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
    # terminal
    fastfetch starship
    # fonts: Inter for the interface (Waybar, rofi, GTK, Qt, hyprlock, Discord); JetBrainsMono
    # Nerd Font Propo behind it for the icons, the normal JetBrainsMono Nerd Font in kitty; Noto as fallback
    fontconfig noto-fonts inter-font ttf-jetbrains-mono-nerd
    # GTK and Qt look
    gtk3 gtk4
    adw-gtk-theme                      # GTK 3 theme adw-gtk3-dark (looks like libadwaita)
    adwaita-icon-theme                 # my icon theme "rice" takes everything except the folders from it
    breeze                             # mouse cursor breeze_cursors (hypr/system.lua)
    xsettingsd                         # theme for X11 apps (Zen runs on XWayland)
    qt6ct qt6-wayland                  # QT_QPA_PLATFORMTHEME=qt6ct (hypr/system.lua)
    # apps
    nautilus
    zed                                # code editor (command: zeditor), my glass theme "Rice" in zed/themes
    matugen                            # accent color from the wallpaper (config + templates in matugen/)
    imagemagick                        # magick: paints the fastfetch logo in the accent color (fastfetch/logo-color.sh)
    imv                                # image viewer (default for JPEG/PNG in mimeapps.list)
    mpv                                # video player (default for MP4 in mimeapps.list)
    micro                              # terminal editor (default for empty files in mimeapps.list)
    discord vencord-installer-bin      # Discord + Vencord for the glass themes in Vencord/themes
    zen-browser-bin                    # starts through XWayland, see home/.local/share/applications/zen.desktop
    arch-update                        # update icon in the tray (hypr/system.lua)
    vibrantlinux                       # per-app color saturation
    # gaming (MANGOHUD=1 in hypr/performance.lua, settings in MangoHud/)
    mangohud lib32-mangohud
    gamemode lib32-gamemode            # started automatically for game windows by performance.lua (no launch options)
    steam                              # needs the [multilib] repo
    millennium                         # Steam themes/plugins (AUR), my Quick CSS in millennium/
    flatpak                            # TIDAL (tidal-hifi) comes from Flathub, my theme in home/.var/
)

# Vault folders that are NOT ~/.config folders
SKIP_DIRS=(home legacy-ai)

# My home folder. Some configs have it written in them (hyprlock avatar,
# fastfetch logo, GTK bookmarks). While copying it is changed to the home
# folder of whoever runs this script, so the paths still point to the files.
OLD_HOME="/home/viggo"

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
        -h|--help)     sed -n '2,28p' "$SCRIPT" | sed 's/^# \{0,1\}//'; exit 0 ;;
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

# writes a copy of a vault file with $OLD_HOME changed to your home folder
home_fixed() {         # home_fixed <source> <copy>
    local src="$1" out="$2" esc=$'\e' b64 path new
    cp "$src" "$out"
    [ "$HOME" = "$OLD_HOME" ] && return 0
    # text files: /home/viggo/... -> /home/<you>/... (-I skips pictures)
    if grep -qIF "$OLD_HOME/" "$out"; then
        sed -i "s|$OLD_HOME/|$HOME/|g" "$out"
    fi
    # kitty picture commands that load a file (t=f), like the fastfetch logo .raw:
    # there the path is base64 after the ';', so decode it, change it, encode again
    while IFS= read -r b64; do
        path="$(printf '%s' "$b64" | base64 -d 2>/dev/null)" || continue
        [[ "$path" == "$OLD_HOME"/* ]] || continue
        new="$(printf '%s' "$HOME/${path#"$OLD_HOME"/}" | base64 -w0)"
        sed -i "s|;$b64$esc|;$new$esc|g" "$out"
    done < <(grep -aoE "${esc}_G[^;]*t=f[^;]*;[A-Za-z0-9+/=]+" "$out" | sed 's/.*;//' | sort -u)
}

# copies one file to its target; backs up the old one first if it differs
COPIED=0
BACKED_UP=0
put_file() {           # put_file <source> <target>
    local src="$1" dst="$2"
    home_fixed "$src" "$TMP_FILE"
    if [ -e "$dst" ] && ! cmp -s "$TMP_FILE" "$dst"; then
        mkdir -p "$BACKUP/$(dirname "${dst#"$HOME"/}")"
        cp -a "$dst" "$BACKUP/${dst#"$HOME"/}"
        BACKED_UP=$((BACKED_UP + 1))
    fi
    # scripts get 755 (executable), everything else 644 (normal file you can edit)
    local mode=644
    [ -x "$src" ] && mode=755
    install -D -m "$mode" "$TMP_FILE" "$dst"
    COPIED=$((COPIED + 1))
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
info "2. back up files that get replaced to: $BACKUP"
info "3. copy my config files from the vault (existing ones are replaced)"
info "4. extras: bluetooth at boot, your user into the group gamemode, Nautilus as file manager, GTK theme adw-gtk3-dark, icons rice, font Inter, blueman tray icon off, font cache, Steam theme + plugin for Millennium"
info "not touched: ~/.zshrc, SDDM, /etc (only exception: the gamemode group entry)"

if [ "$ASSUME_YES" -eq 0 ]; then
    printf '\nContinue? [y/N] '
    read -r answer < "$TTY"
    case "$answer" in y|Y|yes|j|J|ja) ;; *) echo "Cancelled, nothing changed."; exit 0 ;; esac
fi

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

# ---- 2. + 3. files -------------------------------------------------------

say "2./3. Copying files"
[ "$HOME" != "$OLD_HOME" ] && info "your home folder is $HOME: paths with $OLD_HOME/ in my configs are changed to it"

# put_file builds every file here first (with the home folder changed), then copies it
TMP_FILE="$(mktemp)"
trap 'rm -f "$TMP_FILE"' EXIT

# config folders -> ~/.config/<folder>
shopt -s dotglob nullglob
for dir in "$VAULT"/*/; do
    dir="${dir%/}"
    name="$(basename "$dir")"
    [ "$name" = ".git" ] && continue
    in_list "$name" "${SKIP_DIRS[@]}" && continue
    while IFS= read -r -d '' f; do
        put_file "$f" "$HOME/.config/${f#"$VAULT"/}"
    done < <(find "$dir" -type f -print0)
done

# single files -> ~/.config (starship prompt, Zen as default browser)
put_file "$VAULT/starship.toml" "$HOME/.config/starship.toml"
put_file "$VAULT/mimeapps.list" "$HOME/.config/mimeapps.list"

# home/ -> ~ (script in ~/.local/bin, Zen starter in ~/.local/share/applications, Flatpak overrides,
#            icon theme rice in ~/.local/share/icons)
while IFS= read -r -d '' f; do
    put_file "$f" "$HOME/${f#"$VAULT"/home/}"
done < <(find "$VAULT/home" -type f -print0)

info "$COPIED files copied, $BACKED_UP old versions backed up"
[ "$BACKED_UP" -gt 0 ] && info "backup: $BACKUP"

# ---- 4. extras -----------------------------------------------------------

say "4. Extras"

if command -v systemctl >/dev/null && systemctl list-unit-files bluetooth.service >/dev/null 2>&1; then
    sudo systemctl enable --now bluetooth.service && info "bluetooth starts at boot"
fi
# GameMode may only change CPU settings (governor, P-cores, split lock) for members of
# the group gamemode, otherwise pkexec refuses ("This incident has been reported")
if getent group gamemode >/dev/null && ! id -nG "$USER" | tr ' ' '\n' | grep -qx gamemode; then
    sudo usermod -aG gamemode "$USER" && info "added $USER to the group gamemode (active after logging in again)"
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
mkdir -p "$HOME/Pictures/Screenshots" && info "screenshot folder ~/Pictures/Screenshots ready"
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

say "Done"
info "Log out and back in (or reboot) so Hyprland, Waybar and the environment variables load."
info "Discord glass: run the Vencord installer once (app menu: Vencord Installer), then in Discord:"
info "  Settings > Vencord > enable 'Enable window transparency', Themes > enable glass.theme.css"
info "Steam glass: Steam > Millennium > Themes: use 'Transparent', Plugins: enable 'Steam Linux Transparency'."
info "  Main window still black: open Big Picture once and leave it again."
info "TIDAL glass: Ctrl+= > General > System: enable 'Window transparency', Theming > Current theme: glass,"
info "  then restart TIDAL."
