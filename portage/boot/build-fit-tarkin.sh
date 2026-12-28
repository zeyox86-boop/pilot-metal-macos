#!/bin/bash
# build-fit-tarkin.sh — Empaquette un payload (stage0 ou shim+XNU) + DTB Tarkin
# en image FIT/vboot pour depthcharge (boot USB, Ctrl+U) sur le CM1406.
#
# [EXPÉRIMENTAL] — nécessite `futility` (ChromeOS vboot_reference) et les clés de dev.
# Ne flashe rien : produit une image à copier sur une clé USB.
# Le payload doit être un binaire ARM64 (stage0, shim, ou kernelcache+handoff).
set -euo pipefail

KERNEL="${1:?usage: build-fit-tarkin.sh <payload.bin> <tarkin.dtb> [out.bin]}"
DTB="${2:?usage: build-fit-tarkin.sh <payload.bin> <tarkin.dtb> [out.bin]}"
OUT="${3:-fit-tarkin.bin}"
WORK="${WORK:-$(mktemp -d)}"

command -v futility >/dev/null 2>&1 || {
    echo "ERR: futility non trouvé (build vboot_reference ChromeOS)." >&2
    exit 1
}

KEY="${KEY:-dev_key.vb}"      # clé de développeur ChromeOS
DATA="${DATA:-dev_data.vb}"   # preamble/data vboot

echo "==> workdir $WORK"
cp "$KERNEL" "$WORK/kernel.bin"
cp "$DTB"   "$WORK/fdt-tarkin.dtb"

# 1) FIT : un noyau + un DTB + une configuration par défaut.
cat > "$WORK/fit.its" <<EOF
/ {
    description = "CM1406 Tarkin payload (stage0/XNU)";
    images {
        kernel {
            data = <include "kernel.bin">;
            type = "payload";      /* [THÉORIQUE] depthcharge doit accepter un non-Linux */
            arch = "arm";
            compression = "none";
            load = <0x40080000>;    /* [À MESURER] point d'entrée du payload */
            entry = <0x40080000>;
        };
        fdt-tarkin {
            data = <include "fdt-tarkin.dtb">;
            type = "flat_device_tree";
            arch = "arm";
            compression = "none";
        };
    };
    configurations {
        default {
            kernel = "kernel";
            fdt = "fdt-tarkin";
        };
    };
};
EOF

futility build-fit "$WORK/fit.its" -o "$WORK/fit.bin"

# 2) Enveloppe vboot signée (clés de dev). En dev, on peut aussi ne pas signer
#    et utiliser dev_boot_signed_only=0.
if [ -f "$KEY" ] && [ -f "$DATA" ]; then
    futility sign -k "$KEY" -s "$DATA" -i "$WORK/fit.bin" -o "$OUT"
else
    echo "WARN: clés vboot absentes ($KEY/$DATA) — image non signée (déjà acceptable en dev)."
    cp "$WORK/fit.bin" "$OUT"
fi

echo "==> image prête : $OUT ($(stat -c%s "$OUT") octets)"
echo "    flux : copier sur clé USB, boot Developer Mode, Ctrl+U."
