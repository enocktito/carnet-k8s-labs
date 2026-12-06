# Chapitre 1 · panne 4 : le manifeste du scheduler a été sorti de son dossier
docker exec "$NOEUD_CP" mv /etc/kubernetes/manifests/kube-scheduler.yaml /etc/kubernetes/
echo "Maintenance terminée (enfin, presque)."
echo "Commencez par : kubectl run carnet-api-2 --image=carnet-api:1.0"
