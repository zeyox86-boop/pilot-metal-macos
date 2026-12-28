#!/bin/bash
# pilot-run-gpu.sh — Lance une application Wayland sur le GPU Mali-G57 du CM1406
# via Mesa Zink + le pilote Vulkan libmali (sans recopier le projet amont).
# Original, MIT.
set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage : $0 <commande> [arguments...]" >&2
  echo "Exemple : $0 firefox" >&2
  exit 2
fi

if [ -z "${WAYLAND_DISPLAY:-}" ]; then
  echo "[!] WAYLAND_DISPLAY n'est pas défini — ce lanceur cible Wayland (X11 échoue souvent sur Zink/libmali)." >&2
fi

# Recherche de l'ICD Vulkan libmali installé par le projet amont / ChromeOS.
ICD=""
for candidate in \
  /usr/share/vulkan/icd.d/mali_icd.json \
  /usr/share/vulkan/icd.d/libmali_icd.json \
  /etc/vulkan/icd.d/mali_icd.json; do
  if [ -r "$candidate" ]; then
    ICD="$candidate"
    break
  fi
done

if [ -z "$ICD" ]; then
  echo "[!] Aucun fichier ICD Vulkan Mali trouvé dans /usr/share/vulkan/icd.d/ ou /etc/vulkan/icd.d/." >&2
  echo "    Lance d'abord : bash tools/pilot-gpu-report.sh" >&2
  exit 1
fi

export MESA_LOADER_DRIVER_OVERRIDE=zink
export VK_DRIVER_FILES="$ICD"
export __GLX_VENDOR_LIBRARY_NAME=mesa

# Préfère Wayland pour les applis qui supportent ce backend.
export MOZ_ENABLE_WAYLAND="${MOZ_ENABLE_WAYLAND:-1}"
export GDK_BACKEND="${GDK_BACKEND:-wayland}"

echo "[OK] Zink + Vulkan Mali ($ICD) — lancement : $*"
exec "$@"
