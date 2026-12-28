#!/bin/bash
# fake-macos-installer-demo.sh — SIMULATION / FAUX INSTALLATEUR (DÉMO UNIQUEMENT).
# Ne télécharge rien, n'écrit rien sur le disque, l'USB ou l'eMMC.
# macOS et Metal ne peuvent PAS démarrer sur un ASUS Chromebook CM1406
# (MediaTek MT8189, Mali-G57, Depthcharge/Coreboot).
set -euo pipefail

echo "============================================================"
echo "  [DÉMO] FAUX INSTALLATEUR macOS — CM1406 (SIMULATION)"
echo "  Aucune écriture disque/USB/eMMC. Aucun fichier Apple."
echo "============================================================"
echo

fails=0
check() {
  local label="$1"
  local status="$2"   # OK ou ECHEC
  local note="$3"
  printf "  [..] %s" "$label"
  sleep 0.25
  if [ "$status" = "OK" ]; then
    printf "\r  [OK]    %s — %s\n" "$label" "$note"
  else
    printf "\r  [ECHEC] %s — %s\n" "$label" "$note"
    fails=$((fails + 1))
  fi
}

check "1/5 Détection matériel (google,tarkin / MT8189)" "ECHEC" "ARM64 non-Apple (non supporté par macOS)"
check "2/5 Vérification firmware UEFI" "ECHEC" "absent (Depthcharge / Coreboot uniquement)"
check "3/5 Vérification noyau macOS ARM64 (XNU)" "ECHEC" "indisponible pour MediaTek MT8189"
check "4/5 Vérification pilote graphique Metal" "ECHEC" "inexistant pour Mali-G57"
check "5/5 Écriture sur clé USB" "OK" "ignorée (mode simulation, aucune modification)"

echo
echo "============================================================"
if [ "$fails" -eq 0 ]; then
  echo "  VERDICT : SIMULATION OK"
else
  echo "  VERDICT : NE S'INSTALLE PAS ($fails blocage(s) détecté(s))"
  echo "  macOS ne démarrera pas sur le CM1406."
fi
echo "  Pour une vraie installation sur CM1406 (Arch Linux ARM) :"
echo "    bash tools/pilot-compat.sh"
echo "    bash tools/fetch-upstream.sh"
echo "    cat docs/setup-guide.md"
echo "============================================================"
