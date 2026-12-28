#!/bin/bash
# stage0-build.sh — Construit le stage0 AUTONOME du kit et empaquette en FIT/vboot.
#
# Le stage0 est le payload de diagnostic : il mesure CurrentEL, MIDR, ID_AA64*, GIC,
# /memory, GPU_ID, et journalise (UART/ramoops) avant reset PSCI. C'est la porte P2
# de la chaîne de boot — 100 % réversible, sans dépendance Apple.
#
# [EXPÉRIMENTAL] — le stage0 est vendored de macos-cm1406 (MIT) et auto-contained
# dans ce kit. Il n'a JAMAIS été exécuté sur Tarkin. Il ne boote pas macOS
# (pas de XNU pour MT8189). Il boote en tant que payload de diagnostic.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAGE0="$HERE/stage0"
DTB="${DTB:-}"
OUT="${OUT:-stage0.bin}"

# 1) Construire le stage0 autonome (via son Makefile, qui auto-détecte zig / aarch64-gcc)
echo "==> build stage0 autonome: $STAGE0"
CROSS="${CROSS:-aarch64-linux-gnu-}"
if command -v zig >/dev/null 2>&1; then
    echo "==> toolchain: zig (auto-détecté)"
elif command -v "$CROSS"gcc >/dev/null 2>&1 || command -v aarch64-linux-gnu-gcc >/dev/null 2>&1; then
    echo "==> toolchain: $CROSS gcc"
else
    echo "ERR: toolchain AArch64 introuvable (installez zig OU gcc-aarch64-linux-gnu)." >&2
    exit 1
fi
( cd "$STAGE0" && make clean >/dev/null 2>&1 || true; \
  make CROSS="$CROSS" LOAD_ADDR="${LOAD_ADDR:-0x40080000}" )

STAGE0_BIN="$STAGE0/$OUT"
[ -f "$STAGE0_BIN" ] || { echo "ERR: stage0.bin non produit." >&2; exit 1; }
echo "==> stage0 construit : $STAGE0_BIN"

# 2) Empaqueter en FIT/vboot si un DTB Tarkin est fourni
if [ -n "$DTB" ]; then
    bash "$HERE/build-fit-tarkin.sh" "$STAGE0_BIN" "$DTB" "${OUT%.bin}-fit.bin"
    echo "==> image de boot prête (stage0). Boot : clé + Ctrl+U."
else
    echo "==> DTB Tarkin non fourni — étape d'empaquetage FIT non faite."
    echo "    Obtenir le DTB : python3 macos-cm1406/tools/device-tree/extract_dtb.py <image-chromeos>.bin --out dtb/"
fi
