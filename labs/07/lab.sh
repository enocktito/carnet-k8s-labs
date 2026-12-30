# Chapitre 7 · deux workers, Carnet et son frontal dans ch07, pods des autres équipes, serveur d'exports

# certificat_exports <dossier> : certificat auto-signé du serveur d'exports.
certificat_exports() {
  docker run --rm -v "$1:/out" golang:1.25 openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
    -subj "/CN=exports.exemple.fr" -addext "subjectAltName=DNS:exports.exemple.fr" \
    -keyout /out/tls.key -out /out/tls.crt >/dev/null 2>&1 || erreur "échec de la création du certificat"
}

# dns_exports <ip> : CoreDNS répond exports.exemple.fr -> <ip>.
dns_exports() {
  local corefile
  corefile=$(kubectl get configmap -n kube-system coredns -o jsonpath='{.data.Corefile}')
  if grep -q "exports.exemple.fr" <<<"$corefile"; then
    corefile=$(sed "s/^\( *\)[0-9.]* exports.exemple.fr$/\1$1 exports.exemple.fr/" <<<"$corefile")
  else
    corefile=$(sed "s/^\( *\)ready$/\1ready\n\1hosts {\n\1    $1 exports.exemple.fr\n\1    fallthrough\n\1}/" <<<"$corefile")
  fi
  kubectl create configmap -n kube-system coredns --from-literal=Corefile="$corefile" \
    --dry-run=client -o yaml | kubectl apply -f - >/dev/null 2>&1
  kubectl rollout restart -n kube-system deployment/coredns >/dev/null
  kubectl rollout status -n kube-system deployment/coredns --timeout=120s >/dev/null
}

cluster_pret 2
scheduler_en_place
image_carnet 1.0
for ns in ch07 autre supervision exports; do namespace_neuf "$ns"; done
tls=$(mktemp -d); certificat_exports "$tls"
kubectl create secret tls -n exports exports-tls --cert="$tls/tls.crt" --key="$tls/tls.key" >/dev/null
kubectl create configmap -n ch07 exports-ca --from-file=ca.crt="$tls/tls.crt" >/dev/null
rm -rf "$tls"
kubectl apply -f "$LAB/exports.yaml" >/dev/null
dns_exports "$(kubectl get service -n exports exports -o jsonpath='{.spec.clusterIP}')"
kubectl apply -f "$LAB/pods.yaml"
kubectl config set-context --current --namespace=ch07 >/dev/null
kubectl wait --for=condition=Ready pod --all -n ch07 --timeout=180s >/dev/null || erreur "les pods de ch07 ne sont pas prêts"
for ns in autre supervision exports; do
  kubectl wait --for=condition=Ready pod --all -n "$ns" --timeout=180s >/dev/null || erreur "les pods de $ns ne sont pas prêts"
done
cp "$LAB/api-depuis-web-panne1.yaml" ./api-depuis-web.yaml
echo "Fichier créé : api-depuis-web.yaml"
