# Chapitre 1 · panne 2 : le contexte kubectl n'a pas de namespace
kubectl config set-context --current --namespace= >/dev/null
echo "Le contexte kind-kind n'a plus de namespace par défaut."
echo "Commencez par : kubectl get pods"
