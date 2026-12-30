# Chapitre 6 · contrôles après les pannes 1 à 4
rep=$(kubectl get deployment -n ch06 carnet-api -o jsonpath='{.spec.replicas}' 2>/dev/null)
prets=$(kubectl get deployment -n ch06 carnet-api -o jsonpath='{.status.readyReplicas}' 2>/dev/null)
indispo=$(kubectl get deployment -n ch06 carnet-api -o jsonpath='{.spec.strategy.rollingUpdate.maxUnavailable}' 2>/dev/null)
nom=$(kubectl get deployment -n ch06 carnet-api -o jsonpath='{.spec.template.spec.containers[0].name}' 2>/dev/null)
img=$(kubectl get deployment -n ch06 carnet-api -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null)
revs=$(kubectl get replicasets -n ch06 -l app=carnet-api -o jsonpath='{range .items[*]}{.spec.template.spec.containers[0].image}{"\n"}{end}' 2>/dev/null)
seul=$(kubectl get pod -n ch06 carnet-api -o name 2>/dev/null)
politique=$(kubectl get cronjob -n ch06 carnet-reindex -o jsonpath='{.spec.concurrencyPolicy}' 2>/dev/null)
verifier "le pod seul carnet-api a été supprimé"            test -z "$seul"
verifier "le Deployment carnet-api a 3 replicas prêts"       egal "$rep/$prets" 3/3
verifier "maxUnavailable vaut 0"                             egal "$indispo" 0
verifier "le container s'appelle api"                        egal "$nom" api
verifier "le Deployment est revenu à carnet-api:1.0"         egal "$img" carnet-api:1.0
verifier "l'historique garde une révision en 2.0"            grep -qx carnet-api:2.0 <<<"$revs"
verifier "le CronJob carnet-reindex a concurrencyPolicy: Forbid"  egal "$politique" Forbid
