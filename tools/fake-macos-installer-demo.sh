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

step() {
  local label="$1"
  local note="$2"
  printf "  [..] %s" "$label"
  sleep 0.4
  printf "\r  [SIM] %s — %s\n" "$label" "$note"
}

step "1/5 Détection matériel (google,tarkin / MT8189)" "simulation (ARM64 non-Apple)"
step "2/5 Vérification firmware UEFI" "absent (Depthcharge / Coreboot uniquement)"
step "3/5 Vérification noyau macOS ARM64 (XNU)" "indisponible pour MediaTek MT8189"
step "4/5 Vérification pilote graphique Metal" "inexistant pour Mali-G57"
step "5/5 Écriture sur clé USB" "ignorée (mode démo, aucune modification)"

echo
echo "============================================================"
echo "  Fin de la simulation."
echo "  Ce script est un FAUX installateur de démonstration :"
echo "  macOS ne démarrera pas sur le CM1406."
echo "  Pour une vraie installation sur CM1406 (Arch Linux ARM) :"
echo "    bash tools/pilot-compat.sh"
echo "    bash tools/fetch-upstream.sh"
echo "    cat docs/setup-guide.md"
echo "============================================================"
