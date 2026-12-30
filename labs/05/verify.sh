# Chapitre 5 · contrôles après les pannes 1 à 4
j() { kubectl get pod -n ch05 carnet-api -o jsonpath="$1" 2>/dev/null; }
verifier "le pod carnet-api tourne dans ch05"               pod_running ch05 carnet-api
verifier "requests : cpu 100m, memory 128Mi"                 egal "$(j '{.spec.containers[0].resources.requests.cpu}/{.spec.containers[0].resources.requests.memory}')" 100m/128Mi
verifier "limit : memory 256Mi"                              egal "$(j '{.spec.containers[0].resources.limits.memory}')" 256Mi
verifier "le pod est en Burstable"                           egal "$(j '{.status.qosClass}')" Burstable
budget=$(( $(j '{.spec.containers[0].startupProbe.periodSeconds}' || echo 0) * $(j '{.spec.containers[0].startupProbe.failureThreshold}' || echo 0) ))
verifier "la StartupProbe laisse au moins 45 s pour démarrer"  test "$budget" -ge 45
verifier "la LivenessProbe appelle /healthz"                 egal "$(j '{.spec.containers[0].livenessProbe.httpGet.path}')" /healthz
verifier "la LivenessProbe abandonne au bout d'une seconde"  egal "$(j '{.spec.containers[0].livenessProbe.timeoutSeconds}')" 1
verifier "la ReadinessProbe appelle /ready"                  egal "$(j '{.spec.containers[0].readinessProbe.httpGet.path}')" /ready
