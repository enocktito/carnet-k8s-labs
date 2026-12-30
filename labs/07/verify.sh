# Chapitre 7 · contrôles après les pannes 1 à 4
API=$(kubectl get pod -n ch07 carnet-api -o jsonpath='{.status.podIP}' 2>/dev/null)
joint() {  # joint <namespace> <pod> <chemin>
  kubectl exec -n "$1" "$2" -- wget -qO- -T 3 "$API:8080$3"
}
bloque() { ! joint "$@"; }
derniere=$(kubectl logs -n ch07 carnet-api 2>/dev/null | grep import | tail -1)
verifier "carnet-web lit les notes"                           joint ch07 carnet-web /notes/12
verifier "client (namespace autre) est bloqué"                bloque autre client /notes/12
verifier "prometheus (supervision) lit les métriques"         joint supervision prometheus /metrics
verifier "test-temporaire (supervision) est bloqué"           bloque supervision test-temporaire /notes/12
verifier "carnet-api résout les noms du cluster"              kubectl exec -n ch07 carnet-api -- nslookup -timeout=2 kubernetes.default.svc.cluster.local
verifier "le dernier import distant de Carnet a réussi"       grep -q "^import: " <<<"$derniere"
