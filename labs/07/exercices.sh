# Chapitre 7 · exercices : pod web dans default, pods front, back et db dans ex07
cluster_pret 2
scheduler_en_place
namespace_neuf ex07 >/dev/null
echo "namespace/ex07 created"
kubectl delete pod web -n default --ignore-not-found >/dev/null
kubectl run web -n default --image=nginx:1.26-alpine >/dev/null; echo "pod/web created              (default)"
kubectl run front -n ex07 --image=busybox:1.36 --labels=role=front --command -- sleep infinity >/dev/null
echo "pod/front created            (ex07, role=front)"
kubectl run back -n ex07 --image=busybox:1.36 --labels=role=back --port=5000 --command -- httpd -f -p 5000 >/dev/null
echo "pod/back created             (ex07, role=back, port 5000)"
kubectl run db -n ex07 --image=busybox:1.36 --labels=role=db --port=5432 --command -- httpd -f -p 5432 >/dev/null
echo "pod/db created               (ex07, role=db, port 5432)"
