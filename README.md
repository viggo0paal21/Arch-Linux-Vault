# Arch-Linux-Vault

Everything on my Arch PC that is **not** about looks: keybinds, autostart, monitor, MangoHud, low
latency, `/etc`. It stays the same, no matter which rice I use.

The looks are in [hyprland-rices](https://github.com/viggo0paal21/hyprland-rices), one folder per rice.

## Install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/viggo0paal21/Arch-Linux-Vault/main/install.sh)
```

As your **normal user**, not with `sudo`. Best inside Hyprland, then it reads your monitors exactly.
It downloads this repo to `~/config-backup` and then:

1. **Programs** from [`packages.txt`](packages.txt), with pacman and yay
2. **Files**, fitted to your PC: monitors and keyboard layout in `misc.lua`, the FPS limit in
   MangoHud, `/home/viggo` becomes your home folder
3. **System** (sudo): lines in `/etc/environment`, the low latency layer, graphics card at full speed
   (NVIDIA or AMD), zsh, bluetooth
4. **Rice:** asks which one you want and installs it from hyprland-rices

Replaced files are moved to `~/.vault-backup/<date>/`. Options: `--yes` (no questions, no rice),
`--no-packages` (only files and system). Not touched: fstab, boot, hostname, users, language, network.

## Files

| File | Place on the PC | What it does |
|---|---|---|
| `hypr/misc.lua` | `~/.config/hypr/` | monitor, cursor, autostart, input, window rules, keybinds, focus and floating scripts, border fixes. `hyprland.lua` of the rice loads it in its last line |
| `MangoHud/` | `~/.config/MangoHud/` | FPS limit 162 for 170 Hz (stays inside G-Sync), vsync, overlay hidden |
| `dxvk.conf` | `~/.config/` | DX9/10/11 games: 1 frame queued |
| `mimeapps.list` | `~/.config/` | default apps |
| `home/` | `~` | `.zshrc`, `check-direct-scanout` (Super + Home), `lll-check` (is the low latency layer active in the game?), start entry for Zen through XWayland |
| `system/` | `/` | graphics card always at full speed, stars while typing the sudo password |
| `packages.txt` | | the programs |
| `extras/` | | not installed, see [`extras/README.md`](extras/README.md) |

## Low latency

| | |
|---|---|
| `/etc/environment` | MangoHud in every game (also OpenGL), the low latency layer, 1 frame queued in DX12 and OpenGL, Reflex for Proton, GE-Proton games on Wayland. The lines are at the top of [`install.sh`](install.sh) |
| [low_latency_layer-noapi](https://github.com/DatCaptainHorse/low_latency_layer-noapi) | works like Reflex in every Vulkan game, built from source |
| `misc.lua` | direct scanout, tearing, G-Sync only in fullscreen, no mouse acceleration |

Is a game broken on Wayland? Turn it off for this one game in the launch options in Steam:
`PROTON_ENABLE_WAYLAND=0 %command%`

## Keybinds

| Keys | Does |
|---|---|
| Super + Q / R / E | kitty / rofi / Nautilus |
| Super + Shift + V | clipboard history |
| Super + Shift + S / Print | screenshot of an area / of everything, saved in `~/Pictures/Screenshots` and copied |
| Super + Home | is direct scanout active? |
| Super + C / Shift + C | close / kill the window |
| Super + F / Shift + F | fullscreen / maximize |
| Super + V | floating on/off |
| Super + J / P | toggle split / pseudo |
| Super + S | special workspace |
| Super + X | quiet workspace: floating windows get the inactive border |
| Super + arrows | move the focus (+ Shift: move the window, + Ctrl ←→: swap) |
| Super + 1…0 | go to the workspace (+ Shift: take the window with you) |
| Super + mouse left / right | drag / resize the window |
| Super + M | leave Hyprland |

## Older states

- Everything in one repo, with Catppuccin and its installer: commit `97698ef`
- The first glass and flat look: branch [`old-glass-flat`](../../tree/old-glass-flat)
