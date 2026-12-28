#!/bin/bash
# pilot-compat.sh — Vérifie que la machine est un ASUS Chromebook CM1406
# (carte google,tarkin, architecture aarch64) avant d'installer la pile GPU.
# Original, sans dépendance au dépôt amont. Lecture seule, sans sudo.
set -u

ok()   { echo "  [OK]   $*"; }
no()   { echo "  [NON]  $*"; }
info() { echo "  [..]   $*"; }

echo "== Architecture"
arch="$(uname -m)"
if [ "$arch" = "aarch64" ]; then
  ok "architecture aarch64 (attendue pour le CM1406)"
else
  no "architecture $arch — le CM1406 est aarch64"
fi

echo "== Device-tree (compatible)"
compat="$(tr '\0' ' ' < /proc/device-tree/compatible 2>/dev/null || true)"
if [ -z "$compat" ]; then
  no "/proc/device-tree/compatible introuvable (pas un matériel ARM/ChromeOS ?)"
else
  info "compatible: $compat"
  if echo "$compat" | grep -q "google,tarkin"; then
    ok "carte google,tarkin détectée -> ASUS Chromebook CM1406"
  else
    no "ce n'est pas une carte google,tarkin ; ce kit vise le CM1406"
  fi
fi

echo "== Prérequis développeur"
info "Le Chromebook doit être en Developer Mode avec le boot USB activé (Ctrl+U)."
info "Ce script ne peut pas vérifier ce réglage depuis Linux ; contrôle-le dans ChromeOS."

echo
if [ "$arch" = "aarch64" ] && echo "$compat" | grep -q "google,tarkin"; then
  echo "Verdict : COMPATIBLE — tu peux installer la pile GPU (voir docs/setup-guide.md)."
  exit 0
else
  echo "Verdict : NON COMPATIBLE — ce kit vise l'ASUS Chromebook CM1406 (google,tarkin, aarch64)."
  exit 1
fi
