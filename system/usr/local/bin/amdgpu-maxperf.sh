#!/bin/sh
# Sets all AMD GPUs to the highest clock level (core + memory).
# The card number (card0, card1 ...) is looked up again on every start,
# because it can change between reboots.
DRM=/sys/class/drm
found=0
for card in "$DRM"/card*; do
  case "${card##*/}" in
    card[0-9]|card[0-9][0-9]) ;;
    *) continue ;;
  esac
  dev="$card/device"
  [ "$(cat "$dev/vendor" 2>/dev/null)" = "0x1002" ] || continue
  [ -w "$dev/power_dpm_force_performance_level" ] || continue
  echo high > "$dev/power_dpm_force_performance_level" && found=1
done
if [ "$found" -ne 1 ]; then
  echo "No AMD GPU found" >&2
  exit 1
fi
