# Chapitre 4 · exercices : namespace ex04 avec deux pods app=web, choisi comme namespace par défaut
cluster_pret 0
scheduler_en_place
namespace_neuf ex04
kubectl config set-context --current --namespace=ex04 >/dev/null
for p in web-1 web-2; do
  kubectl run "$p" --image=busybox:1.36 --labels=app=web --command -- sleep 3600 >/dev/null
  echo "pod/$p created            (label app=web)"
done
