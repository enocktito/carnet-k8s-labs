# Fonctions des scripts du chapitre 5 : un tunnel vers le pod carnet-api.
PORT_TUNNEL=18080
ouvrir_tunnel() {
  kubectl port-forward -n ch05 pod/carnet-api "$PORT_TUNNEL:8080" >/dev/null 2>&1 &
  TUNNEL=$!
  trap 'kill $TUNNEL 2>/dev/null' EXIT
  for _ in $(seq 1 20); do
    curl -s -o /dev/null "localhost:$PORT_TUNNEL/ready" && return 0
    curl -s -o /dev/null -w '%{http_code}' "localhost:$PORT_TUNNEL/ready" 2>/dev/null | grep -q 503 && return 0
    sleep 0.5
  done
  echo "Carnet ne répond pas : le pod carnet-api tourne-t-il ?" >&2
  exit 1
}
