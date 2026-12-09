# Chapitre 3 · panne 1 : l'image construite n'existe que sur votre machine
source "$LAB/lab.sh"
kubectl delete pod carnet-api --ignore-not-found >/dev/null
retirer_des_nodes docker.io/library/carnet-api:1.0
construire_carnet carnet-api:1.0 1.0 ""
cp "$LAB/carnet-api-panne1.yaml" ./carnet-api.yaml
echo "Image carnet-api:1.0 construite sur votre machine. Fichier déposé : carnet-api.yaml"
echo "Commencez par : kubectl run carnet-api --image=carnet-api:1.0"
