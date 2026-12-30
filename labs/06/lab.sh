# Chapitre 6 · deux workers, namespace ch06, Carnet 1.0 en pod seul sur kind-worker
cluster_pret 2
scheduler_en_place
image_carnet 1.0
construire_carnet carnet-api:2.0 2.0 "" "$LAB/carnet-2.0"
kind load docker-image carnet-api:2.0 --name "$CLUSTER" >/dev/null 2>&1 || erreur "échec du chargement de carnet-api:2.0 dans le cluster"
kubectl uncordon "${CLUSTER}-worker" >/dev/null
namespace_neuf ch06
kubectl config set-context --current --namespace=ch06 >/dev/null
kubectl apply -f "$LAB/carnet-api-pod.yaml"
kubectl wait --for=condition=Ready pod/carnet-api --timeout=120s >/dev/null || erreur "le pod carnet-api n'est pas prêt"
