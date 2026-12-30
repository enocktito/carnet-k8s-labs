# Chapitre 6 · panne 2 : le Deployment de la panne 1 tourne, carnet-api.yaml change ses labels
source "$LAB/lab.sh"
kubectl delete pod carnet-api --wait=true >/dev/null
kubectl apply -f "$LAB/carnet-api-deploy.yaml"
kubectl rollout status deployment/carnet-api --timeout=120s >/dev/null
cp "$LAB/carnet-api-panne2.yaml" ./carnet-api.yaml
echo "Fichier créé : carnet-api.yaml"
echo "Commencez par : kubectl apply -f carnet-api.yaml"
