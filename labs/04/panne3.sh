# Chapitre 4 · panne 3 : Carnet tourne avec PAGE_SIZE=20, venu de la ConfigMap
source "$LAB/lab.sh" >/dev/null
cp "$LAB/carnet-api-panne2.yaml" ./carnet-api.yaml
kubectl create configmap carnet-config --from-literal=PAGE_SIZE=20 --from-file=carnet.yaml
kubectl apply -f carnet-api.yaml
kubectl wait --for=condition=Ready pod/carnet-api --timeout=120s >/dev/null || erreur "le pod carnet-api n'est pas prêt"
echo "Commencez par : kubectl patch configmap carnet-config -p '{\"data\":{\"PAGE_SIZE\":\"50\"}}'"
