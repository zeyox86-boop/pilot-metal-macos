#!/bin/bash
# fetch-anathema.sh — Télécharge la dernière release Anathema (flasher Linux) et
# vérifie son SHA-256 contre SHA256SUMS. Original, MIT. Nécessite curl + python3 + sha256sum.
# Anathema cible les PC x86_64 (Intel/AMD) ; il ne peut PAS tourner sur un Chromebook ARM.
set -euo pipefail

REPO="summythq/anathema"
OUT_DIR="${1:-.}"
VER="${2:-}"   # optionnel : tag de release (ex. installer-v0.1.3)

mkdir -p "$OUT_DIR"
cd "$OUT_DIR"

echo "== Recherche de la release Anathema (GitHub API)"
API="https://api.github.com/repos/$REPO/releases"
REL_URL="${VER:+$API/tags/$VER}"
REL_URL="${REL_URL:-$API/latest}"

REL="$(curl -fsSL "$REL_URL")" || { echo "[-] impossible de joindre l'API GitHub (réseau ?)" >&2; exit 1; }

mapfile -t ASSETS < <(printf '%s' "$REL" | python3 -c '
import sys, json
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(1)
for a in d.get("assets", []):
    print(a["name"] + "\t" + a["browser_download_url"])
')

pick() {  # $1 = motif glob ; imprime « nom\nurl »
  local pat="$1" line name url
  for line in "${ASSETS[@]:-}"; do
    name="${line%%$'\t'*}"; url="${line#*$'\t'}"
    [[ "$name" == $pat ]] && { printf '%s\n%s\n' "$name" "$url"; return 0; }
  done
  return 1
}

mapfile -t flasher < <(pick 'Anathema-linux-*.tar.gz') || { echo "[-] asset flasher Linux introuvable dans la release" >&2; exit 1; }
flasher_name="${flasher[0]}"; flasher_url="${flasher[1]}"
echo "    Flasher : $flasher_name"

echo "== Téléchargement"
curl -fL -o "$flasher_name" "$flasher_url"

mapfile -t sums < <(pick 'SHA256SUMS') || sums=()
if [ ${#sums[@]} -gt 0 ]; then
  sums_name="${sums[0]}"; sums_url="${sums[1]}"
  curl -fL -o "$sums_name" "$sums_url"
  mapfile -t sig < <(pick 'SHA256SUMS.sig') && curl -fL -o "${sig[0]}" "${sig[1]}" || true

  echo "== Vérification SHA-256"
  expected="$(awk -v n="$flasher_name" '$0 ~ n {print $1}' "$sums_name" | head -1)"
  actual="$(sha256sum "$flasher_name" | cut -d' ' -f1)"
  if [ -n "$expected" ] && [ "$expected" = "$actual" ]; then
    echo "    [OK] SHA-256 du flasher correspond à SHA256SUMS"
  else
    echo "    [!] SHA-256 NE CORRESPOND PAS — abandon." >&2
    echo "        attendu: ${expected:-<absent dans SHA256SUMS>}" >&2
    echo "        obtenu : $actual" >&2
    exit 1
  fi
  echo "    Note : SHA256SUMS.sig se vérifie avec la clé publique du projet ;"
  echo "    l'application flasher le fait aussi de son côté."
else
  echo "    [..] SHA256SUMS introuvable — vérifie manuellement le téléchargement."
fi

echo "== Fait"
echo "    Décompresse et lance :"
echo "      tar xzf $flasher_name && cd ${flasher_name%.tar.gz} && ./anathema-installer"
echo "    Puis suis docs/anathema-companion.md (Beta 1 flasher)."
