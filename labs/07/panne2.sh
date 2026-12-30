# Chapitre 7 · panne 2 : les politiques telles qu'au début de la panne 2
source "$LAB/lab.sh" >/dev/null
sed 's/app: carnet$/app: carnet-api/' "$LAB/api-depuis-web-panne1.yaml" | kubectl apply -f - >/dev/null
cp "$LAB/api-depuis-web-panne2.yaml" ./api-depuis-web.yaml
echo "api-depuis-web.yaml limite maintenant le port"
echo "Commencez par : kubectl apply -f api-depuis-web.yaml"
