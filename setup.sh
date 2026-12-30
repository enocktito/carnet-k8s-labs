#!/usr/bin/env bash
# Prépare un lab du livre.
#   ./setup.sh 01            le lab du chapitre 1
#   ./setup.sh 01-panne4     provoque la panne 4 du chapitre 1
#   ./setup.sh 01-exercices  prépare les exercices du chapitre 1
#   ./setup.sh liste         affiche tous les scénarios
set -euo pipefail
cd "$(dirname "$0")"
source lib/commun.sh

if [ $# -ne 1 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
  sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'
  exit 1
fi

if [ "$1" = "liste" ]; then
  for f in labs/*/*.sh; do
    [ "$(basename "$f")" = verify.sh ] && continue
    head -1 "$f" | grep -q '^# Chapitre' || continue   # fichiers d'appoint, pas des scénarios
    chap=$(basename "$(dirname "$f")"); scen=$(basename "$f" .sh)
    [ "$scen" = "lab" ] && nom="$chap" || nom="$chap-$scen"
    printf '%-16s %s\n' "$nom" "$(sed -n '1s/^# //p' "$f")"
  done
  exit 0
fi

chap="${1%%-*}"
scen="lab"
[ "$1" != "$chap" ] && scen="${1#*-}"
script="labs/$chap/$scen.sh"
[ -f "$script" ] || erreur "scénario inconnu : $1 (./setup.sh liste les montre tous)"

verifier_outils
LAB="$RACINE/labs/$chap"
source "$script"
