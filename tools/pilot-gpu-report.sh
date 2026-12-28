#!/bin/bash
# pilot-gpu-report.sh — Rapport d'état de la pile GPU Mali-G57 sur le CM1406.
# Original ; lit l'environnement sans modifier le système. À lancer dans le
# système Arch installé (après install-hyprland.sh), en tant qu'utilisateur alarm.
set -u

ok()   { echo "  [OK]   $*"; }
no()   { echo "  [NON]  $*"; }
info() { echo "  [..]   $*"; }

GPU_ROOT="${TARKIN_GPU_ROOT:-/usr/local/lib/tarkin-gpu}"
MALI="$GPU_ROOT/mali/lib"

echo "== Nœuds DRM / GPU"
ls -l /dev/dri 2>&1 | sed 's/^/   /'
[ -e /dev/mali0 ] && ok "/dev/mali0 présent" || no "/dev/mali0 absent (noyau sans support Mali KBase)"
[ -e /dev/dri/renderD128 ] && ok "/dev/dri/renderD128 présent" || no "/dev/dri/renderD128 absent"
if id -nG | tr ' ' '\n' | grep -qx -E 'render|video'; then
  ok "utilisateur dans le groupe render/video"
else
  no "utilisateur hors des groupes render/video (le service console les ajoute)"
fi

echo "== Modules noyau"
if compgen -G '/sys/module/*mali*' >/dev/null; then
  ok "module Mali présent : $(basename "$(ls -d /sys/module/*mali* | head -1)")"
else
  no "aucun module Mali chargé"
fi

echo "== Pile GPU installée ($GPU_ROOT)"
if [ -d "$GPU_ROOT" ]; then
  for f in "$MALI/libmali.so.0" "$MALI/libEGL.so.1" "$MALI/libGLESv2.so.2"; do
    [ -e "$f" ] && ok "$f" || no "$f manquant"
  done
  if command -v readelf >/dev/null 2>&1 && [ -e "$MALI/libmali.so.0" ]; then
    if readelf -V "$MALI/libmali.so.0" 2>/dev/null | grep -q GLIBC_ABI_DT_RELR; then
      ok "libmali compatible glibc (GLIBC_ABI_DT_RELR)"
    else
      no "libmali sans GLIBC_ABI_DT_RELR — réinstalle via bash ~/install-hyprland.sh"
    fi
  fi
else
  info "pile GPU non installée (bash ~/install-hyprland.sh)"
fi

echo "== Vulkan (Mali)"
if command -v vulkaninfo >/dev/null 2>&1; then
  if vulkaninfo --summary 2>/dev/null | grep -qi 'Mali'; then
    ok "pilote Vulkan Mali détecté"
  else
    info "vulkaninfo ne montre pas de périphérique Mali"
  fi
else
  info "vulkaninfo absent (paquet vulkan-tools)"
fi

echo "== Bureau sur le GPU"
found=0
for pid in $(pgrep -x 'Hyprland|niri' -u "$(id -u)" 2>/dev/null); do
  if grep -q 'libmali' "/proc/$pid/maps" 2>/dev/null; then found=1; fi
done
[ "$found" -eq 1 ] && ok "un bureau (Hyprland/niri) tourne sur libmali" \
                    || info "aucun bureau détecté sur libmali (lance d'abord Hyprland Mali)"

echo "== gpuapp"
[ -x /usr/local/bin/gpuapp ] && ok "gpuapp installé (bash ~/install-gpuapp.sh)" \
                             || info "gpuapp non installé"

echo
echo "Interprétation : un rendu 'GL_RENDERER=Mali-G57' = accélération matérielle active."
echo "Sans la pile GPU, Hyprland fonctionne en rendu logiciel (plus lent)."
