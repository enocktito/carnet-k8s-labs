# Chapitre 7 · panne 4 : les politiques telles qu'au début de la panne 4
source "$LAB/lab.sh" >/dev/null
kubectl apply -f "$LAB/sorties-carnet.yaml" >/dev/null
cp "$LAB/sorties-carnet.yaml" ./sorties-carnet.yaml
cp "$LAB/api-depuis-web-panne4.yaml" ./api-depuis-web.yaml
kubectl apply -f api-depuis-web.yaml >/dev/null
echo "Fichiers créés : api-depuis-web.yaml, sorties-carnet.yaml"
echo "La politique api-depuis-web accepte maintenant la supervision."
echo "Commencez par : API=\$(kubectl get pod carnet-api -o jsonpath='{.status.podIP}')"
