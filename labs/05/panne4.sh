# Chapitre 5 · panne 4 : on repart du manifeste tel qu'il est au début de la panne 4
source "$LAB/lab.sh" >/dev/null
cp "$LAB/carnet-api-panne4.yaml" ./carnet-api.yaml
kubectl replace --force -f carnet-api.yaml >/dev/null
sleep 65   # le temps de construire l'index
echo "carnet-api.yaml recréé, au début de la panne 4"
echo "Commencez par : ./import.sh export-equipe.json &"
