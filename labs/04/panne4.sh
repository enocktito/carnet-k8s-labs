# Chapitre 4 · panne 4 : le token d'import vient d'un Secret écrit à la main
source "$LAB/lab.sh" >/dev/null
cp "$LAB/carnet-api-panne4.yaml" ./carnet-api.yaml
cp "$LAB/carnet-secret-panne4.yaml" ./carnet-secret.yaml
kubectl create configmap carnet-config --from-literal=PAGE_SIZE=50 --from-file=carnet.yaml
kubectl apply -f carnet-secret.yaml
kubectl apply -f carnet-api.yaml
kubectl wait --for=condition=Ready pod/carnet-api --timeout=120s >/dev/null || erreur "le pod carnet-api n'est pas prêt"
echo "Fichiers créés : carnet-api.yaml, carnet-secret.yaml"
echo "Dans un autre terminal : kubectl port-forward pod/carnet-api 8080:8080"
