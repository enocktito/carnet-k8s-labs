# Chapitre 4 · namespace ch04, choisi comme namespace par défaut du contexte
cluster_pret 0
scheduler_en_place
image_carnet 1.0
namespace_neuf ch04
kubectl config set-context --current --namespace=ch04
cp "$LAB/carnet-api-panne1.yaml" ./carnet-api.yaml
cp "$LAB/carnet.yaml" "$LAB/export.json" .
echo "Fichiers créés : carnet-api.yaml, carnet.yaml, export.json"
