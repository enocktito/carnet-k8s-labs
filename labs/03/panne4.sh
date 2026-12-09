# Chapitre 3 · panne 4 : le correctif est publié sous un tag déjà utilisé
source "$LAB/lab.sh"
registre_login
construire_carnet "$REGISTRE/carnet/carnet-api:1.0.1" 1.0.1 "" "$LAB/carnet-1.0.1"
docker push -q "$REGISTRE/carnet/carnet-api:1.0.1" >/dev/null || erreur "échec du push de carnet-api:1.0.1"
kubectl create secret docker-registry regcred --docker-server="$REGISTRE" \
  --docker-username="$REGISTRE_UTILISATEUR" --docker-password="$REGISTRE_MDP" >/dev/null
cp "$LAB/carnet-api-panne4.yaml" ./carnet-api.yaml
kubectl apply -f carnet-api.yaml >/dev/null
kubectl wait --for=condition=Ready pod/carnet-api --timeout=120s >/dev/null || erreur "le pod carnet-api ne démarre pas"
construire_carnet "$REGISTRE/carnet/carnet-api:1.0.1" 1.0.1 "" "$LAB/carnet-1.0.1" "$LAB/correctif-titres"
echo "Pod carnet-api en marche avec $REGISTRE/carnet/carnet-api:1.0.1."
echo "Le correctif des titres est construit sur votre machine, sous le même tag 1.0.1."
echo "Commencez par : docker push $REGISTRE/carnet/carnet-api:1.0.1"
