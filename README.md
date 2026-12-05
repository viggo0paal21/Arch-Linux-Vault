# Arch-Linux-Vault

My Arch Linux configs. Two versions live in this repo:

| | What | Installed by |
|---|---|---|
| **my own rice** (default) | built and understood by me, line by line (state 06.12.2026) | [`install.sh`](install.sh) |
| **old AI rice** | the AI-made setup I had before, kept complete in [`legacy-ai/`](legacy-ai/) | [`legacy-ai-help-version.sh`](legacy-ai-help-version.sh) |

## Install my own rice

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/viggo0paal21/Arch-Linux-Vault/main/install.sh)
```

The script downloads this vault to `~/config-backup` (or updates it there) and installs from there.
Already have the vault on the PC: `~/config-backup/install.sh`. Run it as your normal user, not with `sudo`.

What it does:

1. **Programs:** `pacman -Syu`, then everything my configs need with `pacman -S --needed`; anything pacman doesn't know comes from the AUR with yay (yay gets installed if missing). `lib32-mangohud` and `steam` need the [multilib] repo. TIDAL (`com.mastermindzh.tidal-hifi`) comes from Flathub.
2. **Backup:** every file that is about to be replaced and differs is copied to `~/.config-backup-before-install-<date>` first.
3. **Files:** every folder → `~/.config/<folder>`, `starship.toml` and `mimeapps.list` → `~/.config/`, `home/` → `~`. My configs have my home folder written in them (`/home/viggo/...` in `hypr/hyprlock.conf`, `fastfetch/config.jsonc`, `gtk-3.0/bookmarks`, and base64-coded inside `fastfetch/archlinux-logo-white.raw`). While copying, the script changes that to your home folder, so it works with any user name; running it again changes nothing.
4. **Extras:** bluetooth at boot, your user into the group `gamemode` (so GameMode may change CPU settings), Nautilus as file manager, gsettings: GTK theme `adw-gtk3-dark`, dark mode, cursor `breeze_cursors` 24, icon theme `rice`, font `Inter` 11 (monospace `JetBrainsMono Nerd Font` 11), blueman tray icon off (Waybar has its own bluetooth module), font cache; if Millennium is installed: Steam theme [transparent-steam](https://github.com/undyingwraith/transparent-steam) and plugin [Steam Linux Transparency](https://github.com/NJMRgit/STLT) downloaded.

**Not touched:** `~/.zshrc`, SDDM, anything in `/etc` (only exception: the `gamemode` group entry).

Options: `--yes` (no question at the start), `--no-packages` (only copy the files). Then log out and back in.

## What's in my own rice

| Folder / file | → on the PC | What |
|---|---|---|
| `hypr/` | `~/.config/hypr/` | Hyprland (Lua): `hyprland.lua` (dwindle: `preserve_split`, new windows always right/bottom; 2 px border, active grey `#b0b0b0`, inactive dark grey `#444444`; only 1 tiled window (or a maximized one): the border stays, but dark grey `#444444`; 15 px corners; gaps 10 between windows, 20 to the screen edges (5 at the top under the bar), floating windows snap with 15 px; Super + L lock, Super + F fullscreen, Super + Shift + F maximize, Super + Shift + S / Print screenshot to `~/Pictures/Screenshots` + clipboard, Super + Shift + V clipboard history (cliphist + rofi), volume keys through swayosd; `quirks.skip_non_kms_dmabuf_formats = true`, see notes), `system.lua`, `performance.lua` (MangoHud, latency, Super + Home scanout check; GameMode is switched on automatically when a game window opens: class `steam_app_<id>`, `cs2` or content type `game`), `hyprtoolkit.conf` (screen share picker), `hyprlock.conf` (lock screen in the layout of my old SDDM theme "rice": the current desktop wallpaper, blurred (`/var/lib/sddm-wallpaper/current`, the same copy the login screen uses, see notes), clock, date, `avatar.png`, name, password field with 2 px outline, 15 px corners and only 0.2 black fill; outline and avatar ring dark grey `#444444` like inactive windows (the blurred wallpaper shows through like frosted glass); font Inter, the clock in Inter Light), avatars |
| `sddm/rice/background.jpg` | `~/.config/sddm/rice/` | old background picture of hyprlock; not used anymore, hyprlock now shows the current wallpaper |
| `waybar/` | `~/.config/waybar/` | bar: `config.jsonc`, `style.css` (font Inter with `JetBrainsMono Nerd Font Propo` behind it for the icons: letters come from Inter, icons like the Arch logo from the Propo variant, which gives them their full width so they are not cut off; transparent bar, every module in its own 0.6 black box with 15 px corners, 5 px from the top; logo click = rofi, grey inactive workspaces without the GTK theme's hover box, bluetooth with connection count → adw-bluetooth, Wi-Fi click → nm-wifi-gui, volume slider slides out on hover (`group/volume` drawer), bell on the right opens the swaync notification center) |
| `rofi/` | `~/.config/rofi/` | launcher: `config.rasi` (only app names, font Inter 12 with JetBrainsMono Nerd Font Propo as fallback) + my theme `Modern-Theme.rasi` (matches bold, no underline, 2 px dark grey `#444444` border and separator (like inactive windows), 15 px corners, background 60 % black; `config-beispiel.rasi` = the dumped default as reference) |
| `swaync/` | `~/.config/swaync/` | `config.json`: notification center top right under Waybar (10 px from top and right like the bar), only as tall as its content (`fit-to-screen: false`, `control-center-height: -1`), 500 px wide. `style.css`: copy of the swaync default theme with black 0.6 instead of grey (`--noti-bg`, `--cc-bg`), hover 5 % white, 2 px dark grey `#444444` border (`--border`, `--noti-border-color`, like inactive windows), corners 15 px (`--border-radius`, also on the selected row); font comes from the GTK font (gsettings). Reload: `swaync-client -R` (config) / `-rs` (style), if nothing changes restart it: `pkill swaync; setsid -f swaync` |
| `swayosd/` | `~/.config/swayosd/` | volume pop-up: `config.toml` (max 100 %, percentage shown, 1 s), `style.css` (black 0.6, no border, 15 px corners, font Inter (+ JetBrainsMono Nerd Font Propo fallback), bar like the Waybar volume slider, icon drawn at 60 %). Restart: `pkill swayosd-server; setsid -f swayosd-server` |
| `kitty/` | `~/.config/kitty/` | terminal: 0.6 opacity, font JetBrainsMono Nerd Font (the normal terminal variant), 15 pt padding inside the window (about 20 px, like the gaps), beam cursor with trail (`cursor_trail 1`), `sync_to_monitor no`, closes windows without asking (`confirm_os_window_close 0`) |
| `fastfetch/` | `~/.config/fastfetch/` | `config.jsonc` (big: boxes Hardware / Software / Uptime with Nerd Font icons and tree lines, frames light grey `38;5;250`, logo = the white Arch logo `archlinux-logo-white.png` (360 × 360 px) as a real picture in kitty, 40 × 18 cells, 4 lines down so it sits in the middle; the old text logo `logo-gross.txt` is still in the file, commented out; paths are written as `/home/viggo/...`, `install.sh` changes them to your home folder), `ff.jsonc` (small), `archlinux-logo-white.raw` (what fastfetch prints for the logo: a kitty graphics command that loads the PNG from `/home/viggo/.config/fastfetch/` (base64-coded, `install.sh` codes your home folder in instead) plus kitty Unicode placeholders, so the picture moves with the text when the window is resized; built for 40 × 18 cells and left padding 1, make it again for other sizes), logo pictures (`archlinux-logo-white.png`, `tod.png` = rune, `schwarzertod.png`, `edelweiss.png` / `edelweiss-klein.png` = cleaned + 25 lines high), text logos (`anime.txt` = original, `logo-16.txt` / `logo-gross.txt` = scaled to 16 / 19 lines) |
| `starship.toml` | `~/.config/` | prompt over two lines: a thin frame `╭─` / `╰─` in grey `#b0b0b0` (like the window borders), then Arch logo, home icon and path in white, no pill; you type on the second line. Both colors sit in one `[palettes.rice]` block at the top |
| `gtk-3.0/` | `~/.config/gtk-3.0/` | `gtk.css` (glass look for GTK 3, dialogs and Waybar, transparent sidebars, no CSD shadow, menus + tooltips 15px round with 2px dark grey `#444444` border (like inactive windows); title bars paint their own 0.6 because GTK 3 doesn't draw the window background behind them; the block for split title bars is commented out), `settings.ini` (theme `adw-gtk3-dark`, font Inter 11; X11 apps like Zen read the font from here), `bookmarks` |
| `gtk-4.0/` | `~/.config/gtk-4.0/` | `gtk.css` (libadwaita variables: glass, white accent; views and toolbarviews inside a window transparent so only one 0.6 layer; menus + tooltips 15px round with 2px dark grey `#444444` border (like inactive windows)), `settings.ini` |
| `zed/` | `~/.config/zed/` | code editor Zed (command `zeditor`): `settings.json` (theme "Rice", font Inter for the interface, JetBrainsMono Nerd Font for code), `themes/rice.json` (my glass theme "Rice": window 60 % black with `background.appearance: transparent` so Hyprland blurs behind it; title bar and status bar paint their own 0.6 because Zed leaves them see-through otherwise; panels, tabs and editor transparent so there is only one layer; menus/pop-ups `#0a0a0a` almost solid; borders dark grey `#444444` like inactive windows; code colors only white and greys, keywords bold; only diff lines get a faint green / red) |
| `xsettingsd/` | `~/.config/xsettingsd/` | GTK theme + icon theme for X11 apps (Zen, file dialog) |
| `xdg-desktop-portal/` | `~/.config/xdg-desktop-portal/` | `hyprland-portals.conf`: file dialogs come from the GTK portal (own program, so `gtk-3.0/gtk.css` glass works); without it Zen draws its own opaque dialog |
| `MangoHud/` | `~/.config/MangoHud/` | `MangoHud.conf`: FPS limit 162 (`late`), overlay hidden (`no_display`, Shift+F12) with 0.8 background and 15 px corners, vsync settings; per game: `cs2.conf`, `lichii.conf`, `UnleashedRecomp.conf` |
| `Vencord/themes/` | `~/.config/Vencord/themes/` | Discord glass themes: `glass.theme.css` (panels 60 % black with 10 px gaps, 2 px dark grey `#444444` borders like inactive windows) and `glass-flat.theme.css` (one 60 % surface, button borders `#444444`); both use Inter for the interface (code blocks stay JetBrains Mono). Enable only one. Window transparency + active theme are set once in Discord (Vencord settings are not in the vault) |
| `millennium/` | `~/.config/millennium/` | Steam glass: `quick.css` (Millennium Quick CSS, puts 0.6 black over the theme transparent-steam). Needs the plugin Steam Linux Transparency, otherwise Steam's window has no alpha and stays black. Theme + plugin are switched on once in Steam > Millennium (Millennium's `config.json` is not in the vault); if the main window stays black, open Big Picture once and leave it |
| `home/.var/app/com.mastermindzh.tidal-hifi/config/tidal-hifi/themes/glass.css` | same path in `~` | TIDAL glass theme: `body` 0.6 black, TIDAL's black layers (sidebar, main, header, section headers, Now Playing) transparent; in Now Playing the page underneath and the blurred cover are hidden, so the wallpaper shows. Select it in TIDAL: Ctrl+= > Theming > Current theme: glass, plus General > System > Window transparency (tidal-hifi's `config.json` is not in the vault, it has account data) |
| `systemd/` | `~/.config/systemd/` | arch-update timer: weekly |
| `vibrantLinux/` | `~/.config/vibrantLinux/` | per-app saturation |
| `mimeapps.list` | `~/.config/` | Zen as default browser, imv for JPEG/PNG/SVG |
| `home/.local/bin/check-direct-scanout` | `~/.local/bin/` | Super + Home (bind in `performance.lua`) |
| `home/.local/bin/sddm-wallpaper` | `~/.local/bin/` | copies the wallpaper Waypaper just set to `/var/lib/sddm-wallpaper/current`, so the SDDM login screen always shows the same picture as the desktop (called by Waypaper, see notes) |
| `home/.local/share/applications/zen.desktop` | `~/.local/share/applications/` | starts Zen through XWayland |
| `home/.local/share/icons/default/index.theme` | `~/.local/share/icons/default/` | cursor theme "default" = `breeze_cursors`, for X11 apps that don't read `XCURSOR_THEME` (e.g. Steam) |
| `home/.local/share/flatpak/overrides/global` | `~/.local/share/flatpak/overrides/` | Flatpak settings for all apps: GTK4 apps may read `~/.config/gtk-4.0` (so Flatpaks like Gear Lever or Euphonica get the same glass as Nautilus) and are told to be dark (`ADW_DEBUG_COLOR_SCHEME=prefer-dark`), MangoHud config readable + `MANGOHUD=1`, `GTK_THEME` / `ICON_THEME` unset |
| `home/.local/share/icons/rice/` | `~/.local/share/icons/rice/` | icon theme: Adwaita, only the folders white and filled (`Inherits=Adwaita,hicolor`, app icons stay default) |

