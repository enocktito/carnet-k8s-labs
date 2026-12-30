# Chapitre 8 · panne 3 : les deux Services sont corrigés, il reste à créer l'Ingress
source "$LAB/lab.sh" >/dev/null
cp "$LAB/carnet-api-svc.yaml" ./carnet-api-svc.yaml
cp "$LAB/carnet-web-svc.yaml" ./carnet-web-svc.yaml
kubectl apply -f carnet-api-svc.yaml -f carnet-web-svc.yaml >/dev/null
echo "Fichiers créés : carnet-api-svc.yaml, carnet-web-svc.yaml, carnet-route.yaml, passerelle.yaml"
echo "Commencez par : kubectl create ingress carnet --rule=\"carnet.exemple.fr/*=carnet-web:80\" --rule=\"carnet.exemple.fr/notes*=carnet-api:80\""
