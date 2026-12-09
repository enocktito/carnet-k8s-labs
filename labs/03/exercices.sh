# Chapitre 3 · exercices : namespace ex03, dossier ex03/outil, image demo:1.0, pod api en panne
cluster_pret 0
scheduler_en_place
registre_pret
namespace_neuf ex03
kubectl config set-context --current --namespace=ex03
rm -rf ./ex03 && mkdir -p ./ex03 && cp -R "$LAB/exercices/outil" ./ex03/outil
echo "folder ex03/outil ready      (Dockerfile + outil.sh)"
echo "lab123" | docker login "$REGISTRE" -u lab --password-stdin >/dev/null 2>&1 || erreur "connexion au registry impossible"
docker build -q -t "$REGISTRE/demo:1.0" "$LAB/exercices/demo" >/dev/null || erreur "échec de la construction de demo:1.0"
docker push -q "$REGISTRE/demo:1.0" >/dev/null || erreur "échec du push de demo:1.0"
registre_login
echo "image $REGISTRE/demo:1.0 pushed"
kubectl create secret docker-registry api-cred -n ex03 --docker-server="$REGISTRE" \
  --docker-username=lab --docker-password=lab123 >/dev/null
kubectl apply -f "$LAB/exercices/api.yaml" >/dev/null
echo "pod/api created              (ex03, en panne d'image)"
