# Chapitre 3 · panne 3 : le registry privé demande un mot de passe
source "$LAB/lab.sh"
kubectl delete pod carnet-api --ignore-not-found >/dev/null
construire_carnet "$REGISTRE/carnet/carnet-api:1.0.1" 1.0.1 "" "$LAB/carnet-1.0.1"
docker logout "$REGISTRE" >/dev/null 2>&1 || true
cp "$LAB/carnet-api-panne3.yaml" ./carnet-api.yaml
echo "Image $REGISTRE/carnet/carnet-api:1.0.1 construite sur votre machine. Fichier déposé : carnet-api.yaml"
echo "Commencez par : docker login $REGISTRE -u $REGISTRE_UTILISATEUR   (mot de passe : $REGISTRE_MDP)"
