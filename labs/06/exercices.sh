# Chapitre 6 · exercices : namespace ex06, choisi comme namespace par défaut
cluster_pret 2
scheduler_en_place
namespace_neuf ex06
kubectl config set-context --current --namespace=ex06 >/dev/null
echo 'Context "kind-kind" modified.   (namespace par défaut : ex06)'
