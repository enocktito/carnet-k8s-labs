# Chapitre 5 · Carnet 1.0 et ses quatre défauts, namespace ch05, metrics-server, pod rapports

# kubelet_seuil_memoire <Mi> : le node passe en MemoryPressure dès que la mémoire
# utilisée grossit de <Mi> par rapport à maintenant. Sans argument : seuil retiré.
kubelet_seuil_memoire() {
  local cfg=/var/lib/kubelet/config.yaml
  docker exec "$NOEUD_CP" sed -i -e '/^  memory.available:/d' \
    -e 's/^evictionPressureTransitionPeriod:.*/evictionPressureTransitionPeriod: 30s/' "$cfg"
  if [ -n "$1" ]; then
    local cap ws seuil
    cap=$(kubectl get node "$NOEUD_CP" -o jsonpath='{.status.capacity.memory}'); cap=${cap%Ki}
    for _ in $(seq 1 30); do
      ws=$(kubectl get --raw "/apis/metrics.k8s.io/v1beta1/nodes/$NOEUD_CP" 2>/dev/null | grep -o '"memory":"[0-9]*Ki"' | grep -o '[0-9][0-9]*')
      [ -n "$ws" ] && break; sleep 5
    done
    [ -n "$ws" ] || erreur "metrics-server ne mesure pas encore le node"
    seuil=$(( (cap - ws) / 1024 - $1 ))
    docker exec "$NOEUD_CP" sed -i "s/^evictionHard:/evictionHard:\n  memory.available: \"${seuil}Mi\"/" "$cfg"
  fi
  docker exec "$NOEUD_CP" systemctl restart kubelet
  sleep 5
  kubectl wait --for=condition=Ready node --all --timeout=120s >/dev/null || erreur "le kubelet ne redémarre pas"
}

# metrics_server : installe metrics-server, qui mesure la consommation des pods (kubectl top).
metrics_server() {
  if ! kubectl get deployment -n kube-system metrics-server >/dev/null 2>&1; then
    info "installation de metrics-server"
    kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml >/dev/null || erreur "échec de l'installation de metrics-server"
    kubectl patch deployment -n kube-system metrics-server --type=json \
      -p '[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]' >/dev/null
  fi
  kubectl rollout status -n kube-system deployment/metrics-server --timeout=180s >/dev/null || erreur "metrics-server ne démarre pas"
}

# export_equipe : 40 000 notes au format de la route d'import.
export_equipe() {
  awk 'BEGIN { printf "["; for (i = 1; i <= 40000; i++) { if (i > 1) printf ","; printf "{\"title\":\"Note équipe %d\",\"body\":\"compte rendu %d\"}", i, i }; print "]" }'
}

cluster_pret 0
scheduler_en_place
kubelet_seuil_memoire ""
metrics_server
construire_carnet carnet-api:1.0 1.0 "" "$LAB/carnet-1.0"
kind load docker-image carnet-api:1.0 --name "$CLUSTER" >/dev/null 2>&1 || erreur "échec du chargement de carnet-api:1.0 dans le cluster"
namespace_neuf autres >/dev/null
kubectl apply -f "$LAB/rapports.yaml" >/dev/null
namespace_neuf ch05
kubectl config set-context --current --namespace=ch05 >/dev/null
cp "$LAB/carnet-api.yaml" ./carnet-api.yaml
cp "$LAB/recherches.sh" "$LAB/ecritures-concurrentes.sh" "$LAB/import.sh" .
export_equipe > export-equipe.json
kubectl apply -f carnet-api.yaml
kubectl wait --for=condition=Ready pod/carnet-api --timeout=120s >/dev/null || erreur "le pod carnet-api n'est pas prêt"
kubectl wait -n autres --for=condition=Ready pod/rapports --timeout=120s >/dev/null || erreur "le pod rapports n'est pas prêt"
sleep 20   # laisse rapports remplir sa mémoire et metrics-server mesurer
# Le node passe en MemoryPressure quand Carnet et rapports grossissent de 900 Mi ensemble.
kubelet_seuil_memoire 900
