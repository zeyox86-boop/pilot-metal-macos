#!/bin/bash
# fetch-macos-cm1406-research.sh — Clone le dépôt de recherche lino739815-ai/macos-cm1406
# et exécute sa vérification en lecture seule (scripts/check.sh).
# Ne flashe rien et n'installe pas macOS (le dépôt amont ne contient aucun OS bootable).
set -euo pipefail

DEST="${1:-./macos-cm1406}"

if [ -d "$DEST/.git" ]; then
  git -C "$DEST" pull --ff-only
else
  git clone --depth 1 https://github.com/lino739815-ai/macos-cm1406.git "$DEST"
fi

if [ -x "$DEST/scripts/check.sh" ]; then
  (cd "$DEST" && bash scripts/check.sh)
fi
