# Chapitre 9 · exercices : pod web, PVC donnees en panne (et son pod rapport), dossier /srv/log sur kind-worker
cluster_pret 2
scheduler_en_place
namespace_neuf ex09 >/dev/null
echo "namespace/ex09 created"
kubectl run web -n ex09 --image=nginx:1.26-alpine >/dev/null; echo "pod/web created"
kubectl apply -n ex09 -f "$LAB/ex-donnees.yaml" >/dev/null
echo "persistentvolumeclaim/donnees created   (en panne)"
echo "pod/rapport created                     (utilise donnees)"
kubectl delete pv pv-log --ignore-not-found >/dev/null
docker exec "${CLUSTER}-worker" mkdir -p /srv/log
echo "folder /srv/log created on node ${CLUSTER}-worker"
kubectl config set-context --current --namespace=ex09 >/dev/null