Notes:

- MangoHud uses a `MangoHud.conf` **in a game's install folder** before `~/.config/MangoHud/MangoHud.conf`. Old GOverlay files there (e.g. `steamapps/common/Half-Life 2/MangoHud.conf` with `fps_limit=165`) override the 162 cap. Find them: `find ~/.local/share/Steam/steamapps/common -maxdepth 3 -name MangoHud.conf`
- `hent.txt` (old fastfetch logo) is deliberately **not** in this public repo.
- Direct scanout for native Wayland + Vulkan on NVIDIA (Proton with `PROTON_ENABLE_WAYLAND=1`, SuperTuxKart with Vulkan, Sober): without the quirk Hyprland also offers compressed buffer formats, the NVIDIA driver picks one (modifier `0x300000000e08014`) and the monitor plane can't read it. Hyprland's scanout hint in fullscreen only helps apps that rebuild their swapchain (vkcube does, games don't), so direct scanout silently fails (`directScanoutBlockedBy` stays empty). `skip_non_kms_dmabuf_formats` offers only formats the monitor can read from the start (`0x300000000606014`), so direct scanout works. Cost: apps no longer get compressed formats (a bit more memory bandwidth).
- GameMode toggles per process: `gamemoded --request=<pid>` switches it on and, called again, off. `performance.lua` remembers the PIDs it already registered so a second game window doesn't switch it off. Check with `gamemoded -s`. GameMode only changes CPU settings (governor `performance`, P-cores, split lock) for users in the group `gamemode` (`sudo usermod -aG gamemode $(whoami)`, then log in again; `install.sh` does this). Without it pkexec refuses ("This incident has been reported") and the governor stays `powersave`. Harmless journal lines: `intel-rapl … energy_uj` (iGPU check, root only), `org.freedesktop.ScreenSaver` (nothing offers it without hypridle), `Skipping ioprio`.
- Login screen and lock screen = desktop wallpaper (one-time manual steps, `install.sh` does not touch SDDM or `/var`): `sudo install -d -o $USER -g $USER -m 755 /var/lib/sddm-wallpaper` (SDDM runs as its own user and can't read `~`, so the picture is copied there), in `~/.config/waypaper/config.ini` `post_command = ~/.local/bin/sddm-wallpaper $wallpaper` (Waypaper replaces `$wallpaper` with the quoted path after every change), and in the installed SDDM theme `/usr/share/sddm/themes/rice`: `theme.conf` `background=/var/lib/sddm-wallpaper/current`, `Main.qml` glass `#33000000` (0.2, used by the password field, the session pill and the Restart / Shut down pills) and `radius: 15` like the rest of the rice. `hypr/hyprlock.conf` reads the same file (`path = /var/lib/sddm-wallpaper/current`); without these steps the lock screen has no picture. The copy in `legacy-ai/sddm/rice/` is the old untouched version. Preview without logging out: `sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/rice`
- `hyprland.lua` starts `~/.local/bin/wallpaper-restore` at login. That script belongs to the old rice (`legacy-ai/home/.local/bin/`), my version doesn't install it.

## Old AI rice (legacy)

Everything the vault contained until 26.11.2026 is in [`legacy-ai/`](legacy-ai/), unchanged: the full AI-made rice, the guides (maintenance, performance, low latency gaming, Quickshell), the setup scripts and `reset-to-default.sh`. Its old README is [`legacy-ai/README.md`](legacy-ai/README.md).

Install it (same backups as above):

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/viggo0paal21/Arch-Linux-Vault/main/legacy-ai-help-version.sh)
```

or `~/config-backup/legacy-ai-help-version.sh`. Unlike my own version it also installs the SDDM theme and `/etc/sudoers.d/pwfeedback`, and sets the old gsettings (Back-In-Black, icons rice).
