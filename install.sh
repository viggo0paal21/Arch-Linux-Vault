#!/usr/bin/env bash
# =============================================================================
#  install.sh - everything on my Arch PC that is not about looks
#
#  1. programs from packages.txt (pacman --needed, AUR with yay)
#  2. files: misc.lua, MangoHud, dxvk.conf, mimeapps.list and everything in home/.
#     /home/viggo in them becomes your home folder. misc.lua gets your monitors
#     and your keyboard layout, MangoHud the FPS limit for your refresh rate
#  3. system (sudo): MangoHud + low latency lines in /etc/environment, the low
#     latency Vulkan layer, graphics card always at full speed, zsh, bluetooth,
#     stars while typing the sudo password
#  4. asks which rice you want (repo hyprland-rices) and installs it
#
#  Every file that gets replaced is moved to ~/.vault-backup/<date>/ first.
#  Not touched: fstab, boot, hostname, users, language, network.
#
#    bash <(curl -fsSL https://raw.githubusercontent.com/viggo0paal21/Arch-Linux-Vault/main/install.sh)
#  or from a copy of this repo:
#    ./install.sh [--yes] [--no-packages]
#
#  Best started inside Hyprland: then it can read the monitors exactly.
# =============================================================================
set -euo pipefail
shopt -s nullglob

# ---- settings ----------------------------------------------------------------

OLD_HOME="/home/viggo"      # written in some files, becomes your home folder
MY_FPS_CAP=162              # FPS limit for my 170 Hz: 170 - 170² / 3600, stays inside G-Sync

ENV_FILE=/etc/environment   # read at login, so every program gets these lines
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
    "PROTON_ENABLE_WAYLAND=1"            # GE-Proton games run on Wayland, not XWayland (Valve's Proton ignores it)
)                                        # off for one game, in its launch options: PROTON_ENABLE_WAYLAND=0 %command%
# Only with an NVIDIA card:
ENV_LINES_NVIDIA=(
    "__GL_SYNC_TO_VBLANK=1"              # OpenGL vsync (with G-Sync below the FPS limit = no tearing)
    "__GL_MaxFramesAllowed=1"            # OpenGL games: 1 frame queued
    "PROTON_ENABLE_NVAPI=1"              # Proton games can offer NVIDIA Reflex
)

# the low latency layer (like NVIDIA Reflex, but for every Vulkan game), built from source
LLL_REPO=https://github.com/DatCaptainHorse/low_latency_layer-noapi
LLL_DIR="$HOME/src/low_latency_layer-noapi"

VAULT_REPO=https://github.com/viggo0paal21/Arch-Linux-Vault
VAULT_DIR="$HOME/config-backup"
RICE_REPO=https://github.com/viggo0paal21/hyprland-rices
RICE_DIR="$HOME/hyprland-rices"

# ---- helpers -----------------------------------------------------------------

SCRIPT="${BASH_SOURCE[0]:-}"
VAULT="$(cd "$(dirname "$(readlink -f "${SCRIPT:-.}")")" 2>/dev/null && pwd || true)"
BACKUP="$HOME/.vault-backup/$(date +%Y-%m-%d_%H%M%S)"
ASSUME_YES=0 DO_PACKAGES=1
for arg in "$@"; do
    case "$arg" in
        --yes|-y)      ASSUME_YES=1 ;;
        --no-packages) DO_PACKAGES=0 ;;
        -h|--help)     sed -n '3,21p' "$SCRIPT" | sed 's/^#  \{0,1\}//; s/^#$//'; exit 0 ;;
        *)             echo "unknown option: $arg (see --help)"; exit 1 ;;
    esac
done

# questions are read from the keyboard, also when the script comes from curl
if { : < /dev/tty; } 2>/dev/null; then TTY=/dev/tty; else TTY=/dev/stdin; fi

say()  { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '\033[33m    ! %s\033[0m\n' "$*"; }

ME="$(id -un)"
HOME_SED="$(printf '%s' "$HOME" | sed 's/[\\&#]/\\&/g')"
OLD_HOME_RE="${OLD_HOME//./\\.}([^A-Za-z0-9._-]|$)"   # /home/viggo, but not /home/viggo2

# changes /home/viggo to your home folder in a text file (binary files are left alone)
fix_home_in() {        # fix_home_in <file>
    [ "$HOME" = "$OLD_HOME" ] && return 0
    grep -qIE "$OLD_HOME_RE" "$1" 2>/dev/null || return 0
    sed -i -E "s#$OLD_HOME_RE#$HOME_SED\\1#g" "$1"
}

