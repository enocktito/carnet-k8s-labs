# Chapitre 4 · panne 2 : le pod lit la ConfigMap carnet-config, en variables et en fichier
source "$LAB/lab.sh"
cp "$LAB/carnet-api-panne2.yaml" ./carnet-api.yaml
echo "carnet-api.yaml lit maintenant la ConfigMap carnet-config"
echo "Commencez par : kubectl create configmap carnet-config -n default --from-literal=PAGE_SIZE=20 --from-file=carnet.yaml"
