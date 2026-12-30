# Chapitre 8 · Carnet en Deployments dans ch08, Traefik, Gateway publique ; fichiers de la panne 1
source "$LAB/entree.sh"
cluster_pret 2 entree
scheduler_en_place
construire_carnet carnet-api:2.0 2.0 "" "$RACINE/labs/06/carnet-2.0"
kind load docker-image carnet-api:2.0 --name "$CLUSTER" >/dev/null 2>&1 || erreur "échec du chargement de carnet-api:2.0 dans le cluster"
entree_du_cluster
kubectl apply -f "$LAB/passerelle-panne4.yaml"
namespace_neuf ch08
kubectl apply -n ch08 -f "$LAB/carnet.yaml" | grep deployment
kubectl config set-context --current --namespace=ch08 >/dev/null
kubectl rollout status deployment/carnet-api --timeout=180s >/dev/null || erreur "carnet-api n'est pas prêt"
kubectl rollout status deployment/carnet-web --timeout=180s >/dev/null || erreur "carnet-web n'est pas prêt"
cp "$LAB/carnet-api-svc-panne1.yaml" ./carnet-api-svc.yaml
cp "$LAB/passerelle-panne4.yaml" ./passerelle.yaml
cp "$LAB/carnet-route.yaml" ./carnet-route.yaml
echo "Fichiers créés : carnet-api-svc.yaml, carnet-route.yaml, passerelle.yaml"
