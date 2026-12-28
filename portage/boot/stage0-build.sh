#!/bin/bash
# stage0-build.sh — Compile le stage0 de macos-cm1406 pour Tarkin et empaquette en FIT/vboot.
#
# stage0 est le payload de diagnostic : il mesure CurrentEL, MIDR, ID_AA64*, GIC,
# /memory, GPU_ID, et journalise (UART/ramoops) avant de reset via PSCI.
# C'est la porte P2 de la chaîne de boot — 100 % réversible, ne dépend d'aucun Apple.
#
# [EXPÉRIMENTAL] — le code stage0 existe dans macos-cm1406 mais n'a JAMAIS été
# compilé ni exécuté sur Tarkin. Ce script l'adapte pour le build ; il ne boote
# pas macOS (pas de XNU pour MT8189).
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="${REPO:-$(cd "$HERE/../.." && pwd)}"
STAGE0_SRC="${STAGE0_SRC:-$REPO/_research/macos-cm1406/boot/architecture/stage0}"
DTB="${DTB:-}"
OUT="${OUT:-stage0.bin}"

# 1) Récupérer le code stage0 de macos-cm1406 (clone léger si absent)
if [ ! -f "$STAGE0_SRC/main.c" ]; then
    echo "==> clone de macos-cm1406 (stage0)"
    git clone --depth 1 https://github.com/lino739815-ai/macos-cm1406.git "$REPO/_research/macos-cm1406"
fi

# 2) Compiler stage0 (toolchain aarch64 ; fallback clang --target=aarch64-linux-gnu)
CC="${CC:-aarch64-linux-gnu-gcc}"
command -v "$CC" >/dev/null 2>&1 || CC="clang --target=aarch64-linux-gnu"
echo "==> build stage0 avec: $CC"
( cd "$STAGE0_SRC" && $CC -O2 -ffreestanding -nostdlib -fno-pic -mgeneral-regs-only \
      -fno-stack-protector -Wall -T linker.ld start.S main.c fdt_min.c log.c \
      -o "$REPO/portage/boot/stage0.elf" )

# 3) Binaire brut (le payload ARM64)
"$CC"-objcopy -O binary "$REPO/portage/boot/stage0.elf" "$REPO/portage/boot/$OUT" 2>/dev/null \
    || objcopy -O binary "$REPO/portage/boot/stage0.elf" "$REPO/portage/boot/$OUT"

echo "==> stage0 construit : $REPO/portage/boot/$OUT"

# 4) Empaqueter en FIT/vboot si un DTB Tarkin est fourni
if [ -n "$DTB" ]; then
    bash "$HERE/build-fit-tarkin.sh" "$REPO/portage/boot/$OUT" "$DTB" "${OUT%.bin}-fit.bin"
    echo "==> image de boot prête (stage0). Boot : clé + Ctrl+U."
else
    echo "==> DTB Tarkin non fourni — étape d'empaquetage FIT non faite."
    echo "    Obtenir le DTB : python3 macos-cm1406/tools/device-tree/extract_dtb.py <image-chromeos>.bin --out dtb/"
fi
