#!/bin/bash
# pilot-pc-compat.sh — Vérifie qu'un PC est une cible x86_64 supportée par Anathema.
# Original. Anathema cible Intel/AMD 64 bits ; il ne démarre PAS sur un Chromebook
# ARM (MediaTek). Lecture seule, sans sudo (sauf mokutil pour Secure Boot).
set -u

ok()   { echo "  [OK]   $*"; }
no()   { echo "  [NON]  $*"; }
warn() { echo "  [!]   $*"; }
info() { echo "  [..]   $*"; }

echo "== Architecture (Anathema exige x86_64)"
arch="$(uname -m)"
if [ "$arch" = "x86_64" ]; then
  ok "x86_64 — architecture requise par Anathema"
elif [ "$arch" = "aarch64" ] || [ "$arch" = "armv7l" ] || [[ "$arch" == arm* ]]; then
  no "$arch — processeur ARM. Anathema est x86_64 uniquement."
  no "Un Chromebook ARM (ex. CM1406 / MediaTek) ne peut PAS démarrer Anathema."
  info "Pour ce matériel, utilise docs/setup-guide.md (Linux + GPU Mali-G57)."
  echo; echo "Verdict : NON COMPATIBLE (ARM)."
  exit 1
else
  no "$arch — architecture non x86_64 ; Anathema ne démarrera pas."
  echo; echo "Verdict : NON COMPATIBLE."
  exit 1
fi

echo "== Processeur (vendor / modèle)"
if [ -r /proc/cpuinfo ]; then
  vendor="$(grep -m1 '^vendor_id' /proc/cpuinfo | cut -d: -f2 | tr -d ' ')"
  model="$(grep -m1 '^model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ *//')"
  info "vendor: ${vendor:-?} | model: ${model:-?}"
  case "$vendor" in
    GenuineIntel) info "Intel détecté (4e–10e gen idéal pour Anathema ; 11e–14e gen = code neuf, VM seulement)" ;;
    AuthenticAMD) info "AMD détecté (Ryzen expérimental selon le projet amont)" ;;
    *) warn "Vendor inconnu : vérifie qu'il s'agit d'un Intel/AMD x86_64" ;;
  esac
else
  info "/proc/cpuinfo indisponible"
fi

echo "== Firmware (UEFI requis)"
if [ -d /sys/firmware/efi ]; then
  ok "système UEFI détecté"
else
  no "pas de /sys/firmware/efi — Anathema a besoin d'un firmware UEFI (pas de BIOS legacy)"
fi

echo "== Secure Boot (doit être OFF)"
sb=""
if [ -r /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c ]; then
  # octet 5 : 1 = activé
  val="$(od -An -tu1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>/dev/null | awk '{print $5}')"
  [ "$val" = "1" ] && sb=1 || sb=0
fi
if command -v mokutil >/dev/null 2>&1; then
  state="$(mokutil --sb-state 2>/dev/null || true)"
  info "mokutil: ${state:-?}"
fi
if [ "$sb" = "1" ]; then
  no "Secure Boot semble ACTIVÉ — désactive-le dans le firmware (Anathema l'exige OFF)"
elif [ "$sb" = "0" ]; then
  ok "Secure Boot semble désactivé"
else
  warn "état Secure Boot indéterminé ici — vérifie dans le firmware (doit être OFF)"
fi

echo "== Resize BAR (doit être OFF)"
info "Non détectable depuis Linux ; désactive « Above 4G Decoding »/« Resize BAR » dans le firmware."
info "Des PCs ont démarré macOS seulement après l'avoir désactivé."

echo "== KVM (uniquement pour un build depuis les sources)"
[ -e /dev/kvm ] && ok "/dev/kvm présent (build source possible)" || info "/dev/kvm absent (build source impossible ici ; utilise le Beta 1 flasher)"

echo "== Espace disque (build source ~170 Go au pic)"
free_gb="$(df -BG . 2>/dev/null | awk 'NR==2{gsub(/G/,"");print $4}')"
if [ -n "$free_gb" ]; then
  if [ "$free_gb" -ge 170 ]; then ok "~${free_gb} Go libres (suffisant pour un build source)"; else info "~${free_gb} Go libres (le Beta 1 flasher n'a pas besoin de autant)"; fi
fi

echo
echo "Verdict : COMPATIBLE x86_64 — Anathema peut être testé (via le Beta 1 flasher, voir docs/anathema-companion.md)."
echo "Rappel : aucun macOS/Anathema ne démarre sur un Chromebook ARM."