# keeps a copy of a file that is about to change (system files too, readable for you)
SAVED=0
back_up() {            # back_up <file>
    local rel="${1#"$HOME"/}"
    rel="${rel#/}"
    mkdir -p "$BACKUP/$(dirname "$rel")"
    [ -e "$BACKUP/$rel" ] || cp -L "$1" "$BACKUP/$rel"
    SAVED=$((SAVED + 1))
}

# vault file -> its place in your home folder, fitted to this PC
COPIED=0 SAME=0
put_file() {           # put_file <file in the vault> <target>
    local mode=644
    [ -x "$1" ] && mode=755
    cp "$1" "$TMP_FILE"
    fix_home_in "$TMP_FILE"
    case "$2" in
        "$HOME/.config/hypr/misc.lua")   apply_monitors "$TMP_FILE"; apply_keyboard "$TMP_FILE" ;;
        "$HOME"/.config/MangoHud/*.conf) apply_fps "$TMP_FILE" ;;
    esac
    if [ -e "$2" ]; then
        if cmp -s "$TMP_FILE" "$2"; then SAME=$((SAME + 1)); return 0; fi
        back_up "$2"
    fi
    install -D -m "$mode" "$TMP_FILE" "$2"
    COPIED=$((COPIED + 1))
    info "${2/#"$HOME"/\~}"
}

# prepared file -> system path, as root
sys_install() {        # sys_install <prepared file> </absolute/target> [mode]
    if [ -e "$2" ]; then
        cmp -s "$1" "$2" && return 0
        back_up "$2"
    fi
    sudo install -D -m "${3:-644}" "$1" "$2"
    info "$2"
}
sys_put() { sys_install "$VAULT/system/$1" "/$1" "${2:-644}"; }     # sys_put <path under system/> [mode]
# systemctl as root, quiet; a failure is only a warning
sysd() {               # sysd <enable|enable --now|restart ...> <unit>
    sudo systemctl "$@" >/dev/null 2>&1
}

# adds KEY=value to /etc/environment; a line that is already there stays as it is
env_line() {           # env_line KEY=value
    local key="${1%%=*}" now
    if now="$(grep -sm1 "^${key}=" "$ENV_FILE")"; then
        [ "$now" = "$1" ] || warn "$ENV_FILE has $now, mine is $1 (yours stays)"
        return 0
    fi
    [ -e "$ENV_FILE" ] && back_up "$ENV_FILE"
    # the file has to end with a line break before something is added
    if [ -s "$ENV_FILE" ] && [ -n "$(tail -c1 "$ENV_FILE")" ]; then echo | sudo tee -a "$ENV_FILE" >/dev/null; fi
    printf '%s\n' "$1" | sudo tee -a "$ENV_FILE" >/dev/null
    info "$ENV_FILE: added $1"
}

# stars while typing the sudo password. A broken file there would lock sudo, so it is checked first
fit_sudo_stars() {
    local f=etc/sudoers.d/10-pwfeedback
    sudo visudo -cf "$VAULT/system/$f" >/dev/null 2>&1 || { warn "$f is not valid, skipped"; return 0; }
    if sudo cmp -s "$VAULT/system/$f" "/$f"; then return 0; fi
    sudo install -D -m 440 "$VAULT/system/$f" "/$f"
    info "/$f: stars while typing the sudo password"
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

# pacman.conf: [multilib] on (steam, lib32-mangohud are only there),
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
    back_up "$f"
    sudo install -m 644 "$TMP_FILE" "$f"
    info "pacman.conf: [multilib] on (Steam, lib32-*), Color, ParallelDownloads = 5"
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
    sudo install -D -m 644 "$TMP_FILE" /etc/makepkg.conf.d/vault.conf \
        && info "makepkg: builds on every CPU core (/etc/makepkg.conf.d/vault.conf)"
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

# ---- what this PC has: found before copying, written into the files while copying ----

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

MON_LINES=()           # hl.monitor lines for this PC
MON_HOW="" MON_ORDER=""
MON_SAME=0             # 1 = the monitor lines in misc.lua already fit
MON_EXACT=1            # 1 = resolution + rate known, 0 = only the names
FIT_HZ="" FIT_CAP=""   # highest refresh rate and the FPS limit for it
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

# writes MON_LINES into a copy of misc.lua (unless the lines there already fit)
apply_monitors() {     # apply_monitors <copy of misc.lua>
    [ "${#MON_LINES[@]}" -gt 0 ] || return 0
    # only the names known, and this is my own PC: my exact line stays
    [ "$MON_EXACT" -eq 0 ] && [ "$ME" = "$(basename "$OLD_HOME")" ] && return 0
    local rc=0
    MON_EXACT="$MON_EXACT" python3 - "$1" "${MON_LINES[@]}" <<'PY' || rc=$?
import os, re, sys
f, new = sys.argv[1], sys.argv[2:]
s = open(f).read()
rest = re.compile(r'^hl\.monitor\(.*output *= *""')          # the line for any other monitor always stays
cur = [l for l in re.findall(r'^hl\.monitor\(.*$', s, re.M) if not rest.match(l)]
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
    if line.startswith('hl.monitor(') and not rest.match(line):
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

KB_LAYOUT="" KB_VARIANT="" KB_OPTIONS="" KB_FROM=""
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

# writes the keyboard layout into a copy of misc.lua (input = { kb_layout ... })
apply_keyboard() {     # apply_keyboard <copy of misc.lua>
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

# downloads a repo, or updates the copy that is there
get_repo() {           # get_repo <url> <folder>
    if [ -d "$2/.git" ]; then
        local origin; origin="$(git -C "$2" remote get-url origin 2>/dev/null || true)"
        case "${origin%/}" in
            *"${1##*github.com/}"|*"${1##*github.com/}.git") ;;
            *) warn "$2 is a copy of another repo ($origin): move it away first"; return 1 ;;
        esac
        git -C "$2" pull --ff-only || warn "could not update $2, using the copy that is there"
    else
        git clone "$1" "$2"
    fi
}

# ---- start -------------------------------------------------------------------

[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, not with sudo."; exit 1; }
command -v pacman >/dev/null || { echo "pacman not found: this is for Arch Linux."; exit 1; }

# started with curl: get the repo first, then go on from there
if [ -z "$VAULT" ] || [ ! -f "$VAULT/hypr/misc.lua" ]; then
    say "Getting the vault"
    # shellcheck disable=SC2024
    command -v git >/dev/null || sudo pacman -Syu --needed git < "$TTY"
    get_repo "$VAULT_REPO" "$VAULT_DIR" || exit 1
    exec bash "$VAULT_DIR/install.sh" "$@" < "$TTY"
fi

say "Arch-Linux-Vault"
info "from $VAULT to $HOME, old files go to ${BACKUP/#"$HOME"/\~}"
if [ "$ASSUME_YES" -eq 0 ]; then
    printf '\nContinue? [y/N] '
    read -r answer < "$TTY" || answer=n
    case "$answer" in y|Y|yes|j|J|ja) ;; *) echo "Cancelled, nothing changed."; exit 0 ;; esac
fi
TMP_FILE="$(mktemp)"
trap 'rm -f "$TMP_FILE"' EXIT

# ---- 1. programs -------------------------------------------------------------

if [ "$DO_PACKAGES" -eq 1 ]; then
    say "1. Programs"
    fit_pacman_conf
    fit_makepkg
    sudo pacman -Syu          # whole system first, single packages alone can break Arch
    mapfile -t want < <(sed 's/#.*//' "$VAULT/packages.txt" | tr -s ' \t' '\n' | grep .)
    official=() aur=()
    for p in "${want[@]}"; do
        if pacman -Si "$p" >/dev/null 2>&1; then official+=("$p")
        elif [[ "$p" == lib32-* || "$p" == steam ]]; then warn "$p skipped: needs [multilib] in /etc/pacman.conf"
        else aur+=("$p"); fi
    done
    sudo pacman -S --needed "${official[@]}"
    if [ "${#aur[@]}" -gt 0 ]; then
        if ! command -v yay >/dev/null; then
            info "yay (for the AUR) is missing, installing it"
            sudo pacman -S --needed git base-devel
            tmp="$(mktemp -d)"
            git clone https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
            (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
            rm -rf "$tmp"
        fi
        # one by one: a single broken AUR package doesn't stop the others
        for p in "${aur[@]}"; do yay -S --needed "$p" || warn "$p could not be installed"; done
    fi
else
    say "1. Programs: skipped"
fi

# ---- 2. files ----------------------------------------------------------------

say "2. Files"
# monitor lines an earlier run wrote (used when Hyprland can't be asked now)
PREV_MONITORS=""
if grep -qs '^-- set by install.sh for this PC' "$HOME/.config/hypr/misc.lua"; then
    PREV_MONITORS="$(grep -E '^hl\.monitor\(' "$HOME/.config/hypr/misc.lua" | grep -v 'output = ""' || true)"
fi
detect_monitors
detect_keyboard

put_file "$VAULT/hypr/misc.lua" "$HOME/.config/hypr/misc.lua"
for f in "$VAULT"/MangoHud/*.conf; do put_file "$f" "$HOME/.config/MangoHud/$(basename "$f")"; done
put_file "$VAULT/dxvk.conf" "$HOME/.config/dxvk.conf"
put_file "$VAULT/mimeapps.list" "$HOME/.config/mimeapps.list"
while IFS= read -r -d '' f; do
    put_file "$f" "$HOME/${f#"$VAULT"/home/}"
done < <(find "$VAULT/home" -type f -print0)
mkdir -p "$HOME/Pictures/Screenshots" "$HOME/Wallpapers"
info "$COPIED written, $SAME were already the same"

if [ "${#MON_LINES[@]}" -eq 0 ]; then
    warn "no monitor found: misc.lua keeps mine (DP-1, 2560x1440 at 170 Hz)"
elif [ "$MON_SAME" -eq 1 ]; then
    info "monitors: the lines in misc.lua already fit"
elif [ "$MON_EXACT" -eq 0 ]; then
    warn "monitors $MON_HOW: start this once more inside Hyprland (./install.sh --no-packages)"
else
    info "monitors $MON_HOW, left to right: $MON_ORDER"
fi
info "MangoHud: FPS limit ${FIT_CAP:-$MY_FPS_CAP}${FIT_HZ:+ for $FIT_HZ Hz}"
if [ -n "$KB_LAYOUT" ]; then info "keyboard: $KB_LAYOUT${KB_VARIANT:+ ($KB_VARIANT)} from $KB_FROM"
else warn "keyboard layout not found: misc.lua keeps mine (de)"; fi

# ---- 3. system ---------------------------------------------------------------

say "3. System"
for line in "${ENV_LINES[@]}"; do
    # without MangoHud every program would complain about this line
    if [[ "$line" == LD_PRELOAD=* ]] && [ ! -e /usr/lib/mangohud/libMangoHud_opengl.so ]; then
        warn "MangoHud is not installed: LD_PRELOAD left out"
        continue
    fi
    env_line "${line//__HOME__/$HOME}"
done
if has_nvidia; then for line in "${ENV_LINES_NVIDIA[@]}"; do env_line "$line"; done; fi

if [ "$DO_PACKAGES" -eq 1 ]; then
    # the AUR package has the same layer name, Vulkan would load only one of the two
    pacman -Q vulkan-low-latency-layer >/dev/null 2>&1 \
        && warn "remove the other low latency layer: sudo pacman -Rns vulkan-low-latency-layer"
    mkdir -p "$(dirname "$LLL_DIR")"
    if get_repo "$LLL_REPO" "$LLL_DIR" >/dev/null 2>&1 \
        && cmake -S "$LLL_DIR" -B "$LLL_DIR/build" >/dev/null \
        && cmake --build "$LLL_DIR/build" >/dev/null \
        && sudo cmake --install "$LLL_DIR/build" >/dev/null; then
        info "low latency layer built and installed (/usr/local, source in ${LLL_DIR/#"$HOME"/\~})"
    else
        warn "the low latency layer could not be built"
    fi
fi

fit_sudo_stars
fit_shell
fit_maxperf
if systemctl list-unit-files bluetooth.service >/dev/null 2>&1; then
    sysd enable --now bluetooth.service && info "bluetooth starts at boot"
fi

# ---- 4. rice -----------------------------------------------------------------

say "4. Rice"
if [ "$ASSUME_YES" -eq 1 ]; then
    info "skipped with --yes. Later: git clone $RICE_REPO, then ./install.sh glass in it"
elif get_repo "$RICE_REPO" "$RICE_DIR"; then
    rices=()
    for d in "$RICE_DIR"/*/hypr/hyprland.lua; do rices+=("$(basename "$(dirname "$(dirname "$d")")")"); done
    printf '    Which rice? (%s, empty = none) ' "$(IFS=,; echo "${rices[*]}" | sed 's/,/, /g')"
    read -r answer < "$TTY" || answer=""
    if [ -n "$answer" ]; then
        opts=()
        [ "$DO_PACKAGES" -eq 1 ] || opts+=(--no-packages)
        bash "$RICE_DIR/install.sh" "$answer" "${opts[@]}" < "$TTY" || warn "the rice was not installed"
    fi
else
    warn "could not get $RICE_REPO"
fi

say "Done"
[ "$SAVED" -gt 0 ] && info "old files: ${BACKUP/#"$HOME"/\~}"
info "Restart the PC: /etc/environment and the graphics card service load at boot."
