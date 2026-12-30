# Chapitre 6 · panne 4 : un CronJob de réindexation, toutes les minutes
cluster_pret 2
scheduler_en_place
construire_carnet carnet-api:2.0 2.0 "" "$LAB/carnet-2.0"
kind load docker-image carnet-api:2.0 --name "$CLUSTER" >/dev/null 2>&1 || erreur "échec du chargement de carnet-api:2.0 dans le cluster"
kubectl get namespace ch06 >/dev/null 2>&1 || kubectl create namespace ch06
kubectl config set-context --current --namespace=ch06 >/dev/null
kubectl delete cronjob carnet-reindex --ignore-not-found >/dev/null
kubectl apply -f "$LAB/carnet-reindex.yaml"
cp "$LAB/carnet-reindex.yaml" ./carnet-reindex.yaml
echo "Fichier créé : carnet-reindex.yaml"
echo "Attendez 5 minutes, puis : kubectl get jobs"
