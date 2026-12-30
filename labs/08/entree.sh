# (fonctions partagées par le lab et les exercices du chapitre 8) Traefik et la Gateway publique

GATEWAY_API=v1.4.0

# entree_du_cluster : CRD de la Gateway API, Traefik, puis la Gateway publique
# (namespace passerelles) avec son certificat de test pour *.exemple.fr.
entree_du_cluster() {
  kubectl apply --server-side -f "https://github.com/kubernetes-sigs/gateway-api/releases/download/$GATEWAY_API/standard-install.yaml" >/dev/null \
    || erreur "échec de l'installation de la Gateway API"
  kubectl apply -f "$LAB/traefik.yaml" >/dev/null
  kubectl rollout status -n traefik deployment/traefik --timeout=180s >/dev/null || erreur "Traefik ne démarre pas"
  echo "deployment.apps/traefik ready (namespace traefik)"
  if ! kubectl get secret -n passerelles exemple-tls >/dev/null 2>&1; then
    kubectl create namespace passerelles >/dev/null 2>&1 || true
    local tls; tls=$(mktemp -d)
    docker run --rm -v "$tls:/out" golang:1.25 openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
      -subj "/CN=*.exemple.fr" -addext "subjectAltName=DNS:*.exemple.fr" \
      -keyout /out/tls.key -out /out/tls.crt >/dev/null 2>&1 || erreur "échec de la création du certificat"
    kubectl create secret tls -n passerelles exemple-tls --cert="$tls/tls.crt" --key="$tls/tls.key" >/dev/null
    rm -rf "$tls"
  fi
}
