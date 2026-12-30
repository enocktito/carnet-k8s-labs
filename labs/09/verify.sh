# Chapitre 9 · contrôles après les pannes 1 à 4
compte() { kubectl exec -n ch09 deploy/carnet-api -- wget -qO- -T 5 localhost:8080/notes/count 2>/dev/null; }
prets() { kubectl get pods -n ch09 -l app=carnet-api -o jsonpath='{range .items[*]}{.status.conditions[?(@.type=="Ready")].status}{" "}{end}'; }
verifier "Redis monte le PVC redis-donnees sur /data"        egal "$(kubectl get deploy -n ch09 redis -o jsonpath='{.spec.template.spec.volumes[0].persistentVolumeClaim.claimName}')" redis-donnees
verifier "le PVC redis-donnees est Bound (standard-conserve)" egal "$(kubectl get pvc -n ch09 redis-donnees -o jsonpath='{.status.phase} {.spec.storageClassName}')" "Bound standard-conserve"
verifier "le PVC de recette est Bound"                       egal "$(kubectl get pvc -n ch09-recette redis-donnees -o jsonpath='{.status.phase}')" Bound
verifier "Carnet compte 40 000 notes"                        egal "$(compte)" '{"count":40000}'
kubectl delete pod -n ch09 -l app=redis --wait=true >/dev/null 2>&1
kubectl rollout status -n ch09 deployment/redis --timeout=120s >/dev/null 2>&1; sleep 3
verifier "après la suppression du pod de Redis, toujours 40 000 notes" egal "$(compte)" '{"count":40000}'
verifier "la ReadinessProbe de carnet-api vise /ready"       egal "$(kubectl get deploy -n ch09 carnet-api -o jsonpath='{.spec.template.spec.containers[0].readinessProbe.httpGet.path}')" /ready
kubectl scale deploy -n ch09 redis --replicas=0 >/dev/null 2>&1; sleep 25
verifier "Redis arrêté : les 3 replicas de l'API restent prêts" egal "$(prets)" "True True True "
kubectl scale deploy -n ch09 redis --replicas=1 >/dev/null 2>&1
kubectl rollout status -n ch09 deployment/redis --timeout=120s >/dev/null 2>&1
