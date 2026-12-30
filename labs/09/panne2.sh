# Chapitre 9 · panne 2 : Redis de ch09 a son volume ; le PVC de recette cite la classe rapide
source "$LAB/lab.sh" >/dev/null
source "$LAB/panne-1-corrigee.sh"; corriger_panne1
echo "Fichiers créés : redis.yaml, redis-donnees.yaml, carnet-api.yaml, importer-notes.sh, recette/"
echo "Commencez par : kubectl config set-context --current --namespace=ch09-recette"
