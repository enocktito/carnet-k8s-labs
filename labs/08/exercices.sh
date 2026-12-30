# Chapitre 8 · exercices : Deployments web et api dans ex08, Service api en panne, Gateway ouverte à ex08
source "$LAB/entree.sh"
cluster_pret 2 entree
scheduler_en_place
image_carnet 1.0
entree_du_cluster >/dev/null
namespace_neuf ex08 >/dev/null
echo "namespace/ex08 created"
kubectl apply -n ex08 -f "$LAB/ex-web.yaml" >/dev/null; echo "deployment.apps/web created  (port 8080)"
kubectl apply -n ex08 -f "$LAB/ex-api.yaml" >/dev/null
echo "deployment.apps/api created"
echo "service/api created          (en panne)"
kubectl apply -f "$LAB/passerelle.yaml" >/dev/null
kubectl label namespace ex08 passerelle-publique=oui >/dev/null
echo "→ Gateway publique (passerelles) accepte ex08"
kubectl config set-context --current --namespace=ex08 >/dev/null
