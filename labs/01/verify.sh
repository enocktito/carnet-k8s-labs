# Chapitre 1 · contrôles après les pannes 1 à 4
verifier "le cluster répond"                       kubectl get --raw /readyz
verifier "le contexte a ch01 pour namespace"       egal "$(kubectl config view --minify -o jsonpath='{..namespace}')" ch01
verifier "le pod carnet-api-test tourne dans ch01" pod_running ch01 carnet-api-test
verifier "le pod carnet-api-2 tourne dans ch01"    pod_running ch01 carnet-api-2
verifier "le scheduler tourne"                     pod_running kube-system "kube-scheduler-$NOEUD_CP"
