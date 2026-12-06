#!/usr/bin/env bash
# Vérifie un lab du livre après les corrections.
#   ./verify.sh 01
set -uo pipefail
cd "$(dirname "$0")"
source lib/commun.sh

[ $# -eq 1 ] || { echo "usage : ./verify.sh NN"; exit 1; }
script="labs/$1/verify.sh"
[ -f "$script" ] || erreur "pas de vérification pour le chapitre $1"

OK=0; KO=0
verifier() {  # verifier "description" commande...
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then
    printf '\033[32m✓\033[0m %s\n' "$desc"; OK=$((OK+1))
  else
    printf '\033[31m✗\033[0m %s\n' "$desc"; KO=$((KO+1))
  fi
}
egal() { [ "$1" = "$2" ]; }
pod_running() {  # pod_running <namespace> <pod>
  [ "$(kubectl get pod -n "$1" "$2" -o jsonpath='{.status.phase}')" = "Running" ]
}

LAB="$RACINE/labs/$1"
source "$script"
echo
if [ "$KO" -eq 0 ]; then echo "Tout est bon ($OK contrôles)."; else echo "$KO contrôle(s) en échec sur $((OK+KO))."; exit 1; fi
