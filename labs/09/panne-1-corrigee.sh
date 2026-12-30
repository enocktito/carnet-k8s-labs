# (fonction partagée) : applique la correction de la panne 1 et recharge les notes
corriger_panne1() {
  cp "$LAB/redis.yaml" ./redis.yaml
  cp "$LAB/redis-donnees.yaml" ./redis-donnees.yaml
  kubectl apply -f redis-donnees.yaml -f redis.yaml >/dev/null
  kubectl rollout status deployment/redis --timeout=120s >/dev/null || erreur "Redis n'est pas prêt"
  ./importer-notes.sh >/dev/null
}
