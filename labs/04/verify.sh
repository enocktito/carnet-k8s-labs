# Chapitre 4 · contrôles après les pannes 1 à 4
args=$(kubectl get pod -n ch04 carnet-api -o jsonpath='{.spec.containers[0].args}' 2>/dev/null)
cmd=$(kubectl get pod -n ch04 carnet-api -o jsonpath='{.spec.containers[0].command}' 2>/dev/null)
taille=$(kubectl exec -n ch04 carnet-api -- printenv PAGE_SIZE 2>/dev/null)
tok=$(kubectl get secret -n ch04 carnet-secret -o jsonpath='{.data.API_TOKEN}' 2>/dev/null | base64 -d 2>/dev/null)
verifier "le pod carnet-api tourne dans ch04"                pod_running ch04 carnet-api
verifier "l'option passe par args, sans command"             test "$args" = '["--log-format","json"]' -a -z "$cmd"
verifier "la ConfigMap carnet-config est dans ch04"          kubectl get configmap -n ch04 carnet-config
verifier "aucune ConfigMap carnet-config dans default"       test -z "$(kubectl get configmap -n default carnet-config -o name 2>/dev/null)"
verifier "Carnet voit PAGE_SIZE=50"                          egal "$taille" 50
verifier "le fichier /etc/carnet/carnet.yaml est monté"      kubectl exec -n ch04 carnet-api -- test -f /etc/carnet/carnet.yaml
verifier "le token du Secret n'a pas de retour à la ligne"   egal "$tok" t0k3n-imp0rt
verifier "l'import est accepté avec le token"                kubectl exec -n ch04 carnet-api -- wget -q -O /dev/null --header 'Authorization: Bearer t0k3n-imp0rt' --post-data '[]' localhost:8080/import
