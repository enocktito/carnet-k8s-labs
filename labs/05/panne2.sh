# Chapitre 5 · panne 2 : on repart du manifeste tel qu'il est au début de la panne 2
source "$LAB/lab.sh" >/dev/null
cp "$LAB/carnet-api-panne2.yaml" ./carnet-api.yaml
kubectl replace --force -f carnet-api.yaml >/dev/null
echo "carnet-api.yaml recréé, au début de la panne 2"
echo "Commencez par : kubectl get pod carnet-api -w"
