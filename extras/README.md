# extras

From my old install. They worked, but they are not on my PC now, so `install.sh` doesn't install them.

| | |
|---|---|
| `etc/sysctl.d/99-gaming.conf` | split lock mitigation and NMI watchdog off |
| `etc/default/earlyoom` | closes the biggest program before the RAM is full (package `earlyoom`) |
| `etc/systemd/zram-generator.conf` | compressed swap in RAM (package `zram-generator`) |
| `etc/modules-load.d/i2c-dev.conf` | loads `i2c-dev` at boot |
| `etc/tmpfiles.d/intel-rapl.conf` | MangoHud can show the watts of an Intel CPU |
| `config/` | belongs into `~/.config`: portals, weekly arch-update, vibrantLinux, MangoHud fix for services |
| `MangoHud/` | settings for single games |
| `bin/lll-check` | is the low latency layer active in the focused game? |
