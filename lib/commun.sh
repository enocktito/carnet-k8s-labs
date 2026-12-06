# Fonctions partagées par les scénarios des labs. Chargé par setup.sh.

CLUSTER=kind
NOEUD_CP="${CLUSTER}-control-plane"
KIND_IMAGE="${KIND_IMAGE:-kindest/node:v1.37.0}"
RACINE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

info()   { printf '\033[2m# %s\033[0m\n' "$*" >&2; }
erreur() { printf '\033[31mErreur : %s\033[0m\n' "$*" >&2; exit 1; }

verifier_outils() {
  local manque=""
  for outil in docker kind kubectl; do
    command -v "$outil" >/dev/null 2>&1 || manque="$manque $outil"
  done
  [ -z "$manque" ] || erreur "outil(s) introuvable(s) :$manque. Voir le README."
  docker info >/dev/null 2>&1 || erreur "Docker ne répond pas. Démarrez Docker puis relancez."
}

# Les hôtes encore en cgroup v1 (vieux Linux, certains WSL) doivent
# autoriser le kubelet à y tourner.
patch_cgroup_v1() {
  if [ "$(stat -fc %T /sys/fs/cgroup 2>/dev/null)" != "cgroup2fs" ] && [ "$(uname)" = "Linux" ]; then
    cat <<'EOF'
  kubeadmConfigPatches:
  - |
    kind: KubeletConfiguration
    failCgroupV1: false
EOF
  fi
}

# cluster_pret [nombre de workers] : crée le cluster s'il n'existe pas,
# le redémarre s'il est arrêté, et règle kubectl dessus.
cluster_pret() {
  local workers="${1:-0}"
  if kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
    local actuels
    actuels=$(docker ps -a --filter "label=io.x-k8s.kind.cluster=$CLUSTER" --filter "label=io.x-k8s.kind.role=worker" -q | wc -l)
    if [ "$actuels" -ne "$workers" ]; then
      info "le lab demande $workers worker(s), le cluster en a $actuels : on le recrée"
      kind delete cluster --name "$CLUSTER" >/dev/null
    fi
  fi
  if ! kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
    {
      echo "kind: Cluster"
      echo "apiVersion: kind.x-k8s.io/v1alpha4"
      echo "nodes:"
      echo "- role: control-plane"
      patch_cgroup_v1
      for _ in $(seq 1 "$workers"); do
        echo "- role: worker"
        patch_cgroup_v1
      done
    } > "$RACINE/.kind-config.yaml"
    kind create cluster --name "$CLUSTER" --image "$KIND_IMAGE" --config "$RACINE/.kind-config.yaml" || erreur "kind n'a pas pu créer le cluster"
  else
    local arretes
    arretes=$(docker ps -a --filter "label=io.x-k8s.kind.cluster=$CLUSTER" --filter status=exited --format '{{.Names}}')
    if [ -n "$arretes" ]; then
      info "nœuds arrêtés, on les redémarre : $arretes"
      docker start $arretes >/dev/null
    fi
    kubectl config use-context "kind-$CLUSTER" >/dev/null
  fi
  kubectl wait --for=condition=Ready node --all --timeout=180s >/dev/null || erreur "les nœuds ne sont pas prêts"
}

# image_carnet <version> : construit carnet-api:<version> depuis carnet/
# et la copie sur les nœuds du cluster.
image_carnet() {
  local v="$1"
  info "construction de carnet-api:$v"
  docker build -q --build-arg VERSION="$v" -t "carnet-api:$v" "$RACINE/carnet" >/dev/null || erreur "échec de la construction de carnet-api:$v"
  kind load docker-image "carnet-api:$v" --name "$CLUSTER" >/dev/null 2>&1 || erreur "échec du chargement de carnet-api:$v dans le cluster"
}

# namespace_neuf <nom> : repart d'un namespace vide.
namespace_neuf() {
  if kubectl get namespace "$1" >/dev/null 2>&1; then
    info "le namespace $1 existe déjà : on le supprime pour repartir de zéro"
    kubectl delete namespace "$1" --wait=true >/dev/null
  fi
  kubectl create namespace "$1"
}

# Remet le scheduler en place s'il a été retiré (scénario du chapitre 1).
scheduler_en_place() {
  docker exec "$NOEUD_CP" sh -c '
    if [ ! -f /etc/kubernetes/manifests/kube-scheduler.yaml ] && [ -f /etc/kubernetes/kube-scheduler.yaml ]; then
      mv /etc/kubernetes/kube-scheduler.yaml /etc/kubernetes/manifests/
    fi'
}
