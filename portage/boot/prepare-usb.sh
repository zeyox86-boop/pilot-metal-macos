#!/bin/bash
# prepare-usb.sh — Prépare une clé USB pour le dual-boot macOS/XNU sur le CM1406.
#
# Le CM1406 boote depuis une clé USB via depthcharge en Developer Mode : à l'écran
# de vérification ChromeOS, on appuie Ctrl+U (ou « Boot from external disk »).
# C'est le même mécanisme que le projet Arch Linux ARM (boot-arch-cm1406 v1.70),
# déjà prouvé sur cette machine. ChromeOS reste intact sur l'eMMC : on ne touche
# jamais /dev/mmcblk0.
#
# [EXPÉRIMENTAL] — le mécanisme de boot est connu ; le payload XNU/macOS bootable
# pour MT8189 n'existe pas encore (voir portage/README.md). Ce script prépare la
# clé pour quand un payload existera.
set -euo pipefail

IMAGE="${1:?usage: prepare-usb.sh <fit-tarkin.bin> <device>}"
DEV="${2:?usage: prepare-usb.sh <fit-tarkin.bin> <device>}"

# --- Garde-fous : ne jamais toucher l'eMMC interne ---
case "$DEV" in
    mmcblk*|mmc[0-9]*|/dev/mmc*)
        echo "ERR: refus d'écrire sur l'eMMC interne ($DEV). Utilise une clé USB." >&2
        exit 1
        ;;
esac

if [ ! -b "$DEV" ]; then
    echo "ERR: $DEV n'est pas un bloc. Vérifie avec 'lsblk'." >&2
    exit 1
fi

# Confirme que c'est bien une clé USB (sans être trop strict).
if ! lsblk -no TRAN "$DEV" 2>/dev/null | grep -q usb; then
    echo "WARN: $DEV n'a pas TRAN=usb selon lsblk. Vérifie que c'est bien une clé." >&2
fi

echo "==> Cible : $DEV"
lsblk -o NAME,SIZE,TRAN,MODEL "$DEV"
echo "    Tout le contenu de $DEV sera écrasé."
read -r -p "Continuer ? [o/N] " ans
case "$ans" in
    [oO]|[oO][Uu][Ii]|"") ;;
    *) echo "Annulé." >&2; exit 1 ;;
esac

# depthcharge lit l'image depuis la clé. On écrit l'image FIT/vboot au début du
# périphérique (même approche que le boot USB Arch : utilisation du périphérique
# entier, pas d'une partition, pour que le payload soit visible au boot).
echo "==> Écriture de $IMAGE sur $DEV"
if command -v dd >/dev/null 2>&1; then
    dd if="$IMAGE" of="$DEV" bs=1M status=progress conv=fsync
else
    cat "$IMAGE" > "$DEV"
fi
sync

echo "==> Clé prête : $DEV"
echo "    Flux de dual-boot :"
echo "      1. Clé branchée, allumer le Chromebook."
echo "      2. À l'écran de vérification ChromeOS : Ctrl+U pour booter le payload XNU/macOS."
echo "      3. Sans Ctrl+U (ou clé retirée) : ChromeOS démarre comme d'habitude."
echo "    Le payload bootable XNU/macOS pour MT8189 n'existe pas encore — voir portage/README.md."
