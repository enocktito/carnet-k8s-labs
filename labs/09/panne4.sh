# Chapitre 9 · panne 4 : le PVC de Redis a été supprimé puis recréé
source "$LAB/lab.sh" >/dev/null
source "$LAB/panne-1-corrigee.sh"; corriger_panne1
cp "$LAB/carnet-api.yaml" ./carnet-api.yaml
kubectl apply -f carnet-api.yaml >/dev/null
kubectl rollout status deployment/carnet-api --timeout=180s >/dev/null
kubectl scale deploy redis --replicas=0 >/dev/null
kubectl wait --for=delete pod -l app=redis --timeout=120s >/dev/null 2>&1 || true
kubectl delete pvc redis-donnees >/dev/null
kubectl apply -f redis-donnees.yaml >/dev/null
kubectl scale deploy redis --replicas=1 >/dev/null
kubectl rollout status deployment/redis --timeout=120s >/dev/null
echo "Un collègue a supprimé puis recréé le PVC redis-donnees."
echo "Commencez par : kubectl exec deploy/carnet-api -- wget -qO- localhost:8080/notes/count"
