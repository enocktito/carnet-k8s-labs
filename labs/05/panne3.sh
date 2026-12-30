# Chapitre 5 · panne 3 : on repart du manifeste tel qu'il est au début de la panne 3
source "$LAB/lab.sh" >/dev/null
cp "$LAB/carnet-api-panne3.yaml" ./carnet-api.yaml
kubectl replace --force -f carnet-api.yaml >/dev/null
kubectl wait --for=condition=Ready pod/carnet-api --timeout=120s >/dev/null || erreur "le pod carnet-api n'est pas prêt"
echo "carnet-api.yaml recréé, au début de la panne 3"
echo "Commencez par : ./ecritures-concurrentes.sh 20"
