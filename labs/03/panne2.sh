# Chapitre 3 · panne 2 : Carnet 0.9, une image construite en un seul stage
source "$LAB/lab.sh"
registre_login
construire_carnet "$REGISTRE/carnet/carnet-api:0.9" 0.9 "$LAB/Dockerfile.0.9"
docker push -q "$REGISTRE/carnet/carnet-api:0.9" >/dev/null || erreur "échec du push de carnet-api:0.9"
kubectl create secret docker-registry regcred --docker-server="$REGISTRE" \
  --docker-username="$REGISTRE_UTILISATEUR" --docker-password="$REGISTRE_MDP" >/dev/null
retirer_des_nodes "$REGISTRE/carnet/carnet-api:0.9"
kubectl run carnet-api --image="$REGISTRE/carnet/carnet-api:0.9" \
  --overrides='{"spec":{"imagePullSecrets":[{"name":"regcred"}]}}' >/dev/null
echo "Pod carnet-api créé avec l'image $REGISTRE/carnet/carnet-api:0.9"
echo "Commencez par : kubectl get pod carnet-api -w"
