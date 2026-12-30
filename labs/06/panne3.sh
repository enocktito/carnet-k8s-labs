# Chapitre 6 · panne 3 : Deployment en 1.0 avec le label composant, prêt pour la 2.0
source "$LAB/lab.sh"
kubectl delete pod carnet-api --wait=true >/dev/null
kubectl apply -f "$LAB/carnet-api-deploy.yaml" >/dev/null
kubectl rollout status deployment/carnet-api --timeout=120s >/dev/null
kubectl apply -f "$LAB/carnet-api-panne3.yaml"
kubectl rollout status deployment/carnet-api --timeout=120s >/dev/null
cp "$LAB/carnet-api-panne3.yaml" ./carnet-api.yaml
echo "Fichier créé : carnet-api.yaml"
echo "Commencez par : kubectl set image deployment/carnet-api api=carnet-api:2.0"
