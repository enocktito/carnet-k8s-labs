# Chapitre 8 · panne 2 : le Service carnet-api est corrigé, il reste à exposer le frontal
source "$LAB/lab.sh" >/dev/null
cp "$LAB/carnet-api-svc.yaml" ./carnet-api-svc.yaml
kubectl apply -f carnet-api-svc.yaml >/dev/null
echo "Fichiers créés : carnet-api-svc.yaml (corrigé), carnet-route.yaml, passerelle.yaml"
echo "Commencez par : kubectl expose deployment carnet-web --port=80"
