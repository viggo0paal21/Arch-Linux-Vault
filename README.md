# Arch-Linux-Vault

My own Hyprland rice on Arch Linux, built and understood by me line by line.
**Catppuccin Mocha** with the **Lavender** accent: every program uses the same 26 colours,
Inter for the bar and apps, JetBrainsMono Nerd Font in the terminal, rounded corners (15 px), 3 px borders.

| | |
|---|---|
| **Look** | Catppuccin Mocha, accent Lavender `#b4befe`, everything on Base `#1e1e2e`, edges in Surface0 `#313244` |
| **Desktop** | Hyprland (Lua config), Waybar, rofi, swaync, swayosd |
| **Terminal** | kitty + zsh + starship (pill prompt), fastfetch, btop, cava |
| **Apps** | GTK 3 + GTK 4 / libadwaita in Mocha, Neovim (LazyVim); Discord, Steam, TIDAL, ZapZap and Zen via [`catppuccin-apps.sh`](catppuccin-apps.sh) |
| **Font** | Inter for the bar, rofi, notifications and GTK apps, JetBrainsMono Nerd Font for the terminal and code; [`fontconfig/fonts.conf`](fontconfig/fonts.conf) turns Regular and Medium into SemiBold for both |
| **Gaming** | MangoHud FPS limit, G-Sync/VRR, direct scanout, tearing, low latency Vulkan layer, GameMode |

The looks I had before (glass and flat, coloured from the wallpaper by matugen) are kept
in the branch [`old-glass-flat`](../../tree/old-glass-flat), their scripts in [`old-scripts/`](old-scripts/).
The AI-made setup from before that is in the repo `-archived-Arch-Linux-Vault`.

---

