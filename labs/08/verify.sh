# Chapitre 8 · contrôles après les pannes 1 à 4
ips_pods() { kubectl get pods -n ch08 -l "app=$1" -o jsonpath='{.items[*].status.podIP}' | tr ' ' '\n' | sort | xargs; }
ips_slice() { kubectl get endpointslices -n ch08 -l "kubernetes.io/service-name=$1" -o jsonpath='{.items[*].endpoints[*].addresses[0]}' | tr ' ' '\n' | sort | xargs; }
port_slice() { kubectl get endpointslices -n ch08 -l "kubernetes.io/service-name=$1" -o jsonpath='{.items[0].ports[0].port}'; }
acceptee=$(kubectl get httproute -n ch08 carnet -o jsonpath='{.status.parents[0].conditions[?(@.type=="Accepted")].status}' 2>/dev/null)
verifier "le Service carnet-api mène aux pods de l'API"          egal "$(ips_slice carnet-api)" "$(ips_pods carnet-api)"
verifier "le Service carnet-web mène au frontal, port 8080"      egal "$(ips_slice carnet-web) $(port_slice carnet-web)" "$(ips_pods carnet-web) 8080"
verifier "l'Ingress carnet a la classe traefik"                  egal "$(kubectl get ingress -n ch08 carnet -o jsonpath='{.spec.ingressClassName}' 2>/dev/null)" traefik
verifier "l'Ingress sert la note 12"                             bash -c "curl -s -m 5 --noproxy localhost -H 'Host: carnet.exemple.fr' http://localhost/notes/12 | grep -q Courses"
verifier "la HTTPRoute carnet est acceptée par la Gateway"       egal "$acceptee" True
verifier "la Gateway sert la note 12 en HTTPS"                   bash -c "curl -sk -m 5 --noproxy carnet.exemple.fr https://carnet.exemple.fr/notes/12 --resolve carnet.exemple.fr:443:127.0.0.1 | grep -q Courses"
