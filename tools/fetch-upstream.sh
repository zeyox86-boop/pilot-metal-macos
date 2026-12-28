#!/bin/bash
# fetch-upstream.sh — Récupère la release du projet amont sur le Chromebook et
# l'extrait. Original. À lancer depuis ChromeOS (crosh -> shell) ou depuis le
# système Arch, avec curl/wget et bsdtar/unzip disponibles.
set -euo pipefail

VER="${1:-1.70}"
REPO="codebutnotnerd/boot-arch-linux-on-CM1406-asus-without-using-ssh"
URL="https://github.com/$REPO/archive/refs/tags/v$VER.zip"
OUT="cm1406-upstream-v$VER.zip"
DIR="${REPO//\//-}-$VER"

echo "== Téléchargement de $URL"
if command -v curl >/dev/null 2>&1; then
  curl -fL -o "$OUT" "$URL"
elif command -v wget >/dev/null 2>&1; then
  wget -O "$OUT" "$URL"
else
  echo "[-] curl ou wget requis." >&2
  exit 1
fi

echo "    Taille : $(stat -c %s "$OUT" 2>/dev/null || echo '?') octets"
echo "    SHA256 : $(sha256sum "$OUT" | cut -d' ' -f1)"

echo "== Extraction"
if [ -d "$DIR" ]; then
  echo "    $DIR existe déjà, extraction ignorée."
else
  if command -v bsdtar >/dev/null 2>&1; then
    bsdtar -xf "$OUT"
  elif command -v unzip >/dev/null 2>&1; then
    unzip -o "$OUT" >/dev/null
  else
    echo "[-] bsdtar ou unzip requis pour extraire." >&2
    exit 1
  fi
fi

echo "== Fait"
echo "    Lance ensuite :"
echo "      cd $DIR && sudo bash install.sh"
