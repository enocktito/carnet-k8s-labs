#!/usr/bin/env bash
# Envoie N modifications simultanées de la note 4812 : ./ecritures-concurrentes.sh 20
set -u
cd "$(dirname "$0")"
source labs/05/tunnel.sh
n="${1:-20}"
ouvrir_tunnel
pids=()
for i in $(seq 1 "$n"); do
  if [ $((i % 2)) -eq 0 ]; then d='{"title":"Réunion lundi"}'; else d='{"body":"ordre du jour à préparer"}'; fi
  curl -s -m 10 -o /dev/null -X PUT "localhost:$PORT_TUNNEL/notes/4812" -d "$d" &
  pids+=($!)
done
wait "${pids[@]}"
