# Chapitre 7 · panne 3 : les politiques telles qu'au début de la panne 3
source "$LAB/lab.sh" >/dev/null
kubectl apply -f "$LAB/api-depuis-web-panne3.yaml" >/dev/null
cp "$LAB/api-depuis-web-panne3.yaml" ./api-depuis-web.yaml
cp "$LAB/sorties-carnet-panne3.yaml" ./sorties-carnet.yaml
echo "Fichiers créés : api-depuis-web.yaml, sorties-carnet.yaml"
echo "Commencez par : kubectl apply -f sorties-carnet.yaml"
