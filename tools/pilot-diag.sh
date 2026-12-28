#!/bin/bash
# pilot-diag.sh — Diagnostic rapide (lecture seule) pour ASUS Chromebook CM1406 sous Linux.
# Couvre : architecture/noyau, GPU (délègue à pilot-gpu-report.sh), session Wayland,
# réseau/Wi-Fi, audio et batterie. Original, MIT.
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "========================================"
echo "  Diagnostic CM1406 (Linux / Mali-G57)"
echo "========================================"

echo; echo "== Système"
echo "  arch    : $(uname -m)"
echo "  kernel  : $(uname -r)"
if [ -r /proc/device-tree/compatible ]; then
  echo "  dt      : $(tr '\0' ' ' < /proc/device-tree/compatible)"
fi
echo "  session : ${XDG_SESSION_TYPE:-?} | WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<absent>}"

echo; echo "== GPU"
if [ -x "$SCRIPT_DIR/pilot-gpu-report.sh" ]; then
  bash "$SCRIPT_DIR/pilot-gpu-report.sh"
else
  ls -l /dev/mali0 /dev/dri/renderD* 2>/dev/null || echo "  (aucun nœud GPU détecté)"
fi

echo; echo "== Réseau / Wi-Fi"
if command -v ip >/dev/null 2>&1; then
  ip -br link show 2>/dev/null | sed 's/^/  /'
fi
if command -v nmcli >/dev/null 2>&1; then
  nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev status 2>/dev/null | sed 's/^/  /'
fi

echo; echo "== Audio"
if command -v wpctl >/dev/null 2>&1; then
  wpctl status 2>/dev/null | head -n 15 | sed 's/^/  /'
elif command -v aplay >/dev/null 2>&1; then
  aplay -l 2>/dev/null | sed 's/^/  /'
else
  echo "  (ni wpctl ni aplay disponible)"
fi

echo; echo "== Batterie"
found_bat=0
for bat in /sys/class/power_supply/BAT*; do
  [ -d "$bat" ] || continue
  found_bat=1
  cap="$(cat "$bat/capacity" 2>/dev/null || echo '?')"
  st="$(cat "$bat/status" 2>/dev/null || echo '?')"
  echo "  $(basename "$bat") : ${cap}% (${st})"
done
[ "$found_bat" -eq 0 ] && echo "  (aucune batterie détectée)"

echo; echo "========================================"
