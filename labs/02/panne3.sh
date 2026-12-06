# Chapitre 2 · panne 3 : dépose carnet-api.yaml avec la variable LOG_LEVEL
cp "$LAB/carnet-api-panne3.yaml" ./carnet-api.yaml
echo "Fichier mis à jour : carnet-api.yaml (variable LOG_LEVEL ajoutée)"
echo "Commencez par : k apply -f carnet-api.yaml"
