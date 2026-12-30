# Chapitre 8 · panne 4 : Services et Ingress corrigés, il reste la HTTPRoute
source "$LAB/lab.sh" >/dev/null
cp "$LAB/carnet-api-svc.yaml" ./carnet-api-svc.yaml
cp "$LAB/carnet-web-svc.yaml" ./carnet-web-svc.yaml
kubectl apply -f carnet-api-svc.yaml -f carnet-web-svc.yaml -f "$LAB/carnet-ingress.yaml" >/dev/null
echo "Fichiers créés : carnet-api-svc.yaml, carnet-web-svc.yaml, carnet-route.yaml, passerelle.yaml"
echo "Commencez par : kubectl apply -f carnet-route.yaml"
