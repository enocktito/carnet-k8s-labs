# Chapitre 2 · exercices : namespace ex02, choisi comme namespace par défaut
cluster_pret 0
scheduler_en_place
namespace_neuf ex02
kubectl config set-context --current --namespace=ex02 >/dev/null
echo 'Context "kind-kind" modified.   (namespace par défaut : ex02)'
