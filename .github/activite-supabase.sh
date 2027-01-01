#!/usr/bin/env bash
# Lit la table « fiches » sans compte connecté, avec la clé publique de l'app.
# La réponse attendue est un refus de PostgreSQL (code 42501) : il prouve que la
# requête a atteint la base, et que les fiches restent privées.
set -euo pipefail
page="${1:-index.html}"
url=$(grep -oE "https://[a-z0-9]+\.supabase\.co" "$page" | head -n1)
cle=$(grep -oE "sb_publishable_[A-Za-z0-9_-]+" "$page" | head -n1)
corps=$(mktemp)
trap 'rm -f "$corps"' EXIT

for essai in 1 2 3; do
  code=$(curl -sS -m 30 -o "$corps" -w '%{http_code}' -H "apikey: $cle" \
    "$url/rest/v1/fiches?select=id&limit=1") || code=000
  if [[ "$code" == 40[13] ]] && jq -e '.code == "42501"' "$corps" >/dev/null 2>&1; then
    echo "OK : la base a répondu (accès anonyme refusé, comme prévu)."
    exit 0
  fi
  if [[ "$code" == 200 ]]; then
    if jq -e '. == []' "$corps" >/dev/null 2>&1; then
      echo "OK : la base a répondu (aucune fiche visible sans compte)."
      exit 0
    fi
    echo "::error::Une fiche est lisible sans compte : vérifier la sécurité de la table."
    exit 1
  fi
  echo "Essai $essai : réponse HTTP $code inattendue."
  [[ $essai == 3 ]] || sleep "${PAUSE:-20}"
done
echo "::error::La base Supabase n'a pas répondu comme prévu. Le projet est peut-être en pause."
exit 1
