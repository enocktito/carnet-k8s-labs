# Chapitre 9 · Redis sans volume et Carnet 2.0 dans ch09, Redis de recette (classe rapide) dans ch09-recette
cluster_pret 2
scheduler_en_place
construire_carnet carnet-api:2.0 2.0 "" "$RACINE/labs/06/carnet-2.0"
kind load docker-image carnet-api:2.0 --name "$CLUSTER" >/dev/null 2>&1 || erreur "échec du chargement de carnet-api:2.0 dans le cluster"
namespace_neuf ch09
namespace_neuf ch09-recette
# Les volumes « Retain » des essais précédents ne servent plus.
for pv in $(kubectl get pv -o jsonpath='{range .items[?(@.spec.storageClassName=="standard-conserve")]}{.metadata.name}{" "}{end}'); do
  kubectl delete pv "$pv" --wait=false >/dev/null
done
kubectl apply -n ch09 -f "$LAB/redis-panne1.yaml"
kubectl apply -n ch09 -f "$LAB/socle.yaml"
kubectl apply -n ch09 -f "$LAB/carnet-api-panne3.yaml"
kubectl apply -f "$LAB/storageclass.yaml"
kubectl apply -n ch09-recette -f "$LAB/redis-donnees-recette.yaml" -f "$LAB/redis.yaml" >/dev/null
kubectl config set-context --current --namespace=ch09 >/dev/null
kubectl rollout status deployment/redis --timeout=120s >/dev/null || erreur "Redis n'est pas prêt"
kubectl rollout status deployment/carnet-api --timeout=180s >/dev/null || erreur "carnet-api n'est pas prêt"
kubectl rollout status deployment/carnet-web --timeout=120s >/dev/null || erreur "carnet-web n'est pas prêt"
cp "$LAB/importer-notes.sh" ./importer-notes.sh
cp "$LAB/redis-panne1.yaml" ./redis.yaml
cp "$LAB/carnet-api-panne3.yaml" ./carnet-api.yaml
mkdir -p recette && cp "$LAB/redis-donnees-recette.yaml" recette/redis-donnees.yaml && cp "$LAB/redis.yaml" recette/redis.yaml
./importer-notes.sh >/dev/null
echo "40 000 notes importées"
echo "Fichiers créés : redis.yaml, carnet-api.yaml, importer-notes.sh, recette/redis-donnees.yaml, recette/redis.yaml"