## Install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/viggo0paal21/Arch-Linux-Vault/main/install.sh)
```

Run it as your **normal user**, not with `sudo` (it asks for the password itself). Best from a
terminal inside Hyprland: then it reads your monitors exactly. It downloads this vault to
`~/config-backup` (or updates it there) and installs from there. With the vault already on the PC:
`~/config-backup/install.sh`.

What [`install.sh`](install.sh) does, in this order:

1. **Programs:** `[multilib]`, `Color` and `ParallelDownloads` in `pacman.conf`, makepkg on all CPU
   cores, then every program the configs need (`pacman --needed`, the rest from the AUR with `yay`),
   TIDAL from Flathub.
2. **Old leftovers:** anything of an old rice that would still start or get in the way
   (Quickshell & co., `~/.config/matugen`, Steam/ZapZap start entries of the old glass scripts) is
   moved into the backup folder. It asks first, nothing is deleted.
3. **Files:** every file it replaces is copied to `~/.config-backup-before-install-<date>/` first.
   `/home/viggo` in the configs becomes your home folder.
4. **Fitted to your PC:** your monitors (number, resolution, refresh rate, arrangement) in
   `hypr/hyprland.lua`, the MangoHud FPS limit for your refresh rate, your keyboard layout in
   `hypr/settings.lua`, your name in fastfetch.
5. **System (sudo):** SDDM login theme, MangoHud + low latency lines in `/etc/environment`, the low
   latency Vulkan layer, zsh as login shell, sysctl, earlyoom, zram, GPU always at full speed (NVIDIA or
   AMD). A replaced system file is kept next to it as `<file>.bak-rice`.
6. **Apps:** bluetooth, Nautilus as file manager, GTK theme + dark mode + cursor + font, Vencord for
   Discord. At the end it **asks** if Discord, Steam, TIDAL, ZapZap and Zen should get Catppuccin too.

Options: `--yes` (no questions; the app themes are then left out), `--no-packages` (only copy files).
Never touched: fstab, boot/kernel settings, hostname, users, network/DNS/VPN/firewall.

---

## Colours

The official [Catppuccin Mocha](https://catppuccin.com/palette) palette. Every program has its **own
theme file with all 26 colours in the official order**, and its main file only picks names from it.
The accent is set once per program (`accent = lavender`), so changing it means one line each:

| Program | Theme file | Accent set in |
|---|---|---|
| Hyprland | `hypr/themes/mocha.lua` | `hypr/rice.lua` (`local accent = colors.lavender`) |
| hyprtoolkit (Hyprland's own dialogs) | `hypr/themes/mocha.conf` | `hypr/hyprtoolkit.conf` (`$accent = $lavender`) |
| Waybar | `waybar/themes/mocha.css` | `waybar/style.css` |
| rofi | `rofi/mocha.rasi` | `rofi/config.rasi` (`accent: @lavender`) |
| GTK 3 (also Waybar's menus and the file dialogs) | `gtk-3.0/mocha.css` | `gtk-3.0/gtk.css` (`@define-color accent @lavender`) |
| GTK 4 / libadwaita | `gtk-4.0/mocha.css` | `gtk-4.0/gtk.css` |
| kitty | `kitty/current-theme.conf` (official Catppuccin kitty theme) | |
| starship | palette inside `starship.toml` | `accent` (+ `accent_dark` for the path half of the pill) |
| btop | `btop/themes/catppuccin_mocha.theme` (official) | `btop/btop.conf` |
| cava | `cava/config` (`[color]`) | `foreground = '#b4befe'` (the bars in Lavender) |

**Hyprland borders:** the active window gets the accent, inactive ones Surface0. A window alone on
its workspace (or maximized) always has the Surface0 border, also while it has the focus
(`hypr/rice.lua`). `hypr/animations.lua` has the fix for the short flash of the old window's border
when a second window opens next to it (the border fade is paused for 200 ms in exactly that moment).
The border fade has its own soft curve (`smartBorderFade`, from the glass rice).

---

## Files

Every folder here is a folder in `~/.config` (e.g. `waybar/` → `~/.config/waybar/`), except `home/`
(→ `~`), `system/` (→ `/`) and `old-scripts/`.

| Folder / file | What it is |
|---|---|
| `hypr/hyprland.lua` | only loads my files, plus the monitor line (`install.sh` fits it to your PC) |
| `hypr/settings.lua` | keyboard layout, dwindle layout |
| `hypr/fixes.lua` | keeps apps working: cursor Simp1e-Catppuccin-Mocha (Hyprland and XWayland apps), GTK file dialogs through the portal, no self-maximizing, XWayland drag fix |
| `hypr/performance.lua` | MangoHud, tearing, direct scanout, VRR, flat mouse, video rules, GameMode for game windows |
| `hypr/autostart.lua` | polkit agent, swaync, swayosd, clipboard history, Waybar, wallpaper (`awww-daemon`, then `waypaper --restore` sets the last wallpaper picked in waypaper) |
| `hypr/keybinds.lua` | all shortcuts (see below) |
| `hypr/rice.lua` | gaps, 3 px borders, 15 px rounding, border colours, no shadows |
| `hypr/animations.lua` | animation speed (`tempo`, every speed is `n / tempo`), the border flash fix; the springy animations of the old glass rice are in there too, commented out with `--[[ ]]` |
| `hypr/scripts/` | `focus.lua` (move focus without the cursor flashing up), `float.lua` (Super + V) |
| `hypr/themes/` | Catppuccin Mocha for Hyprland (`mocha.lua`) and hyprtoolkit (`mocha.conf`) |
| `hypr/hyprtoolkit.conf` | Hyprland's own dialogs (screen share picker etc.) in Mocha, font Inter |
| `waybar/` | the bar as three separate pills (left, center, right) with 3 px Surface0 borders: logo (opens rofi), workspace dots, window title, clock with weekday and date (`Sat 19.12.  23:43`), tray, RAM, CPU, volume, network, bluetooth. Inter with JetBrainsMono as fallback for the icons, `tnum` so numbers don't change width |
| `rofi/` | app launcher with a picture on the left (`~/Pictures/rofi/`), font Inter |
| `kitty/` | terminal: JetBrainsMono, cursor trail, zsh as shell |
| `gtk-3.0/`, `gtk-4.0/` | Mocha for GTK apps, Inter in GTK 3 (`gtk.css`, and `gtk-font-name` in `settings.ini` for XWayland apps); `settings.ini` with sharp, grayscale text |
| `swaync/` | notifications in Mocha, font Inter, 3 px edges |
| `fontconfig/fonts.conf` | Inter for sans-serif/serif (JetBrainsMono Nerd Font Propo behind it for icons), JetBrainsMono for monospace, and every Regular/Medium of both becomes SemiBold |
| `starship.toml` | two-line prompt with frame lines and a pill (Arch logo in the accent, path in the darker accent) |
| `fastfetch/` | `ff.jsonc`: the small fastfetch (`ff`), `config.jsonc`: the big one (Arch logo, tree with icons for OS, WM and hardware) |
| `btop/`, `cava/` | in Catppuccin Mocha (cava bars in Lavender) |
| `nvim/` | Neovim with LazyVim (always in insert mode in files, Ctrl+S saves, Ctrl+Q quits) |
| `MangoHud/` | FPS limit 162 (170 Hz), vsync, per game settings |
| `dxvk.conf` | DX9/10/11 games: 1 frame latency |
| `mimeapps.list` | default apps |
| `xdg-desktop-portal/`, `environment.d/`, `systemd/`, `vibrantLinux/` | small system helpers |
| `home/.zshrc` | zsh: history, completion, eza, starship, `ff` |
| `home/.local/bin/` | `check-direct-scanout` (Super + Home), `lll-check` (is the low latency layer active in a game?) |
| `home/.local/share/applications/zen.desktop` | Zen through XWayland |
| `system/` | SDDM login theme `rice`, sysctl, earlyoom, zram, GPU full speed services |
| [`catppuccin-apps.sh`](catppuccin-apps.sh) | Catppuccin for Discord, Steam, TIDAL, ZapZap and Zen (see below) |
| `old-scripts/` | scripts of the old looks (see below) |

---

## Keybinds

| Keys | Does |
|---|---|
| Super + Q | kitty |
| Super + R | rofi |
| Super + E | Nautilus |
| Super + L | lock (hyprlock) |
| Super + Shift + V | clipboard history |
| Super + Shift + S / Print | screenshot of an area / the whole screen → `~/Pictures/Screenshots` + clipboard |
| Super + Home | is direct scanout active? |
| Super + C / Super + Shift + C | close / kill window |
| Super + F / Super + Shift + F | fullscreen / maximize |
| Super + V | floating on/off |
| Super + J | toggle split |
| Super + S | special workspace |
| Super + arrows / + Shift / Ctrl + ←→ | move focus / move window / swap window |
| Super + 1…0 / + Shift | go to workspace / move window there |
| Super + mouse left / right | drag / resize window |
| Super + M | leave Hyprland |

---

## Catppuccin for the apps

[`catppuccin-apps.sh`](catppuccin-apps.sh) gives Discord, Steam, TIDAL, ZapZap and Zen the same
Catppuccin Mocha Lavender look. It only touches the apps' own theme settings, never the desktop
configs, and copies every file it changes to `<file>.bak-catppuccin` first.

```bash
bash catppuccin-apps.sh                # all apps (they must be closed)
bash catppuccin-apps.sh steam tidal    # only these apps
bash catppuccin-apps.sh undo [apps]    # everything back
```

| App | What it gets |
|---|---|
| Discord (Vencord) | the official Catppuccin Mocha Lavender theme + Inter (code blocks in JetBrainsMono) |
| Steam (Millennium) | own Millennium theme "Catppuccin Mocha Lavender": the normal Steam layout, made from Steam's own stylesheets with the colours swapped, rounder corners, Inter. **Run `bash catppuccin-apps.sh steam` again after a Steam update** (Steam renames its classes) |
| TIDAL (tidal-hifi) | its Catppuccin theme in Lavender, everything on Base like the Waybar, "For you" tiles and player bar in Crust, now playing always on Base, rounded corners, Inter |
| ZapZap (WhatsApp) | the official Catppuccin userstyle for WhatsApp Web, Inter |
| Zen | the official Catppuccin Zen theme, Base behind sites that "Zen Internet" makes transparent |

The font for Discord, Steam, TIDAL and ZapZap is set once at the top of `catppuccin-apps.sh` (`UI_FONT="Inter"`, `MONO_FONT` for code in Discord); change it there and run the script again for those apps. Zen follows the system font by itself.

---

## Gaming and latency

- **MangoHud** in every game (`MANGOHUD=1`), FPS limit 162 for 170 Hz (keeps G-Sync active), overlay
  hidden (Shift + F12 shows it). `install.sh` changes the limit for your refresh rate.
- **Hyprland:** tearing allowed, direct scanout, VRR in fullscreen, flat mouse (`hypr/performance.lua`).
- **Low latency Vulkan layer** `low_latency_layer-noapi` in every Vulkan game, built from source by
  `install.sh`. Check it in a running game: `lll-check`.
- **/etc/environment:** MangoHud for OpenGL too, DX12 with 1 queued frame, DXVK with `dxvk.conf`;
  with NVIDIA also OpenGL vsync, 1 queued frame and Reflex for Proton.
- **GameMode** starts by itself for game windows (`steam_app_*`, `cs2`), no launch options needed.
- **System:** split lock mitigation and NMI watchdog off, earlyoom, zram, GPU always at full clocks.

---

## Old scripts

[`old-scripts/`](old-scripts/) keeps every script of the looks before. They belong to the old glass/flat
setup with matugen and are **not used by this rice**; the complete working state is in the branch
`old-glass-flat`.

| Script | Was for |
|---|---|
| `install-glass.sh`, `install-flat.sh` | installer of the glass / flat look |
| `rice` | switcher between glass and flat |
| `riceoverview` | window with every keybind, colour and file of the old rice |
| `dfetch` | fastfetch alone in a window, redrawn when matugen changed the accent |
| `steam-glass`, `zapzap-glass` | see-through Steam main window / ZapZap |
| `sddm-wallpaper` | copied the wallpaper to the login screen |
| `fastfetch-logo-color.sh`, `matugen-fastfetch-logo.sh` | painted the fastfetch logo in the matugen accent |
| `legacy-ai-help-version.sh` | installer of the old AI rice |
| `skripte/` | one-command settings for the glass/flat window backgrounds |
