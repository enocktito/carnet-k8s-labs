# Chapitre 9 · panne 3 : Redis a son volume ; la ReadinessProbe de carnet-api vise /ready/deps
source "$LAB/lab.sh" >/dev/null
source "$LAB/panne-1-corrigee.sh"; corriger_panne1
echo "Fichiers créés : redis.yaml, redis-donnees.yaml, carnet-api.yaml, importer-notes.sh, recette/"
echo "Commencez par : kubectl scale deploy redis --replicas=0"
