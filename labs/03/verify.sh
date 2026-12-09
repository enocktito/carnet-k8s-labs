# Chapitre 3 · contrôles après les pannes 1 à 4
taille=$(docker image inspect --format '{{.Size}}' localhost:5001/carnet/carnet-api:1.0 2>/dev/null || echo 0)
type=$(kubectl get secret -n ch03 regcred -o jsonpath='{.type}' 2>/dev/null)
tag=$(kubectl get pod -n ch03 carnet-api -o jsonpath='{.spec.containers[0].image}' 2>/dev/null)
titre=$(kubectl exec -n ch03 carnet-api -- wget -qO- localhost:8080/notes/31 2>/dev/null)
verifier "l'image localhost:5001/carnet/carnet-api:1.0 pèse moins de 50 Mo"  test "$taille" -gt 0 -a "$taille" -lt 50000000
verifier "le secret regcred existe dans ch03"                                 egal "$type" kubernetes.io/dockerconfigjson
verifier "le pod carnet-api tourne dans ch03"                                 pod_running ch03 carnet-api
verifier "il utilise un nouveau tag, pas 1.0.1"                               test -n "$tag" -a "${tag##*:}" != 1.0.1
verifier "le titre de la note 31 est entier (Idées)"                          egal "$(echo "$titre" | sed 's/.*"title":"\([^"]*\)".*/\1/')" "Idées"
