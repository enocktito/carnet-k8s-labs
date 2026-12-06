# Chapitre 2 · contrôles après les pannes 1 à 4
img=$(kubectl get pod -n ch02 carnet-api -o jsonpath='{.spec.containers[0].image}' 2>/dev/null)
env=$(kubectl get pod -n ch02 carnet-api -o jsonpath='{.spec.containers[0].env[?(@.name=="LOG_LEVEL")].value}' 2>/dev/null)
port=$(kubectl get pod -n ch02 carnet-api -o jsonpath='{.spec.containers[0].ports[0].containerPort}' 2>/dev/null)
verifier "le pod carnet-api tourne dans ch02"       pod_running ch02 carnet-api
verifier "il utilise l'image carnet-api:1.0"         egal "$img" carnet-api:1.0
verifier "la variable LOG_LEVEL vaut debug"          egal "$env" debug
verifier "le port 8080 est déclaré"                  egal "$port" 8080
verifier "Carnet répond dans le pod"                 kubectl exec -n ch02 carnet-api -- wget -qO- localhost:8080/notes/12
